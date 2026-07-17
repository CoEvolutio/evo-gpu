#ifndef EVO_GPU_KERNEL_SAXPY_H
#define EVO_GPU_KERNEL_SAXPY_H

#include <stdint.h>

/*
 * SAXPY 参数块。
 *
 * 每个 lane 计算一个 FP32 元素：
 *   out[threadIdx.x] = alpha * x[threadIdx.x] + y[threadIdx.x]
 */
typedef struct EvoSaxpyArgs {
    uint32_t x;      /* X 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t y;      /* Y 数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t out;    /* 输出数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    float alpha;     /* 标量 alpha，直接放在参数块中供 kernel flw 读取。 */
    uint32_t n;      /* 元素个数，当前 kernel 约定 n <= block_dim_x <= 32。 */
} EvoSaxpyArgs;

#endif /* EVO_GPU_KERNEL_SAXPY_H */
