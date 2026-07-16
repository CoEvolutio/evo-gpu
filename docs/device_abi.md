# 设备 ABI

EvoGPU 通过 guest Linux 驱动控制 QEMU GPGPU 设备。

## PCI 设备

- Vendor ID: `0x1234`
- Device ID: `0x1337`
- 驱动节点：`/dev/evo0`

## BAR

- BAR0：控制寄存器区，由内核驱动通过 `ioread32/iowrite32` 访问。
- BAR2：VRAM，由内核驱动通过 `mmap` 映射给用户态 runtime。

## 控制路径

runtime 通过 ioctl 调用驱动：

- `EVO_GPU_IOCTL_GET_INFO`：读取 dev id、version 和 VRAM 大小。
- `EVO_GPU_IOCTL_LAUNCH`：提交 kernel 地址、参数地址、grid/block 维度。

驱动收到 launch 后写 BAR0 寄存器，最后写 `DISPATCH` 触发设备执行。
