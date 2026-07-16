# Runtime API

runtime 位于 `runtime/evo.h`，提供最小类 CUDA 接口。

## 设备生命周期

- `evoOpen()`：打开设备、查询信息、mmap VRAM。
- `evoClose()`：释放 mmap 和文件描述符。

## 内存管理

- `evoMalloc()`：在 VRAM 中递增分配一段连续空间。
- `evoMemcpyHostToDevice()`：从用户态普通内存复制到 VRAM。
- `evoMemcpyDeviceToHost()`：从 VRAM 复制回用户态普通内存。

当前版本没有 `free`，因为第一阶段样例按一次性生命周期运行。
后续可以把 bump allocator 替换成 free list 或 page allocator。

## Kernel 启动

- `evoLoadKernelFromFile()`：把 RV32 kernel binary 放入 VRAM。
- `evoLaunchKernel()`：构造 launch 描述符并通过 ioctl 提交给驱动。

`args_addr` 是参数块的 VRAM 偏移。设备侧会把它放入 `x10(a0)`。
