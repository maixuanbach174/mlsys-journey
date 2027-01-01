# PMPP Ch. 2: Your first CUDA program

**Date read:**  · **GPU MODE lecture(s): Dec 25th 2026**

# 1. Terminology

- Data parallelism: Doing the same independent operation on many data element `C[i] = A[i] + B[i]`. Each element can get its own thread.

# 2. Structure of basic Cuda program

1. Host allocate memory in device
2. Host paste data to device
3. Host trigger CUDA kernel on device
4. Host copy the result back from the device
5. Free GPU memory

# 3. Deeper in each step

## 3.1 Allocate memory in device

The syntax: 

```cpp
cudaError_t cudaMalloc(void **devPtr, size_t size); 
```

Exmple of the usage:

```cpp
int main() {
    int n = 1000;
    float *d_A = NULL;                               // d_ prefix = "device" (convention only)
    cudaMalloc((void**)&d_A, n * sizeof(float));     // allocate 4000 bytes on the GPU
    // ... use it ...
    cudaFree(d_A);                                   // release it
}
```

The section below explains deeper in the syntax:

### 3.1.1 Pointer representation in C++

Basically in 64bit system, pointer is represented as 8 byte. So void * type is already 8 byte and enough to represent address but why C++ still need int *, double *,... It's because:

1. Deference: when use deference an address (*ptr), C++ compiler need to know how many byte the program need to read from that address. Without int * (4 byte),  double * (8 byte), it would not know
2. Pointer operation: When you write ptr + 1, it not mean you only plus by 1 byte but it means you increment by sizeof(Type)
3. Type is necessary for bit representation. For example, although int and float have the same 32 bit but they have different way to representation the bit. For float it would split into integer and floating point.

### 3.1.2 Why in the argument, it's void** not void* ?

Unlike malloc() which uses it's return value for the new address of the new memory allocation, the cudaMalloc has already use return value to express the error.

Therefore, new allocation address should be assign to argument directly. However, in C++, the argument is passed by value, that's mean the argument of the function is the copy value from caller. Therefore make the pointer point to a new address in a function don't cause that variable in the caller to do that. Instead, we should pass it by reference. Let's take this example:

```cpp
#include<iostream>
using namespace std;

void sample_function(int* a) {
    a = new int(10);
    cout << a << " " << *a << endl;
}

int main() {
    int* a = new int(5);
    sample_function(a);
    cout << a << " " << *a << endl;
}

// The output would similar to:
// 0x60000141c040 10
// 0x60000141c030 5
```

Let's change the code a little, instead of passing value, we pass the reference:

```cpp
#include<iostream>
using namespace std;

void sample_function(int** a) {
    *a = new int(10);
    cout << *a << " " << **a << endl;
}

int main() {
    int* a = new int(5);
    sample_function(&a);
    cout << a << " " << *a << endl;
}
// 0x600002f98010 10
// 0x600002f98010 10
```

We can also use the & to pass by reference instead of having another *

```cpp
#include<iostream>
using namespace std;

void sample_function(int*& a) {
    a = new int(10);
    cout << a << " " << *a << endl;
}

int main() {
    int* a = new int(5);
    sample_function(a);
    cout << a << " " << *a << endl;
}
```

### 3.1.2 What actually happen on GPU

- **GPU memory (VRAM):** it reserves space in the GPU's global memory. It copies nothing, and the contents are garbage until you fill them with `cudaMemcpy` or `cudaMemset`
- **Your CPU pointer:** `d_A` now holds a device address. The CPU can store it and pass it to a kernel, but can't read through it. (CPU cannot access that, that why it use kernel function such as cudaMemcpy to copy value to it)

```cpp
d_A[0] = 1.0f;       // on the CPU: wrong, usually a segfault
myKernel(d_A, n);    // passing it to a kernel: correct
```

### 3.1.3 Common mistakes

1. Pass n directly to size param instead of n * sizeof(Type)
2. Forgot to use cudaFree -&gt; Leed to OOM
3. For got to check the status of return error (this could be wrap at util function in the repo)

## 3.2 Copy input from Host to GPU

in the previous section, we have already known that the cudaMalloc will assign an GPU address to the params but we cannot access and read it. This section will describe how we can copy it:

```cpp
    cudaError_t cudaMemcpy(void *dst, const void *src, size_t count, cudaMemcpyKind kind);
```

This also return the cudaError_t and we should write the logic to check the error similar to the cudaMalloc

- dst: the GPU address we want to copy to 
- src: the source adress we want to copy from
- How many byte we want to copy.
- cudaMemcpyKind usually have two types which are:
  - cudaMemcpyHostToDevice: copy from host to device
  - cudaMemcpyDeviceToHost: copy from device to host

### 3.2.1 How actually memory copy from host to device ?

When you write cudaMemcpy, the CPU usually doesn't push the bytes to the GPU itself. The driver writes a command, and a DMA engine on the GPU pulls the data across PCIe.

The direct memory access is the hardware reading or writing RAM directly without the CPU copying each byte.

## 3.3 Cuda Kernel

### 3.3.1 Declaration

In Cuda, every function will have **execution space specifiers**. Those are


|                      | Runs on | Called from | Return type    | How you call it           |
| -------------------- | ------- | ----------- | -------------- | ------------------------- |
| `__global__`         | GPU     | CPU (host)  | must be `void` | `f<<<grid, block>>>(...)` |
| `__device__`         | GPU     | GPU code    | anything       | `f(...)`                  |
| `__host__` (default) | CPU     | CPU         | anything       | `f(...)`                  |


Here are sample kernel that CPU calls to execute in the GPU.

```cpp
__global__ void displaySample(float* d_A) {
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (check_idx(idx)) {
        printf("d_A[%d] = %f\n", idx, d_A[idx]);
    }
}
```

### 3.3.2 Execution

When called from host we should declare the execution configuration. Here is the detailed of the execution configuration. 

Execution configuration is thread structure that the kernel will assign an operation on each thread.

| Variable          | Meaning                                            | Range               |
| ----------------- | -------------------------------------------------- | ------------------- |
| `gridDim.x/y/z`   | number of **blocks** in the grid, per dimension    | set at launch       |
| `blockDim.x/y/z`  | number of **threads** in each block, per dimension | set at launch       |
| `blockIdx.x/y/z`  | this block's position in the grid                  | 0 to `gridDim - 1`  |
| `threadIdx.x/y/z` | this thread's position in its block                | 0 to `blockDim - 1` |

**Limits**


|                 | x       | y      | z      | Extra rule           |
| --------------- | ------- | ------ | ------ | -------------------- |
| Grid (blocks)   | 2³¹ − 1 | 65,535 | 65,535 | none                 |
| Block (threads) | 1024    | 1024   | 64     | **x · y · z ≤ 1024** |


This will naturally appropriate for 1D, 2D and 3D complex operation.

### 3.4 Free Cuda memory

Free cuda memory to prevent the OOM