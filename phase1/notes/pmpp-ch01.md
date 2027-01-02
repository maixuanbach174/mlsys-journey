# PMPP Ch. 1:

**Date read:**  · **GPU MODE lecture(s): 19/12/2026**

## 1. Overview

- I understand basically what is the structure of GPU. So basically, GPU is a processing unit that have many cores. Although each core is not as strong as the core of the CPU but GPU is fast because of its parallelism. Unlike CPU which usually have several cores, GPU usually have a hundred to 10000 cores.
- In the real system, CPU and GPU are usually used together, CPU for serial tasks for example control flow and GPU for operations that could run fast by parallelizing sub-step of that operation.
- Each sub-step run on different thread that GPU assign to it. and there could be up to **~9.44 × 10²¹ logical threads** ((2³¹ − 1) × 65,535² × 1,024) that a GPU could spawn
- To leverage the resources that GPU can provide, memory and performance profiling of GPU is really important to identifies bottleneck.

## 2. Differences in OS Kernel and GPU Kernel

### 2.1 OS Kernel

OS Kernel is a component of Operating System, usually involving:

1. Process management: CPU scheduling, start and terminate a process
2. Memory management: memory allocation for each process
3. Device management
4. File system management
5. Networking

→ Linux is the kernel and Ubuntu is an operating system with Linux as a kernel.

![](os-kernel.png)

### 2.2 GPU Kernel

A function or a program executed on GPU, usually performing computation across many data element in parallel. (more specifically computational function executed by GPU threads)

- Launch by CPU but executed by GPU

For example:

- Matrix multiplication
- Vector addition
- Convolution
- Attention computation in Transformer.

A simple program to add two vector

```cpp
__global__ void vector_add(
	float*A,
	float*B,
	float*C,
	int n
) {
    int i = blockIdx.x * blockDim.x + threadIdx.x;

    if (i < n) {
        C[i] = A[i] + B[i];
    }
}

```

Each threads run the same program but on different data element → that’s why it’s parallel.

When you write PyTorch code, you don’t explicitly write a GPU Kernel Instead, PyTorch dispatches the operation to an optimized implementation, often through CUDA libraries such as cuBLAS.

## 3. Measure time complexity of a GPU kernel

When CPU launch a GPU Kernel, it’s asynchronous. The CPU go directly to the next line which made this code goes wrong.

```python
import time
def measure_time():
	start = time.time()
	gpu_func()
	end = time.time()
	print(end - start)

```

The true answer is CPU must wait for GPU to finish its work before it goes to the next line.

```python
import time
def measure_time():
	start = time.time()
	gpu_func()
	torch.cuda.synchronize()
	end = time.time()
	print(end - start)

```

or

```python
import torch

def time_gpu(func, x, warmup=5):
    for _ in range(warmup):      # warmup: first runs include one-time setup costs
        func(x)
    start = torch.cuda.Event(enable_timing=True)
    end = torch.cuda.Event(enable_timing=True)
    start.record()               # put a "start" marker in the GPU's queue
    func(x)
    end.record()                 # put an "end" marker after the kernel
    torch.cuda.synchronize()     # make the CPU wait until the GPU is done
    return start.elapsed_time(end)   # milliseconds between the two markers

```

## 4. The running example: three ways to square a tensor

Mark squares a tensor three ways (`torch.square(a)`, `a * a`, and `a ** 2`) and asks which is fastest. On a T4 GPU, one learner measured about 3.27 ms of CUDA time for both `torch.square` and `a * a`. The GPU work is about the same. The differences show up mostly on the CPU side, which is overhead (extra Python and dispatch work that isn't the actual math).

## 5. **Amdahl's Law**.

The full version of Amdahl's Law takes the number of processors (s) into account:

Speed up = 1/ (1 - p + p/s)

That means that the bottleneck mainly like on the serial part.