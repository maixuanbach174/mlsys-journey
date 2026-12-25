// Week 6: row-wise softmax over a [rows, cols] row-major matrix.
//   y[r, c] = exp(x[r, c] - max_r) / sum_c exp(x[r, c] - max_r)
// Progression: v1 3-pass (max, sum, normalize) -> v2 online softmax (max and sum in one pass)
//   -> v3 warp-per-row for small cols.
#include "cuda_utils.cuh"

// TODO(week 6): one block per row; block-level reductions for max and sum.
__global__ void softmax_v1(const float* x, float* y, int rows, int cols) {
}

static void softmax_cpu(const float* x, float* y, int rows, int cols) {
    for (int r = 0; r < rows; ++r) {
        const float* xr = x + (size_t)r * cols;
        float* yr = y + (size_t)r * cols;
        float m = -INFINITY;
        for (int c = 0; c < cols; ++c) m = std::fmax(m, xr[c]);
        double s = 0.0;
        for (int c = 0; c < cols; ++c) s += std::exp(xr[c] - m);
        for (int c = 0; c < cols; ++c) yr[c] = std::exp(xr[c] - m) / s;
    }
}

int main(int argc, char** argv) {
    int rows = argc > 1 ? std::atoi(argv[1]) : 4096;
    int cols = argc > 2 ? std::atoi(argv[2]) : 4096;
    print_device_info();

    size_t n = (size_t)rows * cols, bytes = n * sizeof(float);
    std::vector<float> h_x(n), h_y(n), h_ref(n);
    fill_random(h_x, 1, -5.f, 5.f);
    softmax_cpu(h_x.data(), h_ref.data(), rows, cols);

    float *d_x, *d_y;
    CUDA_CHECK(cudaMalloc(&d_x, bytes));
    CUDA_CHECK(cudaMalloc(&d_y, bytes));
    CUDA_CHECK(cudaMemcpy(d_x, h_x.data(), bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemset(d_y, 0, bytes));

    int block = 256;
    auto run = [&] { softmax_v1<<<rows, block, block * sizeof(float)>>>(d_x, d_y, rows, cols); };
    run();
    CUDA_CHECK_LAST();

    CUDA_CHECK(cudaMemcpy(h_y.data(), d_y, bytes, cudaMemcpyDeviceToHost));
    bool ok = check_close(h_y.data(), h_ref.data(), n, 1e-6f, 1e-3f);
    std::printf("correctness: %s\n", ok ? "PASS" : "FAIL");

    float ms = time_kernel(run);
    // Ideal traffic: read x once, write y once.
    std::printf("%dx%d  time=%.3f ms  effective BW=%.1f GB/s\n",
                rows, cols, ms, 2.0 * bytes / (ms * 1e-3) / 1e9);

    CUDA_CHECK(cudaFree(d_x));
    CUDA_CHECK(cudaFree(d_y));
    return ok ? 0 : 1;
}
