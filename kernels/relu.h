#ifndef EVO_GPU_KERNEL_RELU_H
#define EVO_GPU_KERNEL_RELU_H

#include <stdint.h>

/*
 * ReLU 参数块。
 *
 * 每个 lane 处理一个 FP32 元素：
 *   out[i] = in[i] < 0 ? 0.0f : in[i]
 */
typedef struct EvoReluArgs {
    uint32_t in;   /* 输入数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t out;  /* 输出数组在 VRAM 中的起始地址，元素类型为 FP32。 */
    uint32_t n;    /* 元素个数。 */
} EvoReluArgs;

#endif /* EVO_GPU_KERNEL_RELU_H */
