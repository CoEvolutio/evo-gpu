# Kernel ABI

当前 kernel 是一段 RV32 指令流，由 QEMU GPGPU core 的解释器执行。

## 参数传递

runtime 将参数块放入 VRAM，然后把参数块偏移写入
`EVO_GPU_REG_KERNEL_ARGS_*`。设备执行 lane 前会把该偏移放入
`x10(a0)`。

kernel 约定：

- `x10(a0)`：参数块的 VRAM 偏移。
- `mhartid`：当前 lane/thread id。
- `ebreak`：当前 lane 的 kernel 正常结束。

## 地址模型

kernel 中的 load/store 地址都是 VRAM 偏移。比如：

```asm
lw  x11, 0(x10)   # 从参数块读取 A 数组的 VRAM 偏移
flw f1, 0(x11)    # 从 VRAM 中读取 A[tid]
```

## 下一步扩展

后续如果要跑 CNN，建议先补足三类 kernel 能力：

- elementwise：ReLU、bias add、向量加。
- reduction：sum/max，用于 pooling 或归约。
- matmul/conv：先实现小规模 GEMM，再把卷积 lowering 到 GEMM。
