#include <stdint.h>
#include <stdio.h>

#include "../kernels/vecadd_grid.h"
#include "../runtime/evo.h"

#define VECADD_GRID_N 10

int main(int argc, char **argv)
{
    const char *kernel_path = argc > 1 ? argv[1] : "../kernels/vecadd_grid.bin";
    EvoDevice dev;
    uint32_t d_a;
    uint32_t d_b;
    uint32_t d_c;
    uint32_t d_args;
    uint32_t d_kernel;
    uint32_t grid_dim[3] = { 2, 1, 1 };
    uint32_t block_dim[3] = { 8, 1, 1 };
    float a[VECADD_GRID_N] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 };
    float b[VECADD_GRID_N] = { 10, 20, 30, 40, 50, 60, 70, 80, 90, 100 };
    float c[VECADD_GRID_N] = { 0 };
    EvoVecAddGridArgs args;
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
    args.n = VECADD_GRID_N;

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

    for (int i = 0; i < VECADD_GRID_N; i++) {
        float expected = a[i] + b[i];

        printf("c[%d] = %.1f\n", i, c[i]);
        if (c[i] != expected) {
            printf("vecadd_grid mismatch at %d: got %.1f expected %.1f\n",
                   i, c[i], expected);
            evoClose(&dev);
            return 1;
        }
    }

    printf("vecadd_grid test passed\n");
    evoClose(&dev);
    return 0;
}
