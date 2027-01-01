// Problem statement: Gray converter
// Given an pixel array stored follow PyTorch rule which is:
// index:   0   1   2   3   4   5 |  6   7   8   9  10  11 | 12  13  14  15  16  17
// value:  10  20  30  40  50  60 |100 110 120 130 140 150 |200 210 220 230 240 250
//         -------- red --------- | -------- green ------- | -------- blue --------
// The output should be a gray array that has n pixels and grey = 0.2989*R + 0.5870*G + 0.1140*B
#include "cuda_utils.cuh"
#include <cstdio>
#include <vector>
#include <iostream>

using namespace std;

__global__ void gray_converter(const int* rgb, int* gray, int pixel_num) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx >= pixel_num) return;
    gray[idx] = 0.2989 * rgb[idx] + 0.5870 * rgb[(idx + pixel_num)] + 0.1140 * rgb[(idx + 2 * pixel_num)];
}

vector<int> bench_mark(vector<int>& rgb, int pixel_num) {
    vector<int> gray;
    for (int i = 0; i < pixel_num; ++i) {
        gray.push_back(0.2989 * rgb[i] + 0.5870 * rgb[(i + pixel_num)] + 0.1140 * rgb[(i + 2 * pixel_num)]);
    }
    return gray;
}

void debug_vector(vector<int>& vec) {
    for (auto e: vec) {
        cout << e << " ";
    }
    cout << endl;
}

int main(int argc, char** argv) {
    int n = argc > 1 ? std::atoi(argv[1]) : (1 << 24);
    print_device_info();
    int pixel_num = 6;

    vector<int> h_rgb = {10, 20, 30, 40, 50, 60, 100, 110, 120, 130, 140, 150, 200, 210, 220, 230, 240, 250};
    vector<int> h_ref = bench_mark(h_rgb, pixel_num);
    vector<int> h_gray(pixel_num);

    size_t bytes = pixel_num * 3 * sizeof(int);
    int *d_rgb, *d_gray;
    CUDA_CHECK(cudaMalloc(&d_rgb, bytes));
    CUDA_CHECK(cudaMalloc(&d_gray, bytes));
    CUDA_CHECK(cudaMemcpy(d_rgb, h_rgb.data(), bytes, cudaMemcpyHostToDevice));
    CUDA_CHECK(cudaMemset(d_gray, 0, pixel_num));

    gray_converter<<<1, 256>>>(d_rgb, d_gray, pixel_num);
    CUDA_CHECK_LAST();

    CUDA_CHECK(cudaMemcpy(h_gray.data(), d_gray, bytes, cudaMemcpyDeviceToHost));
    bool ok = check_close((float*)h_gray.data(), (float*)h_ref.data(), pixel_num);
    debug_vector(h_gray);
    debug_vector(h_ref);

    std::printf("correctness: %s\n", ok ? "PASS" : "FAIL");

    CUDA_CHECK(cudaFree(d_rgb));
    CUDA_CHECK(cudaFree(d_gray));
    return ok ? 0 : 1;
}