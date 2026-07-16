#include <stdint.h>
#include <stdio.h>

#include "../runtime/evo.h"

/*
 * 单文件 launch 测试：
 * 这里直接内嵌一个最小 GPGPU kernel，避免再准备 empty.S/empty.bin。
 *
 * 0x00100073 是 RISC-V ebreak 指令的小端字节序。
 * 对当前模拟器来说，它表示 kernel 正常结束。
 */
static const uint8_t empty_kernel[] = {
    0x73, 0x00, 0x10, 0x00,
};

int main(void)
{
    EvoDevice dev;
    uint32_t kernel_addr;
    uint32_t grid_dim[3] = { 1, 1, 1 };
    uint32_t block_dim[3] = { 1, 1, 1 };
    int ret;

    ret = evoOpen(&dev);
    if (ret < 0) {
        printf("evoOpen failed: %d\n", ret);
        return 1;
    }

    ret = evoMalloc(&dev, &kernel_addr, sizeof(empty_kernel));
    if (ret < 0) {
        printf("evoMalloc kernel failed: %d\n", ret);
        evoClose(&dev);
        return 1;
    }

    ret = evoMemcpyHostToDevice(&dev, kernel_addr,
                                  empty_kernel, sizeof(empty_kernel));
    if (ret < 0) {
        printf("copy kernel failed: %d\n", ret);
        evoClose(&dev);
        return 1;
    }

    ret = evoLaunchKernel(&dev, kernel_addr, 0,
                            grid_dim, block_dim, 0);
    if (ret < 0) {
        printf("evoLaunchKernel failed: %d\n", ret);
        evoClose(&dev);
        return 1;
    }

    printf("launch test passed, kernel_addr=0x%08x\n", kernel_addr);

    evoClose(&dev);
    return 0;
}
