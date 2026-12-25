# SGEMM results

Square FP32 matrices, `C = 1.0 * A @ B + 0.5 * C`. cuBLAS runs in pedantic FP32 mode (no TF32).
Raw rows are appended to `results.csv` by `./bench`. Copy the 4096 row of each kernel here.

**Benchmark GPU:** _TBD (pick one in week 8 and keep it)_

| # | Kernel | GFLOP/s @4096 | % cuBLAS | What changed / why it helped |
|---|--------|---------------|----------|------------------------------|
| 0 | cuBLAS | | 100% | baseline |
| 1 | naive | | | |
| 2 | coalesced | | | |
| 3 | smem blocking | | | |
| 4 | 1D blocktiling | | | |
| 5 | 2D blocktiling | | | |
| 6 | vectorized | | | |
| 7 | no bank conflicts | | | |
| 10 | warptiling | | | |

**Target:** ≥50% of cuBLAS @4096.
