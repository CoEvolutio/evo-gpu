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

KERNEL_OBJ := $(BUILD_DIR)/kernels/vecadd.o
KERNEL_BIN := $(BUILD_DIR)/kernels/vecadd.bin

SAMPLE_INFO := $(BUILD_DIR)/samples/info_test
SAMPLE_MMAP := $(BUILD_DIR)/samples/mmap_test
SAMPLE_MEMCPY := $(BUILD_DIR)/samples/memcpy_test
SAMPLE_LAUNCH := $(BUILD_DIR)/samples/launch_test
SAMPLE_VECADD := $(BUILD_DIR)/samples/vecadd_test

.PHONY: all driver runtime kernels samples clean distclean driver-clean clean-source
.PHONY: load-driver unload-driver run-info run-mmap run-memcpy run-launch run-vecadd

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

kernels: $(KERNEL_BIN)

$(KERNEL_OBJ): $(KERNEL_DIR)/vecadd.S
	@mkdir -p $(dir $@)
	$(KERNEL_CC) $(KERNEL_CFLAGS) $< -o $@

$(KERNEL_BIN): $(KERNEL_OBJ)
	$(OBJCOPY) -O binary -j .text $< $@

samples: $(SAMPLE_INFO) $(SAMPLE_MMAP) $(SAMPLE_MEMCPY) $(SAMPLE_LAUNCH) $(SAMPLE_VECADD)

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

run-info: $(SAMPLE_INFO)
	$(SAMPLE_INFO)

run-mmap: $(SAMPLE_MMAP)
	$(SAMPLE_MMAP)

run-memcpy: $(SAMPLE_MEMCPY)
	$(SAMPLE_MEMCPY)

run-launch: $(SAMPLE_LAUNCH)
	$(SAMPLE_LAUNCH)

run-vecadd: $(SAMPLE_VECADD) $(KERNEL_BIN)
	cd $(BUILD_DIR)/samples && ./vecadd_test

driver-clean:
	$(MAKE) -C $(KDIR) M=$(DRIVER_DIR) clean

clean-source: driver-clean
	rm -f $(SAMPLES_DIR)/info_test $(SAMPLES_DIR)/mmap_test
	rm -f $(SAMPLES_DIR)/memcpy_test $(SAMPLES_DIR)/launch_test $(SAMPLES_DIR)/vecadd_test

clean: clean-source
	rm -rf $(BUILD_DIR)

distclean:
	rm -rf $(ROOT_DIR)/build
