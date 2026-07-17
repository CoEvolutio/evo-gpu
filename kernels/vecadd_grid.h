#ifndef EVO_GPU_KERNEL_VECADD_GRID_H
#define EVO_GPU_KERNEL_VECADD_GRID_H

#include <stdint.h>

/*
 * Grid-aware VecAdd 参数块。
 *
 * 每个 lane 使用 global index 访问数组：
 *   i = blockIdx.x * blockDim.x + threadIdx.x
 *   if (i < n) c[i] = a[i] + b[i]
 */
typedef struct EvoVecAddGridArgs {
    uint32_t a;  /* A 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t b;  /* B 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t c;  /* C 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t n;  /* 元素个数，允许小于 gridDim.x * blockDim.x。 */
} EvoVecAddGridArgs;

#endif /* EVO_GPU_KERNEL_VECADD_GRID_H */
