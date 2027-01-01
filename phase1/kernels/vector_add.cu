// Week 1: vector add. C[i] = A[i] + B[i]
// Build: make vector_add   (or: nvcc -O3 -arch=sm_75 -I../common vector_add.cu -o vector_add)
#include "cuda_utils.cuh"
#include <cstdio>

// TODO(week 1): each thread computes one element. Guard against i >= n.
__global__ void vector_add(const float* a, const float* b, float* c, int n) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx < n) {
        c[idx] = a[idx] + b[idx];
    }
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::atoi(argv[1]) : (1 << 24);
    print_device_info();

    std::vector<float> h_a(n), h_b(n), h_c(n), h_ref(n);
    fill_random(h_a, 1);
    fill_random(h_b, 2);
    for (int i = 0; i < n; ++i) h_ref[i] = h_a[i] + h_b[i];

    size_t bytes = n * sizeof(float);
    float *d_a, *d_b, *d_c;
    CUDA_CHECK(cudaMalloc(&d_a, bytes));
    CUDA_CHECK(cudaMalloc(&d_b, bytes));
    CUDA_CHECK(cudaMalloc(&d_c, bytes));
    CUDA_CHECK(cudaMemcpy(d_a, h_a.data(), bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_b, h_b.data(), bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemset(d_c, 0, bytes));

    int block = 256;
    int grid = ceil_div(n, block);
    vector_add<<<grid, block>>>(d_a, d_b, d_c, n);
    CUDA_CHECK_LAST();

    CUDA_CHECK(cudaMemcpy(h_c.data(), d_c, bytes, cudaMemcpyDeviceToHost));
    bool ok = check_close(h_c.data(), h_ref.data(), n);
    std::printf("correctness: %s\n", ok ? "PASS" : "FAIL");

    float ms = time_kernel([&] { vector_add<<<grid, block>>>(d_a, d_b, d_c, n); });
    // 2 reads + 1 write per element.
    double gbps = 3.0 * bytes / (ms * 1e-3) / 1e9;
    std::printf("n=%d  time=%.3f ms  effective BW=%.1f GB/s\n", n, ms, gbps);

    CUDA_CHECK(cudaFree(d_a));
    CUDA_CHECK(cudaFree(d_b));
    CUDA_CHECK(cudaFree(d_c));
    return ok ? 0 : 1;
}
