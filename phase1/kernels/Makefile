# Override per machine: make ARCH=sm_89   (T4=sm_75, A10/RTX30=sm_86, L4/RTX40=sm_89, H100=sm_90)
ARCH ?= sm_75
NVCC ?= nvcc
NVCCFLAGS = -O3 -std=c++17 -arch=$(ARCH) -lineinfo -I../common

SRCS := $(wildcard *.cu)
BINS := $(SRCS:.cu=)

all: $(BINS)

%: %.cu ../common/cuda_utils.cuh
	$(NVCC) $(NVCCFLAGS) $< -o $@

clean:
	rm -f $(BINS)

.PHONY: all clean
