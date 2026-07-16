#ifndef EVO_GPU_UAPI_H
#define EVO_GPU_UAPI_H

#include <linux/ioctl.h>
#include <linux/types.h>

/*
 * EvoGPU guest 用户 ABI
 * ----------------------------
 *
 * 本头文件定义用户态 runtime 与 guest 内核驱动之间的稳定边界。
 * 它只描述“软件栈如何控制 QEMU GPGPU 设备”，不依赖 QEMU 内部头文件。
 *
 * 约定：
 *   - ioctl 负责控制路径，例如查询设备信息和提交 kernel；
 *   - mmap 负责数据路径，将 BAR2/VRAM 映射到用户态；
 *   - 所有 device pointer 都是 VRAM 偏移，不是普通用户态指针。
 */

/* QEMU GPGPU 虚拟 PCI 设备 ID。 */
#define EVO_GPU_PCI_VENDOR_ID 0x1234
#define EVO_GPU_PCI_DEVICE_ID 0x1337

/*
 * BAR 布局。
 *
 * BAR0 是控制寄存器区，只由内核驱动访问；
 * BAR2 是 VRAM，驱动通过 mmap 暴露给 runtime。
 */
#define EVO_GPU_BAR_CTRL 0
#define EVO_GPU_BAR_VRAM 2

/* 设备信息寄存器。 */
#define EVO_GPU_REG_DEV_ID        0x0000
#define EVO_GPU_REG_DEV_VERSION   0x0004
#define EVO_GPU_REG_VRAM_SIZE_LO  0x000c
#define EVO_GPU_REG_VRAM_SIZE_HI  0x0010

/* kernel dispatch 相关寄存器。 */
#define EVO_GPU_REG_GLOBAL_CTRL     0x0100
#define EVO_GPU_REG_GLOBAL_STATUS   0x0104
#define EVO_GPU_REG_KERNEL_ADDR_LO  0x0300
#define EVO_GPU_REG_KERNEL_ADDR_HI  0x0304
#define EVO_GPU_REG_KERNEL_ARGS_LO  0x0308
#define EVO_GPU_REG_KERNEL_ARGS_HI  0x030c
#define EVO_GPU_REG_GRID_DIM_X      0x0310
#define EVO_GPU_REG_GRID_DIM_Y      0x0314
#define EVO_GPU_REG_GRID_DIM_Z      0x0318
#define EVO_GPU_REG_BLOCK_DIM_X     0x031c
#define EVO_GPU_REG_BLOCK_DIM_Y     0x0320
#define EVO_GPU_REG_BLOCK_DIM_Z     0x0324
#define EVO_GPU_REG_SHARED_MEM_SIZE 0x0328
#define EVO_GPU_REG_DISPATCH        0x0330

#define EVO_GPU_CTRL_ENABLE         (1u << 0)
#define EVO_GPU_STATUS_READY        (1u << 0)
#define EVO_GPU_STATUS_BUSY         (1u << 1)
#define EVO_GPU_STATUS_ERROR        (1u << 2)

/* runtime 通过 GET_INFO 获取的设备能力摘要。 */
struct evo_gpu_info {
    __u64 vram_size;
    __u32 dev_id;
    __u32 version;
};

/*
 * 一次 kernel launch 的描述符。
 *
 * kernel_addr 和 args_addr 都是 VRAM 内偏移。驱动收到该结构体后，
 * 将其翻译成 BAR0 寄存器写入，最后写 DISPATCH 触发设备执行。
 */
struct evo_gpu_kernel_params {
    __u32 grid_dim[3];
    __u32 block_dim[3];
    __u64 kernel_addr;
    __u64 args_addr;
    __u32 shared_mem;
};

/* ioctl magic 只需要在本 UAPI 内保持稳定。 */
#define EVO_GPU_IOC_MAGIC      'G'

#define EVO_GPU_IOCTL_GET_INFO \
    _IOR(EVO_GPU_IOC_MAGIC, 0, struct evo_gpu_info)
#define EVO_GPU_IOCTL_LAUNCH \
    _IOW(EVO_GPU_IOC_MAGIC, 1, struct evo_gpu_kernel_params)

#endif /* EVO_GPU_UAPI_H */
