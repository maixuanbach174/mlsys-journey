// Shared helpers for Phase 1 kernels: error checking, timing, init, verification.
#pragma once

#include <cuda_runtime.h>

#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <random>
#include <vector>

// Wrap every CUDA API call: CUDA_CHECK(cudaMalloc(...));
#define CUDA_CHECK(call)                                                      \
    do {                                                                      \
        cudaError_t err_ = (call);                                            \
        if (err_ != cudaSuccess) {                                            \
            std::fprintf(stderr, "CUDA error %s at %s:%d: %s\n",              \
                         cudaGetErrorName(err_), __FILE__, __LINE__,          \
                         cudaGetErrorString(err_));                           \
            std::exit(EXIT_FAILURE);                                          \
        }                                                                     \
    } while (0)

// Call right after a kernel launch: catches bad launch configs and runtime faults.
#define CUDA_CHECK_LAST()                                                     \
    do {                                                                      \
        CUDA_CHECK(cudaGetLastError());                                       \
        CUDA_CHECK(cudaDeviceSynchronize());                                  \
    } while (0)

// GPU-side timer based on CUDA events. Measures time on the stream, not host time.
struct GpuTimer {
    cudaEvent_t start_, stop_;
    GpuTimer() {
        CUDA_CHECK(cudaEventCreate(&start_));
        CUDA_CHECK(cudaEventCreate(&stop_));
    }
    ~GpuTimer() {
        cudaEventDestroy(start_);
        cudaEventDestroy(stop_);
    }
    void start() { CUDA_CHECK(cudaEventRecord(start_)); }
    // Returns elapsed milliseconds since start().
    float stop() {
        CUDA_CHECK(cudaEventRecord(stop_));
        CUDA_CHECK(cudaEventSynchronize(stop_));
        float ms = 0.f;
        CUDA_CHECK(cudaEventElapsedTime(&ms, start_, stop_));
        return ms;
    }
};

// Time `fn` (which launches work on the default stream): `warmup` untimed runs,
// then the average over `iters` runs, in milliseconds.
template <typename Fn>
float time_kernel(Fn fn, int warmup = 3, int iters = 20) {
    for (int i = 0; i < warmup; ++i) fn();
    CUDA_CHECK_LAST();
    GpuTimer t;
    t.start();
    for (int i = 0; i < iters; ++i) fn();
    float ms = t.stop();
    CUDA_CHECK(cudaGetLastError());
    return ms / iters;
}

inline void fill_random(std::vector<float>& v, unsigned seed = 42,
                        float lo = -1.f, float hi = 1.f) {
    std::mt19937 gen(seed);
    std::uniform_real_distribution<float> dist(lo, hi);
    for (auto& x : v) x = dist(gen);
}

// Compare against a reference with a mixed abs/rel tolerance. Prints the first mismatch.
inline bool check_close(const float* out, const float* ref, size_t n,
                        float atol = 1e-4f, float rtol = 1e-3f) {
    for (size_t i = 0; i < n; ++i) {
        float diff = std::fabs(out[i] - ref[i]);
        if (diff > atol + rtol * std::fabs(ref[i]) || std::isnan(out[i])) {
            std::printf("MISMATCH at %zu: got %f, expected %f (diff %g)\n",
                        i, out[i], ref[i], diff);
            return false;
        }
    }
    return true;
}

inline void print_device_info() {
    int dev = 0;
    CUDA_CHECK(cudaGetDevice(&dev));
    cudaDeviceProp p;
    CUDA_CHECK(cudaGetDeviceProperties(&p, dev));
    int mem_clock_khz = 0, bus_width = 0;
    CUDA_CHECK(cudaDeviceGetAttribute(&mem_clock_khz, cudaDevAttrMemoryClockRate, dev));
    CUDA_CHECK(cudaDeviceGetAttribute(&bus_width, cudaDevAttrGlobalMemoryBusWidth, dev));
    // DDR: 2 transfers per clock. Result in GB/s.
    double peak_bw = 2.0 * mem_clock_khz * 1e3 * (bus_width / 8) / 1e9;
    std::printf("GPU: %s (sm_%d%d), %d SMs, %.1f GB, peak BW ~%.0f GB/s\n",
                p.name, p.major, p.minor, p.multiProcessorCount,
                p.totalGlobalMem / 1e9, peak_bw);
    std::printf("  smem/block %zu KB, regs/SM %d, max threads/SM %d, warp %d\n",
                p.sharedMemPerBlock / 1024, p.regsPerMultiprocessor,
                p.maxThreadsPerMultiProcessor, p.warpSize);
}

inline int ceil_div(int a, int b) { return (a + b - 1) / b; }
