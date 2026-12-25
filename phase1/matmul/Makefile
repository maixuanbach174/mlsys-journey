# Override per machine: make ARCH=sm_89   (T4=sm_75, A10/RTX30=sm_86, L4/RTX40=sm_89, H100=sm_90)
ARCH ?= sm_75
NVCC ?= nvcc
NVCCFLAGS = -O3 -std=c++17 -arch=$(ARCH) -lineinfo -I../common -Xptxas=-v

bench: bench.cu kernels/*.cuh ../common/cuda_utils.cuh
	$(NVCC) $(NVCCFLAGS) $< -o $@ -lcublas

# Run every registered kernel at the default sizes: make all-bench KERNELS="1 2 3"
KERNELS ?= 1
all-bench: bench
	./bench 0
	for k in $(KERNELS); do ./bench $$k || exit 1; done

clean:
	rm -f bench

.PHONY: all-bench clean
