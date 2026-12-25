// Week 5: sum reduction. out = sum(x[0..n))
// Progression (add one kernel per version, keep the old ones for comparison):
//   v1 naive interleaved (divergent)  -> v2 sequential addressing in smem
//   -> v3 first add during load (coarsening) -> v4 warp shuffle (__shfl_down_sync)
#include "cuda_utils.cuh"

// TODO(week 5): each block reduces its chunk into smem, then atomicAdd(out, block_sum).
__global__ void reduce_v1(const float* x, float* out, int n) {
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::atoi(argv[1]) : (1 << 24);
    print_device_info();

    std::vector<float> h_x(n);
    fill_random(h_x, 1, 0.f, 1.f);
    double ref = 0.0;  // double accumulation as the reference
    for (float v : h_x) ref += v;

    float *d_x, *d_out;
    CUDA_CHECK(cudaMalloc(&d_x, n * sizeof(float)));
    CUDA_CHECK(cudaMalloc(&d_out, sizeof(float)));
    CUDA_CHECK(cudaMemcpy(d_x, h_x.data(), n * sizeof(float), cudaMemcpyHostToDevice));

    int block = 256;
    int grid = ceil_div(n, block);
    auto run = [&] {
        CUDA_CHECK(cudaMemset(d_out, 0, sizeof(float)));
        reduce_v1<<<grid, block, block * sizeof(float)>>>(d_x, d_out, n);
    };
    run();
    CUDA_CHECK_LAST();

    float h_out = 0.f;
    CUDA_CHECK(cudaMemcpy(&h_out, d_out, sizeof(float), cudaMemcpyDeviceToHost));
    // float32 summation order differs from the reference, so use a relative tolerance.
    bool ok = std::fabs(h_out - ref) <= 1e-4 * std::fabs(ref);
    std::printf("got %f, expected %f -> %s\n", h_out, ref, ok ? "PASS" : "FAIL");

    float ms = time_kernel(run);
    std::printf("n=%d  time=%.3f ms  effective BW=%.1f GB/s\n",
                n, ms, n * sizeof(float) / (ms * 1e-3) / 1e9);

    CUDA_CHECK(cudaFree(d_x));
    CUDA_CHECK(cudaFree(d_out));
    return ok ? 0 : 1;
}
