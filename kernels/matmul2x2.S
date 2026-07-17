/*
 * Fixed 2x2 FP32 matmul kernel
 *
 * 约定：
 *   x10(a0) = EvoMatmul2x2Args 在 VRAM 中的地址
 *   block_dim_x = 4
 *
 * lane/thread 映射：
 *   tid = 0 -> C[0][0]
 *   tid = 1 -> C[0][1]
 *   tid = 2 -> C[1][0]
 *   tid = 3 -> C[1][1]
 *
 * 当前解释器没有右移/除法，所以 row/col 用下面的等价关系得到：
 *   col = tid & 1
 *   row_base_bytes = (tid - col) * sizeof(float)
 */
#include "evo_kernel_abi.h"

    .section .text
    .globl _start
_start:
    csrrs x5, EVO_CSR_THREAD_ID_X, x0  /* x5 = threadIdx.x */
    addi  x20, x0, 4           /* x20 = 4 */
    bgeu  x5, x20, .Ldone      /* if threadIdx.x >= 4, skip */

    andi  x6, x5, 1            /* x6 = col = tid & 1 */
    sub   x7, x5, x6           /* x7 = row * 2 */
    slli  x7, x7, 2            /* x7 = row_base_bytes */
    slli  x8, x5, 2            /* x8 = C offset = tid * sizeof(float) */

    lw    x11, 0(x10)          /* x11 = args->a */
    lw    x12, 4(x10)          /* x12 = args->b */
    lw    x13, 8(x10)          /* x13 = args->c */

    add   x14, x11, x7         /* x14 = &A[row][0] */
    addi  x15, x14, 4          /* x15 = &A[row][1] */
    slli  x16, x6, 2           /* x16 = col * sizeof(float) */
    add   x17, x12, x16        /* x17 = &B[0][col] */
    addi  x18, x17, 8          /* x18 = &B[1][col] */
    add   x19, x13, x8         /* x19 = &C[tid] */

    flw   f1, 0(x14)           /* f1 = A[row][0] */
    flw   f2, 0(x17)           /* f2 = B[0][col] */
    fmul.s f3, f1, f2          /* f3 = A[row][0] * B[0][col] */

    flw   f4, 0(x15)           /* f4 = A[row][1] */
    flw   f5, 0(x18)           /* f5 = B[1][col] */
    fmul.s f6, f4, f5          /* f6 = A[row][1] * B[1][col] */

    fadd.s f7, f3, f6          /* f7 = dot(A row, B col) */
    fsw   f7, 0(x19)           /* C[tid] = f7 */

.Ldone:
    ebreak
