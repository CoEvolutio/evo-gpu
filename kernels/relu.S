/*
 * ReLU kernel
 *
 * 约定：
 *   x10(a0) = EvoReluArgs 在 VRAM 中的地址
 *
 * 参数块布局：
 *   args + 0 = 输入数组 VRAM 地址
 *   args + 4 = 输出数组 VRAM 地址
 *   args + 8 = n
 */
#include "evo_kernel_abi.h"

    .section .text
    .globl _start
_start:
    csrrs x5, EVO_CSR_THREAD_ID_X, x0  /* x5 = threadIdx.x */
    csrrs x6, EVO_CSR_BLOCK_ID_X, x0   /* x6 = blockIdx.x */
    csrrs x7, EVO_CSR_BLOCK_DIM_X, x0  /* x7 = blockDim.x */
    mul   x8, x6, x7                   /* x8 = blockIdx.x * blockDim.x */
    add   x5, x8, x5                   /* x5 = global thread index */

    lw    x20, 8(x10)                  /* x20 = args->n */
    bgeu  x5, x20, .Ldone              /* if global_i >= n, skip */

    slli  x9, x5, 2                    /* x9 = global_i * sizeof(float) */

    lw    x11, 0(x10)                  /* x11 = args->in */
    lw    x12, 4(x10)                  /* x12 = args->out */
    add   x11, x11, x9                 /* x11 = &in[global_i] */
    add   x12, x12, x9                 /* x12 = &out[global_i] */

    flw   f1, 0(x11)                   /* f1 = in[global_i] */
    fmv.x.w x13, f1                    /* x13 = FP32 原始 bit */
    blt   x13, x0, .Lzero              /* sign bit 为 1 时写 0.0f */

    fsw   f1, 0(x12)                   /* out[global_i] = in[global_i] */
    beq   x0, x0, .Ldone               /* 无条件跳过写零路径 */

.Lzero:
    sw    x0, 0(x12)                   /* out[global_i] = 0.0f */

.Ldone:
    ebreak
