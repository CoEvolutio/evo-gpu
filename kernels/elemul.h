#ifndef EVO_GPU_KERNEL_ELEMUL_H
#define EVO_GPU_KERNEL_ELEMUL_H

#include <stdint.h>

/*
 * Elementwise multiply 参数块。
 *
 * 每个 lane 计算一个 FP32 元素：
 *   c[threadIdx.x] = a[threadIdx.x] * b[threadIdx.x]
 */
typedef struct EvoElemulArgs {
    uint32_t a;  /* A 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t b;  /* B 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t c;  /* C 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t n;  /* 元素个数，当前 kernel 约定 n <= block_dim_x <= 32。 */
} EvoElemulArgs;

#endif /* EVO_GPU_KERNEL_ELEMUL_H */
