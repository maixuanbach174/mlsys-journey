// SGEMM benchmark: runs one of our kernels against cuBLAS on square matrices.
// Usage: ./bench <kernel_id> [size ...]     e.g. ./bench 1 1024 2048 4096
//        ./bench 0                          cuBLAS only
// Prints a table and appends rows to results.csv (gpu,kernel,size,ms,gflops,pct_cublas).
#include <cublas_v2.h>

#include <algorithm>

#include "cuda_utils.cuh"
#include "kernels/kernels.cuh"

#define CUBLAS_CHECK(call)                                                    \
    do {                                                                      \
        cublasStatus_t st_ = (call);                                          \
        if (st_ != CUBLAS_STATUS_SUCCESS) {                                   \
            std::fprintf(stderr, "cuBLAS error %d at %s:%d\n", (int)st_,      \
                         __FILE__, __LINE__);                                 \
            std::exit(EXIT_FAILURE);                                          \
        }                                                                     \
    } while (0)

// cuBLAS is column-major. Row-major C = A @ B equals column-major C^T = B^T @ A^T,
// so pass B first and A second with swapped dims.
static void run_cublas(cublasHandle_t h, int M, int N, int K, float alpha,
                       const float* A, const float* B, float beta, float* C) {
    CUBLAS_CHECK(cublasSgemm(h, CUBLAS_OP_N, CUBLAS_OP_N, N, M, K, &alpha, B, N, A, K,
                             &beta, C, N));
}

int main(int argc, char** argv) {
    if (argc < 2) {
        std::fprintf(stderr, "usage: %s <kernel_id|0 for cuBLAS> [sizes...]\n", argv[0]);
        return 1;
    }
    int kid = std::atoi(argv[1]);
    std::vector<int> sizes;
    for (int i = 2; i < argc; ++i) sizes.push_back(std::atoi(argv[i]));
    if (sizes.empty()) sizes = {128, 256, 512, 1024, 2048, 4096};

    const KernelEntry* kernel = nullptr;
    for (const auto& k : kKernels)
        if (k.id == kid) kernel = &k;
    if (kid != 0 && !kernel) {
        std::fprintf(stderr, "unknown kernel id %d\n", kid);
        return 1;
    }

    print_device_info();
    cudaDeviceProp prop;
    CUDA_CHECK(cudaGetDeviceProperties(&prop, 0));
    // Make cuBLAS a pure FP32 baseline (no TF32 tensor cores), same as our kernels.
    cublasHandle_t handle;
    CUBLAS_CHECK(cublasCreate(&handle));
    CUBLAS_CHECK(cublasSetMathMode(handle, CUBLAS_PEDANTIC_MATH));

    int max_n = 0;
    for (int s : sizes) max_n = std::max(max_n, s);
    size_t max_elems = (size_t)max_n * max_n;
    std::vector<float> h_A(max_elems), h_B(max_elems), h_C(max_elems);
    std::vector<float> h_out(max_elems), h_ref(max_elems);
    fill_random(h_A, 1);
    fill_random(h_B, 2);
    fill_random(h_C, 3);

    float *d_A, *d_B, *d_C, *d_ref;
    size_t max_bytes = max_elems * sizeof(float);
    CUDA_CHECK(cudaMalloc(&d_A, max_bytes));
    CUDA_CHECK(cudaMalloc(&d_B, max_bytes));
    CUDA_CHECK(cudaMalloc(&d_C, max_bytes));
    CUDA_CHECK(cudaMalloc(&d_ref, max_bytes));
    CUDA_CHECK(cudaMemcpy(d_A, h_A.data(), max_bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_B, h_B.data(), max_bytes, cudaMemcpyHostToDevice));

    const float alpha = 1.0f, beta = 0.5f;  // nonzero beta catches kernels that ignore C
    const char* name = kernel ? kernel->name : "cublas";
    FILE* csv = std::fopen("results.csv", "a");
    std::printf("\n%-16s %6s %10s %10s %10s %8s %s\n", "kernel", "size", "ms", "GFLOP/s",
                "cuBLAS", "%cuBLAS", "check");

    bool all_ok = true;
    for (int n : sizes) {
        size_t bytes = (size_t)n * n * sizeof(float);
        double flops = 2.0 * n * n * n;

        // Reference: cuBLAS on a fresh copy of C.
        CUDA_CHECK(cudaMemcpy(d_ref, h_C.data(), bytes, cudaMemcpyHostToDevice));
        run_cublas(handle, n, n, n, alpha, d_A, d_B, beta, d_ref);
        CUDA_CHECK_LAST();
        CUDA_CHECK(cudaMemcpy(h_ref.data(), d_ref, bytes, cudaMemcpyDeviceToHost));
        float ms_cublas = time_kernel(
            [&] { run_cublas(handle, n, n, n, alpha, d_A, d_B, beta, d_ref); });
        double gf_cublas = flops / (ms_cublas * 1e-3) / 1e9;

        float ms = ms_cublas;
        bool ok = true;
        if (kernel) {
            CUDA_CHECK(cudaMemcpy(d_C, h_C.data(), bytes, cudaMemcpyHostToDevice));
            kernel->fn(n, n, n, alpha, d_A, d_B, beta, d_C);
            CUDA_CHECK_LAST();
            CUDA_CHECK(cudaMemcpy(h_out.data(), d_C, bytes, cudaMemcpyDeviceToHost));
            // FP32 accumulation order differs from cuBLAS; error grows with K.
            ok = check_close(h_out.data(), h_ref.data(), (size_t)n * n, 1e-2f, 1e-2f);
            ms = time_kernel([&] { kernel->fn(n, n, n, alpha, d_A, d_B, beta, d_C); });
        }
        all_ok &= ok;
        double gf = flops / (ms * 1e-3) / 1e9;
        double pct = 100.0 * gf / gf_cublas;
        std::printf("%-16s %6d %10.3f %10.1f %10.1f %7.1f%% %s\n", name, n, ms, gf,
                    gf_cublas, pct, ok ? "PASS" : "FAIL");
        if (csv)
            std::fprintf(csv, "%s,%s,%d,%.4f,%.1f,%.1f\n", prop.name, name, n, ms, gf, pct);
    }

    if (csv) std::fclose(csv);
    CUBLAS_CHECK(cublasDestroy(handle));
    CUDA_CHECK(cudaFree(d_A));
    CUDA_CHECK(cudaFree(d_B));
    CUDA_CHECK(cudaFree(d_C));
    CUDA_CHECK(cudaFree(d_ref));
    return all_ok ? 0 : 1;
}
