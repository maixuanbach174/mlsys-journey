// Registry of SGEMM kernels. To add step N:
//   1. create kernels/0N_<name>.cuh with run_sgemm_<name>(M, N, K, alpha, A, B, beta, C)
//   2. #include it below and add an entry to kKernels
#pragma once
#include "01_naive.cuh"

using SgemmFn = void (*)(int, int, int, float, const float*, const float*, float, float*);

struct KernelEntry {
    int id;
    const char* name;
    SgemmFn fn;
};

inline const KernelEntry kKernels[] = {
    {1, "naive", run_sgemm_naive},
    // {2, "coalesced", run_sgemm_coalesced},
    // {3, "smem_blocking", run_sgemm_smem},
    // {4, "1d_blocktiling", run_sgemm_1d_blocktiling},
    // {5, "2d_blocktiling", run_sgemm_2d_blocktiling},
    // {6, "vectorized", run_sgemm_vectorized},
    // {7, "no_bank_conflicts", run_sgemm_no_bank_conflicts},
    // {10, "warptiling", run_sgemm_warptiling},
};
