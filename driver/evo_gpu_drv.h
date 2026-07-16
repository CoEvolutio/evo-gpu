#ifndef EVO_GPU_DRV_H
#define EVO_GPU_DRV_H

#include <linux/cdev.h>
#include <linux/device.h>
#include <linux/io.h>
#include <linux/pci.h>

#include "../include/evo_gpu_uapi.h"

/*
 * 一个被 EvoGPU 驱动绑定的 QEMU GPGPU PCI 设备实例。
 *
 * 当前软件栈先按单设备设计，但仍然把状态放在 per-device 结构中。
 * 这样 probe/remove/open/ioctl/mmap 都能通过同一个对象传递上下文，
 * 后续扩展多设备时不需要推翻整体结构。
 */
struct evo_gpu_dev {
    struct pci_dev *pdev;       /* Linux PCI 子系统提供的设备对象。 */
    void __iomem *bar0;         /* BAR0 控制寄存器的内核映射地址。 */

    resource_size_t vram_phys;  /* BAR2/VRAM 的 guest 物理起始地址。 */
    resource_size_t vram_len;   /* BAR2/VRAM 的长度。 */

    struct cdev cdev;           /* /dev/evo0 对应的字符设备。 */
    dev_t devt;                 /* 动态分配的设备号。 */
    struct device *device;      /* sysfs/devtmpfs 中的设备对象。 */
};

#endif /* EVO_GPU_DRV_H */
