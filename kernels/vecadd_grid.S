/*
 * Grid-aware VecAdd kernel
 *
 * 约定：
 *   x10(a0) = EvoVecAddGridArgs 在 VRAM 中的地址
 *
 * 参数块布局：
 *   args + 0  = A 数组 VRAM 地址
 *   args + 4  = B 数组 VRAM 地址
 *   args + 8  = C 数组 VRAM 地址
 *   args + 12 = n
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

    lw    x20, 12(x10)                 /* x20 = args->n */
    bgeu  x5, x20, .Ldone              /* if global_i >= n, skip */

    slli  x9, x5, 2                    /* x9 = global_i * sizeof(float) */

    lw    x11, 0(x10)                  /* x11 = args->a */
    lw    x12, 4(x10)                  /* x12 = args->b */
    lw    x13, 8(x10)                  /* x13 = args->c */

    add   x11, x11, x9                 /* x11 = &A[global_i] */
    add   x12, x12, x9                 /* x12 = &B[global_i] */
    add   x13, x13, x9                 /* x13 = &C[global_i] */

    flw   f1, 0(x11)                   /* f1 = A[global_i] */
    flw   f2, 0(x12)                   /* f2 = B[global_i] */
    fadd.s f3, f1, f2                  /* f3 = A[global_i] + B[global_i] */
    fsw   f3, 0(x13)                   /* C[global_i] = f3 */

.Ldone:
    ebreak
