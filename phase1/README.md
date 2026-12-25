# Phase 1: GPU & CUDA fundamentals

**Budget:** 5–8 h/week, about 11 weeks. **Dev GPU:** Colab/Kaggle T4. **Bench GPU:** one fixed rented GPU (pick in week 8).

## Done when
- [ ] Best SGEMM kernel reaches **≥50% of cuBLAS** at 4096×4096 FP32 on the bench GPU (see [`matmul/results.md`](matmul/results.md))
- [ ] [`notes/concepts.md`](notes/concepts.md) explains coalescing, smem tiling, occupancy and bank conflicts, each with measured evidence

## Principles
1. Correctness first: every kernel is checked against a reference before it's timed.
2. Always measure: report GB/s against peak for memory-bound kernels and GFLOP/s against cuBLAS for matmul.
3. Read, close the tab, rewrite. Only look at the reference code after about 1 h of being stuck, and log what you missed.
4. Every chapter or kernel ends with a short note in your own words.
5. Minimum viable week (~2 h): one lecture, or one LeetGPU problem, plus a `LOG.md` entry.
6. Don't gold-plate: 2–3 PMPP exercises per chapter, skim CS:APP.

## Weekly rhythm (~6.5 h)
~2 h read/watch · ~3.5 h code · ~1 h notes + [`LOG.md`](../LOG.md)

## Schedule
| Wk | Read / watch | Build | Concept | ✓ |
|---|---|---|---|---|
| 1 | PMPP ch1–2; GPU MODE lec 1–2 | Colab setup, `kernels/vector_add.cu`; 2 LeetGPU | host/device, grid/block/thread | [ ] |
| 2 | PMPP ch3 | 2D kernels: matrix add, naive matmul; LeetGPU | multidim indexing | [ ] |
| 3 | PMPP ch4 + GPU MODE lecture on the compute architecture | Block-size sweep on naive matmul + occupancy API | warps, SMs, **occupancy** | [ ] |
| 4 | PMPP ch5; CS:APP ch6 skim | PMPP tiled matmul; smem padding experiment | **smem tiling**, **bank conflicts** | [ ] |
| 5 | PMPP ch6 | `kernels/reduction.cu` v1→v4, report GB/s | **coalescing**, coarsening | [ ] |
| 6 | Online softmax paper | `kernels/softmax.cu`, `kernels/layernorm.cu` | reductions in practice | [ ] |
| 7 | Boehm post, kernels 1–3 | `matmul/` 01 naive, 02 coalesced, 03 smem | | [ ] |
| 8 | Boehm kernels 4–5 | 04 1D, 05 2D blocktiling; **bench session #1** | arithmetic intensity | [ ] |
| 9 | Boehm kernels 6–7 | 06 vectorized, 07 bank conflicts | | [ ] |
| 10 | Boehm kernels 9–10 | autotune/warptiling; **bench session #2** | | [ ] |
| 11 | Buffer | Finish `concepts.md`, results, retrospective | **done check** | [ ] |

LeetGPU: 1–2 problems per week throughout, matched to the week's topic.

## Layout
```
common/cuda_utils.cuh   CUDA_CHECK, GpuTimer, time_kernel, fill_random, check_close, print_device_info
kernels/                standalone kernels (each .cu has its own main + CPU reference). `make ARCH=sm_75`
matmul/                 SGEMM steps (kernels/0N_*.cuh) + bench.cu vs cuBLAS. `make && ./bench 1`
notes/                  pmpp-chNN.md, csapp-memory.md, concepts.md
colab/                  phase1_runner.ipynb: clones the repo, builds, runs
```

## How to run
**Colab:** open `colab/phase1_runner.ipynb` (Runtime → T4 GPU) and run all cells. Code lives in git, not in the notebook.

**Rented GPU:**
```bash
git clone <repo-url> && cd mlsys-journey/phase1/matmul
nvidia-smi --query-gpu=name,compute_cap --format=csv   # pick ARCH from compute_cap
make ARCH=sm_89 && make all-bench KERNELS="1 2 3 4 5"
# copy the 4096 rows into results.md, commit results.csv, then shut the instance down
```
Batch benchmark sessions (~2 h each, 2–3 in total, ~$15 overall). Write the kernels on Colab first.
