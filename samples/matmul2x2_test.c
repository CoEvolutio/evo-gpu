#include <stdint.h>
#include <stdio.h>

#include "../kernels/matmul2x2.h"
#include "../runtime/evo.h"

int main(int argc, char **argv)
{
    const char *kernel_path = argc > 1 ? argv[1] : "../kernels/matmul2x2.bin";
    EvoDevice dev;
    uint32_t d_a;
    uint32_t d_b;
    uint32_t d_c;
    uint32_t d_args;
    uint32_t d_kernel;
    uint32_t grid_dim[3] = { 1, 1, 1 };
    uint32_t block_dim[3] = { 4, 1, 1 };
    float a[4] = {
        1, 2,
        3, 4,
    };
    float b[4] = {
        5, 6,
        7, 8,
    };
    float expected[4] = {
        19, 22,
        43, 50,
    };
    float c[4] = { 0 };
    EvoMatmul2x2Args args;
    int ret;

    ret = evoOpen(&dev);
    if (ret < 0) {
        printf("evoOpen failed: %d\n", ret);
        return 1;
    }

    ret = evoLoadKernelFromFile(&dev, kernel_path, &d_kernel);
    if (ret < 0) {
        printf("load kernel failed: %d (%s)\n", ret, kernel_path);
        evoClose(&dev);
        return 1;
    }

    evoMalloc(&dev, &d_a, sizeof(a));
    evoMalloc(&dev, &d_b, sizeof(b));
    evoMalloc(&dev, &d_c, sizeof(c));
    evoMalloc(&dev, &d_args, sizeof(args));

    args.a = d_a;
    args.b = d_b;
    args.c = d_c;

    evoMemcpyHostToDevice(&dev, d_a, a, sizeof(a));
    evoMemcpyHostToDevice(&dev, d_b, b, sizeof(b));
    evoMemcpyHostToDevice(&dev, d_c, c, sizeof(c));
    evoMemcpyHostToDevice(&dev, d_args, &args, sizeof(args));

    ret = evoLaunchKernel(&dev, d_kernel, d_args, grid_dim, block_dim, 0);
    if (ret < 0) {
        printf("evoLaunchKernel failed: %d\n", ret);
        evoClose(&dev);
        return 1;
    }

    evoMemcpyDeviceToHost(&dev, c, d_c, sizeof(c));

    for (int i = 0; i < 4; i++) {
        printf("c[%d] = %.1f\n", i, c[i]);
        if (c[i] != expected[i]) {
            printf("matmul2x2 mismatch at %d: got %.1f expected %.1f\n",
                   i, c[i], expected[i]);
            evoClose(&dev);
            return 1;
        }
    }

    printf("matmul2x2 test passed\n");
    evoClose(&dev);
    return 0;
}
