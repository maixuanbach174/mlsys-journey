// Week 6: LayerNorm forward over a [rows, cols] row-major matrix.
//   y = (x - mean) / sqrt(var + eps) * gamma + beta    (stats per row)
// Progression: v1 block-per-row two-pass -> v2 single-pass (Welford or sum + sum of squares)
//   -> v3 warp-per-row with float4 loads.
#include "cuda_utils.cuh"

constexpr float kEps = 1e-5f;

// TODO(week 6): one block per row; reduce mean and variance, then normalize.
__global__ void layernorm_v1(const float* x, const float* gamma, const float* beta,
                             float* y, int rows, int cols) {
}

static void layernorm_cpu(const float* x, const float* gamma, const float* beta,
                          float* y, int rows, int cols) {
    for (int r = 0; r < rows; ++r) {
        const float* xr = x + (size_t)r * cols;
        float* yr = y + (size_t)r * cols;
        double mean = 0.0, var = 0.0;
        for (int c = 0; c < cols; ++c) mean += xr[c];
        mean /= cols;
        for (int c = 0; c < cols; ++c) var += (xr[c] - mean) * (xr[c] - mean);
        var /= cols;
        double inv = 1.0 / std::sqrt(var + kEps);
        for (int c = 0; c < cols; ++c) yr[c] = (xr[c] - mean) * inv * gamma[c] + beta[c];
    }
}

int main(int argc, char** argv) {
    int rows = argc > 1 ? std::atoi(argv[1]) : 4096;
    int cols = argc > 2 ? std::atoi(argv[2]) : 4096;
    print_device_info();

    size_t n = (size_t)rows * cols, bytes = n * sizeof(float);
    std::vector<float> h_x(n), h_y(n), h_ref(n), h_g(cols), h_b(cols);
    fill_random(h_x, 1, -3.f, 3.f);
    fill_random(h_g, 2, 0.5f, 1.5f);
    fill_random(h_b, 3);
    layernorm_cpu(h_x.data(), h_g.data(), h_b.data(), h_ref.data(), rows, cols);

    float *d_x, *d_y, *d_g, *d_b;
    CUDA_CHECK(cudaMalloc(&d_x, bytes));
    CUDA_CHECK(cudaMalloc(&d_y, bytes));
    CUDA_CHECK(cudaMalloc(&d_g, cols * sizeof(float)));
    CUDA_CHECK(cudaMalloc(&d_b, cols * sizeof(float)));
    CUDA_CHECK(cudaMemcpy(d_x, h_x.data(), bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_g, h_g.data(), cols * sizeof(float), cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemcpy(d_b, h_b.data(), cols * sizeof(float), cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemset(d_y, 0, bytes));

    int block = 256;
    auto run = [&] {
        layernorm_v1<<<rows, block, block * sizeof(float)>>>(d_x, d_g, d_b, d_y, rows, cols);
    };
    run();
    CUDA_CHECK_LAST();

    CUDA_CHECK(cudaMemcpy(h_y.data(), d_y, bytes, cudaMemcpyDeviceToHost));
    bool ok = check_close(h_y.data(), h_ref.data(), n, 1e-4f, 1e-3f);
    std::printf("correctness: %s\n", ok ? "PASS" : "FAIL");

    float ms = time_kernel(run);
    std::printf("%dx%d  time=%.3f ms  effective BW=%.1f GB/s\n",
                rows, cols, ms, 2.0 * bytes / (ms * 1e-3) / 1e9);

    CUDA_CHECK(cudaFree(d_x));
    CUDA_CHECK(cudaFree(d_y));
    CUDA_CHECK(cudaFree(d_g));
    CUDA_CHECK(cudaFree(d_b));
    return ok ? 0 : 1;
}
