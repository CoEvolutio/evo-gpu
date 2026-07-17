ROOT_DIR := $(CURDIR)
BUILD_TAG ?= $(shell uname -m)-$(shell uname -r)
BUILD_DIR ?= $(ROOT_DIR)/build/$(BUILD_TAG)

INCLUDE_DIR := $(ROOT_DIR)/include
DRIVER_DIR := $(ROOT_DIR)/driver
RUNTIME_DIR := $(ROOT_DIR)/runtime
KERNEL_DIR := $(ROOT_DIR)/kernels
SAMPLES_DIR := $(ROOT_DIR)/samples

KDIR ?= /lib/modules/$(shell uname -r)/build
CC ?= gcc
AR ?= ar
OBJCOPY ?= objcopy

CFLAGS ?= -O2 -g -Wall -Wextra
CPPFLAGS += -I$(INCLUDE_DIR) -I$(RUNTIME_DIR) -I$(KERNEL_DIR)

KERNEL_CC ?= gcc
KERNEL_CFLAGS ?= -march=rv32imf_zicsr -mabi=ilp32f -c

DRIVER_KO := $(BUILD_DIR)/driver/evo_gpu_drv.ko

RUNTIME_OBJ := $(BUILD_DIR)/runtime/evo.o
RUNTIME_LIB := $(BUILD_DIR)/runtime/libevo.a

KERNEL_NAMES := vecadd elemul saxpy matmul2x2 vecadd_grid relu
KERNEL_OBJS := $(addprefix $(BUILD_DIR)/kernels/,$(addsuffix .o,$(KERNEL_NAMES)))
KERNEL_BINS := $(addprefix $(BUILD_DIR)/kernels/,$(addsuffix .bin,$(KERNEL_NAMES)))

SAMPLE_INFO := $(BUILD_DIR)/samples/info_test
SAMPLE_MMAP := $(BUILD_DIR)/samples/mmap_test
SAMPLE_MEMCPY := $(BUILD_DIR)/samples/memcpy_test
SAMPLE_LAUNCH := $(BUILD_DIR)/samples/launch_test
SAMPLE_VECADD := $(BUILD_DIR)/samples/vecadd_test
SAMPLE_ELEMUL := $(BUILD_DIR)/samples/elemul_test
SAMPLE_SAXPY := $(BUILD_DIR)/samples/saxpy_test
SAMPLE_MATMUL2X2 := $(BUILD_DIR)/samples/matmul2x2_test
SAMPLE_VECADD_GRID := $(BUILD_DIR)/samples/vecadd_grid_test
SAMPLE_RELU := $(BUILD_DIR)/samples/relu_test

.PHONY: all driver runtime kernels samples clean distclean driver-clean clean-source
.PHONY: load-driver unload-driver run-info run-mmap run-memcpy run-launch
.PHONY: run-vecadd run-elemul run-saxpy run-matmul2x2 run-vecadd-grid run-relu run-kernels

all: driver runtime kernels samples

driver:
	@mkdir -p $(BUILD_DIR)/driver
	$(MAKE) -C $(KDIR) M=$(DRIVER_DIR) modules
	cp $(DRIVER_DIR)/evo_gpu_drv.ko $(DRIVER_KO)
	$(MAKE) -C $(KDIR) M=$(DRIVER_DIR) clean

load-driver: driver
	-rmmod evo_gpu_drv 2>/dev/null
	insmod $(DRIVER_KO)

unload-driver:
	-rmmod evo_gpu_drv 2>/dev/null

runtime: $(RUNTIME_LIB)

$(RUNTIME_OBJ): $(RUNTIME_DIR)/evo.c $(RUNTIME_DIR)/evo.h $(INCLUDE_DIR)/evo_gpu_uapi.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

$(RUNTIME_LIB): $(RUNTIME_OBJ)
	$(AR) rcs $@ $^

kernels: $(KERNEL_BINS)

$(BUILD_DIR)/kernels/%.o: $(KERNEL_DIR)/%.S
	@mkdir -p $(dir $@)
	$(KERNEL_CC) $(KERNEL_CFLAGS) $< -o $@

$(BUILD_DIR)/kernels/%.bin: $(BUILD_DIR)/kernels/%.o
	$(OBJCOPY) -O binary -j .text $< $@

samples: $(SAMPLE_INFO) $(SAMPLE_MMAP) $(SAMPLE_MEMCPY) $(SAMPLE_LAUNCH) \
         $(SAMPLE_VECADD) $(SAMPLE_ELEMUL) $(SAMPLE_SAXPY) $(SAMPLE_MATMUL2X2) \
         $(SAMPLE_VECADD_GRID) $(SAMPLE_RELU)

$(SAMPLE_INFO): $(SAMPLES_DIR)/info_test.c $(INCLUDE_DIR)/evo_gpu_uapi.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< -o $@

$(SAMPLE_MMAP): $(SAMPLES_DIR)/mmap_test.c $(INCLUDE_DIR)/evo_gpu_uapi.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< -o $@

$(SAMPLE_MEMCPY): $(SAMPLES_DIR)/memcpy_test.c $(RUNTIME_LIB)
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_LAUNCH): $(SAMPLES_DIR)/launch_test.c $(RUNTIME_LIB)
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_VECADD): $(SAMPLES_DIR)/vecadd_test.c $(RUNTIME_LIB) $(KERNEL_DIR)/vecadd.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_ELEMUL): $(SAMPLES_DIR)/elemul_test.c $(RUNTIME_LIB) $(KERNEL_DIR)/elemul.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_SAXPY): $(SAMPLES_DIR)/saxpy_test.c $(RUNTIME_LIB) $(KERNEL_DIR)/saxpy.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_MATMUL2X2): $(SAMPLES_DIR)/matmul2x2_test.c $(RUNTIME_LIB) $(KERNEL_DIR)/matmul2x2.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_VECADD_GRID): $(SAMPLES_DIR)/vecadd_grid_test.c $(RUNTIME_LIB) $(KERNEL_DIR)/vecadd_grid.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

$(SAMPLE_RELU): $(SAMPLES_DIR)/relu_test.c $(RUNTIME_LIB) $(KERNEL_DIR)/relu.h
	@mkdir -p $(dir $@)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(RUNTIME_LIB) -o $@

run-info: $(SAMPLE_INFO)
	$(SAMPLE_INFO)

run-mmap: $(SAMPLE_MMAP)
	$(SAMPLE_MMAP)

run-memcpy: $(SAMPLE_MEMCPY)
	$(SAMPLE_MEMCPY)

run-launch: $(SAMPLE_LAUNCH)
	$(SAMPLE_LAUNCH)

run-vecadd: $(SAMPLE_VECADD) $(BUILD_DIR)/kernels/vecadd.bin
	cd $(BUILD_DIR)/samples && ./vecadd_test

run-elemul: $(SAMPLE_ELEMUL) $(BUILD_DIR)/kernels/elemul.bin
	cd $(BUILD_DIR)/samples && ./elemul_test

run-saxpy: $(SAMPLE_SAXPY) $(BUILD_DIR)/kernels/saxpy.bin
	cd $(BUILD_DIR)/samples && ./saxpy_test

run-matmul2x2: $(SAMPLE_MATMUL2X2) $(BUILD_DIR)/kernels/matmul2x2.bin
	cd $(BUILD_DIR)/samples && ./matmul2x2_test

run-vecadd-grid: $(SAMPLE_VECADD_GRID) $(BUILD_DIR)/kernels/vecadd_grid.bin
	cd $(BUILD_DIR)/samples && ./vecadd_grid_test

run-relu: $(SAMPLE_RELU) $(BUILD_DIR)/kernels/relu.bin
	cd $(BUILD_DIR)/samples && ./relu_test

run-kernels: run-vecadd run-elemul run-saxpy run-matmul2x2 run-vecadd-grid run-relu

driver-clean:
	$(MAKE) -C $(KDIR) M=$(DRIVER_DIR) clean

clean-source: driver-clean
	rm -f $(SAMPLES_DIR)/info_test $(SAMPLES_DIR)/mmap_test
	rm -f $(SAMPLES_DIR)/memcpy_test $(SAMPLES_DIR)/launch_test $(SAMPLES_DIR)/vecadd_test
	rm -f $(SAMPLES_DIR)/elemul_test $(SAMPLES_DIR)/saxpy_test
	rm -f $(SAMPLES_DIR)/matmul2x2_test $(SAMPLES_DIR)/vecadd_grid_test
	rm -f $(SAMPLES_DIR)/relu_test

clean: clean-source
	rm -rf $(BUILD_DIR)

distclean:
	rm -rf $(ROOT_DIR)/build
