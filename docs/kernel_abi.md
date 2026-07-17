# Kernel ABI

当前 kernel 是一段 RV32 指令流，由 QEMU GPGPU core 的解释器执行。

## 参数传递

runtime 将参数块放入 VRAM，然后把参数块偏移写入
`EVO_GPU_REG_KERNEL_ARGS_*`。设备执行 lane 前会把该偏移放入
`x10(a0)`。

kernel 约定：

- `x10(a0)`：参数块的 VRAM 偏移。
- `csrrs rd, CSR, x0`：读取 EvoGPU 暴露的内置坐标和执行信息。
- `ebreak`：当前 lane 的 kernel 正常结束。

## 内置 CSR

EvoGPU 使用自定义 CSR 暴露 CUDA 风格的内置坐标。kernel 通过
`csrrs rd, CSR, x0` 读取，只读不写。

| CSR | 名称 | 含义 |
| --- | --- | --- |
| `0x7c0` | `EVO_CSR_THREAD_ID_X` | `threadIdx.x` |
| `0x7c1` | `EVO_CSR_THREAD_ID_Y` | `threadIdx.y` |
| `0x7c2` | `EVO_CSR_THREAD_ID_Z` | `threadIdx.z` |
| `0x7c3` | `EVO_CSR_BLOCK_ID_X` | `blockIdx.x` |
| `0x7c4` | `EVO_CSR_BLOCK_ID_Y` | `blockIdx.y` |
| `0x7c5` | `EVO_CSR_BLOCK_ID_Z` | `blockIdx.z` |
| `0x7c6` | `EVO_CSR_BLOCK_DIM_X` | `blockDim.x` |
| `0x7c7` | `EVO_CSR_BLOCK_DIM_Y` | `blockDim.y` |
| `0x7c8` | `EVO_CSR_BLOCK_DIM_Z` | `blockDim.z` |
| `0x7c9` | `EVO_CSR_GRID_DIM_X` | `gridDim.x` |
| `0x7ca` | `EVO_CSR_GRID_DIM_Y` | `gridDim.y` |
| `0x7cb` | `EVO_CSR_GRID_DIM_Z` | `gridDim.z` |
| `0x7cc` | `EVO_CSR_WARP_ID` | 当前 warp id |
| `0x7cd` | `EVO_CSR_LANE_ID` | 当前 warp 内 lane id |

一维 kernel 的全局下标通常写成：

```asm
csrrs x5, EVO_CSR_THREAD_ID_X, x0
csrrs x6, EVO_CSR_BLOCK_ID_X, x0
csrrs x7, EVO_CSR_BLOCK_DIM_X, x0
mul   x8, x6, x7
add   x5, x8, x5       # x5 = blockIdx.x * blockDim.x + threadIdx.x
```

## 地址模型

kernel 中的 load/store 地址都是 VRAM 偏移。比如：

```asm
lw  x11, 0(x10)   # 从参数块读取 A 数组的 VRAM 偏移
flw f1, 0(x11)    # 从 VRAM 中读取 A[tid]
```

## 分支指令

设备解释器当前支持 RV32 B-type 条件分支：

- `beq`
- `bne`
- `blt`
- `bge`
- `bltu`
- `bgeu`

kernel 可以用它们做边界判断，例如：

```asm
lw    x20, 12(x10)       # x20 = n
bgeu  x5, x20, .Ldone    # if global_i >= n, skip
```

这使得 launch 的线程数可以大于实际元素数，kernel 不再必须假设
`n == gridDim.x * blockDim.x`。

## FP32 符号判断

ReLU 这类 kernel 需要判断 FP32 是否为负。当前 ABI 推荐使用
`fmv.x.w` 把 FP32 原始 bit 搬到整数寄存器，再用整数分支判断符号位：

```asm
flw     f1, 0(x11)
fmv.x.w x13, f1
blt     x13, x0, .Lzero
```

这不是数值转换，而是 bit 级移动，因此 `-0.25f` 这类负小数也会被正确识别。

## 下一步扩展

后续如果要跑 CNN，建议先补足三类 kernel 能力：

- elementwise：ReLU、bias add、向量加。
- reduction：sum/max，用于 pooling 或归约。
- matmul/conv：先实现小规模 GEMM，再把卷积 lowering 到 GEMM。

## 当前可用 kernel

当前仓库提供的 kernel 覆盖了基础 FP32 算术、内存访问、多 block
坐标读取和简单条件分支。

- `vecadd`：`c[i] = a[i] + b[i]`
- `elemul`：`c[i] = a[i] * b[i]`
- `saxpy`：`out[i] = alpha * x[i] + y[i]`
- `matmul2x2`：固定展开的 `2x2` FP32 矩阵乘
- `vecadd_grid`：使用 `blockIdx.x/blockDim.x/threadIdx.x` 和 `bgeu`
  处理 `n` 边界的一维向量加
- `relu`：使用 `fmv.x.w` 检查 FP32 符号位的 elementwise ReLU

后续要继续走向 CNN，还需要补浮点比较、整数/浮点类型转换、更多 load/store
形式、循环跳转、同步语义和 shared memory。
