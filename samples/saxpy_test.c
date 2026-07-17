#include <stdint.h>
#include <stdio.h>

#include "../kernels/saxpy.h"
#include "../runtime/evo.h"

#define SAXPY_N 8

int main(int argc, char **argv)
{
    const char *kernel_path = argc > 1 ? argv[1] : "../kernels/saxpy.bin";
    EvoDevice dev;
    uint32_t d_x;
    uint32_t d_y;
    uint32_t d_out;
    uint32_t d_args;
    uint32_t d_kernel;
    uint32_t grid_dim[3] = { 1, 1, 1 };
    uint32_t block_dim[3] = { SAXPY_N, 1, 1 };
    float x[SAXPY_N] = { 1, 2, 3, 4, 5, 6, 7, 8 };
    float y[SAXPY_N] = { 10, 20, 30, 40, 50, 60, 70, 80 };
    float out[SAXPY_N] = { 0 };
    EvoSaxpyArgs args;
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

    evoMalloc(&dev, &d_x, sizeof(x));
    evoMalloc(&dev, &d_y, sizeof(y));
    evoMalloc(&dev, &d_out, sizeof(out));
    evoMalloc(&dev, &d_args, sizeof(args));

    args.x = d_x;
    args.y = d_y;
    args.out = d_out;
    args.alpha = 2.5f;
    args.n = SAXPY_N;

    evoMemcpyHostToDevice(&dev, d_x, x, sizeof(x));
    evoMemcpyHostToDevice(&dev, d_y, y, sizeof(y));
    evoMemcpyHostToDevice(&dev, d_out, out, sizeof(out));
    evoMemcpyHostToDevice(&dev, d_args, &args, sizeof(args));

    ret = evoLaunchKernel(&dev, d_kernel, d_args, grid_dim, block_dim, 0);
    if (ret < 0) {
        printf("evoLaunchKernel failed: %d\n", ret);
        evoClose(&dev);
        return 1;
    }

    evoMemcpyDeviceToHost(&dev, out, d_out, sizeof(out));

    for (int i = 0; i < SAXPY_N; i++) {
        float expected = args.alpha * x[i] + y[i];

        printf("out[%d] = %.1f\n", i, out[i]);
        if (out[i] != expected) {
            printf("saxpy mismatch at %d: got %.1f expected %.1f\n",
                   i, out[i], expected);
            evoClose(&dev);
            return 1;
        }
    }

    printf("saxpy test passed\n");
    evoClose(&dev);
    return 0;
}
