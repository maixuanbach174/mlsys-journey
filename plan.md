Plan to go to ML System / AI infrastructure

Phase 0: Setup (week 1)  
GPU access: use the free tiers on Colab or Kaggle for learning. For benchmarking, rent cheap hourly GPUs on RunPod, vast.ai or Modal. You don't need to buy hardware.  
Join the GPU MODE Discord and bookmark its YouTube lecture series.  
Create a public GitHub repo (e.g. mlsys-journey) where every exercise and benchmark goes.  
Phase 1: GPU and CUDA fundamentals (months 1–2)  
Read: Programming Massively Parallel Processors (PMPP), chapters 1–6. Watch the GPU MODE lectures alongside it, since many of them follow PMPP.  
Exercises:  
LeetGPU problems (CUDA in the browser, good for warming up)  
Rewrite Simon Boehm's blog post "How to Optimize a CUDA Matmul Kernel" yourself, step by step, benchmarking against cuBLAS  
Write vector add, reduction, softmax and layernorm kernels  
Computer architecture: skim the memory hierarchy and caching chapters of CS:APP. Only what you need, don't do the whole book.  
Done when: your matmul reaches about 50% or more of cuBLAS, and you can explain coalescing, shared-memory tiling, occupancy and bank conflicts.  
Phase 2: Triton, profiling and PyTorch internals (months 2–4)  
Triton: Sasha Rush's Triton-Puzzles, then the official Triton tutorials (fused softmax, matmul, layasdernorm).  
Profiling: profile your own kernels with Nsight Systems and Nsight Compute, and learn roofline analysis.  
PyTorch: the PyTorch profiler, torch.compile (look at the Triton kernels it generates), CUDA graphs.  
GPU MODE: submit to its kernel competitions/leaderboards. That gives you real targets and public rankings.  
Mini-project: a FlashAttention-style forward kernel in Triton, benchmarked against PyTorch SDPA.  
Done when: you have the FlashAttention kernel, a profiling write-up, and at least one leaderboard submission.  
Phase 3: Inference engine plus your first open-source contributions (months 4–7)  
Read:  
The PagedAttention/vLLM paper  
nano-vllm, a minimal vLLM in about 1,000 lines. Read all of it.  
In the real vLLM codebase: the scheduler, the KV cache manager, and the attention backends.  
Flagship project: your own mini inference engine with paged KV cache, continuous batching, and maybe speculative decoding or INT8/FP8 quantization. Publish throughput and latency benchmarks plus a blog post.  
Open source: filter vLLM or SGLang issues by "good first issue". Start with reproducing bugs, adding tests, and fixing docs or benchmarks, and aim for 2–3 merged PRs.  
Done when: the flagship repo and blog post are public, and your first PRs are merged.  
Phase 4: Distributed ML (months 6–9, overlapping Phase 3)  
Read:  
Hugging Face's Ultra-Scale Playbook, which covers DP, FSDP/ZeRO, TP, PP and context parallelism  
Google's "How to Scale Your Model" (the JAX scaling book)  
Exercises:  
Rent a machine with 2–4 GPUs for a few hours  
Run nccl-tests and understand the all-reduce bandwidth numbers  
Implement simple tensor parallelism for an MLP by hand  
Train a small model with FSDP  
Optional structured course: the systems assignments in Stanford CS336.  
Done when: you can explain each parallelism strategy and its communication cost, and your engine (or a vLLM feature you work on) runs tensor-parallel across 2 GPUs.  
Phase 5: Substantive contributions and job hunt (months 9–12)  
Take on a medium-sized issue in vLLM or SGLang, such as a kernel optimization, a scheduler feature, or support for a new model.  
Write up your work: blog posts, a talk at a GPU MODE or local meetup.  
CV framing: "AI engineer → ML systems", with your flagship project, merged PRs and benchmark numbers at the top.  
Done when: you have at least one non-trivial merged PR and start applying.