/*
 * Elementwise multiply kernel
 *
 * 约定：
 *   x10(a0) = EvoElemulArgs 在 VRAM 中的地址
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
    lw    x20, 12(x10)         /* x20 = args->n */
    bgeu  x5, x20, .Ldone      /* if threadIdx.x >= n, skip */

    slli  x6, x5, 2            /* x6 = tid * sizeof(float) */

    lw    x11, 0(x10)          /* x11 = args->a */
    lw    x12, 4(x10)          /* x12 = args->b */
    lw    x13, 8(x10)          /* x13 = args->c */

    add   x11, x11, x6         /* x11 = &A[tid] */
    add   x12, x12, x6         /* x12 = &B[tid] */
    add   x13, x13, x6         /* x13 = &C[tid] */

    flw   f1, 0(x11)           /* f1 = A[tid] */
    flw   f2, 0(x12)           /* f2 = B[tid] */
    fmul.s f3, f1, f2          /* f3 = A[tid] * B[tid] */
    fsw   f3, 0(x13)           /* C[tid] = f3 */

.Ldone:
    ebreak
