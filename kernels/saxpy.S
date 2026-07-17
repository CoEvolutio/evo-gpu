/*
 * SAXPY kernel
 *
 * 约定：
 *   x10(a0) = EvoSaxpyArgs 在 VRAM 中的地址
 *
 * 参数块布局：
 *   args + 0  = X 数组 VRAM 地址
 *   args + 4  = Y 数组 VRAM 地址
 *   args + 8  = OUT 数组 VRAM 地址
 *   args + 12 = alpha FP32 原始值
 *   args + 16 = n
 */
#include "evo_kernel_abi.h"

    .section .text
    .globl _start
_start:
    csrrs x5, EVO_CSR_THREAD_ID_X, x0  /* x5 = threadIdx.x */
    lw    x20, 16(x10)         /* x20 = args->n */
    bgeu  x5, x20, .Ldone      /* if threadIdx.x >= n, skip */

    slli  x6, x5, 2            /* x6 = tid * sizeof(float) */

    lw    x11, 0(x10)          /* x11 = args->x */
    lw    x12, 4(x10)          /* x12 = args->y */
    lw    x13, 8(x10)          /* x13 = args->out */

    add   x11, x11, x6         /* x11 = &X[tid] */
    add   x12, x12, x6         /* x12 = &Y[tid] */
    add   x13, x13, x6         /* x13 = &OUT[tid] */

    flw   f1, 12(x10)          /* f1 = alpha */
    flw   f2, 0(x11)           /* f2 = X[tid] */
    flw   f3, 0(x12)           /* f3 = Y[tid] */
    fmul.s f4, f1, f2          /* f4 = alpha * X[tid] */
    fadd.s f5, f4, f3          /* f5 = alpha * X[tid] + Y[tid] */
    fsw   f5, 0(x13)           /* OUT[tid] = f5 */

.Ldone:
    ebreak
