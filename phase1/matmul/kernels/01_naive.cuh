// Kernel 1: naive SGEMM. One thread computes one element of C.
// C = alpha * A @ B + beta * C, all row-major: A is MxK, B is KxN, C is MxN.
#pragma once
#include "cuda_utils.cuh"

// TODO(week 7): implement. Note which thread index maps to rows vs columns;
// kernel 2 (coalesced) is about getting that mapping right.
__global__ void sgemm_naive(int M, int N, int K, float alpha, const float* A,
                            const float* B, float beta, float* C) {
}

inline void run_sgemm_naive(int M, int N, int K, float alpha, const float* A,
                            const float* B, float beta, float* C) {
    dim3 block(32, 32);
    dim3 grid(ceil_div(M, 32), ceil_div(N, 32));
    sgemm_naive<<<grid, block>>>(M, N, K, alpha, A, B, beta, C);
}
