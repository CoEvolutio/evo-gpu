#ifndef EVO_GPU_KERNEL_MATMUL2X2_H
#define EVO_GPU_KERNEL_MATMUL2X2_H

#include <stdint.h>

/*
 * 固定 2x2 FP32 矩阵乘参数块。
 *
 * 当前 GPGPU 解释器还没有 branch/loop/div/shift-right，所以先提供一个
 * 完全展开的 2x2 kernel。四个 lane 分别计算 C 的四个元素：
 *   C = A(2x2) * B(2x2)
 */
typedef struct EvoMatmul2x2Args {
    uint32_t a;  /* A 矩阵在 VRAM 中的起始地址，row-major FP32[4]。 */
    uint32_t b;  /* B 矩阵在 VRAM 中的起始地址，row-major FP32[4]。 */
    uint32_t c;  /* C 矩阵在 VRAM 中的起始地址，row-major FP32[4]。 */
} EvoMatmul2x2Args;

#endif /* EVO_GPU_KERNEL_MATMUL2X2_H */
