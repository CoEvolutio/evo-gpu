#include <stdint.h>
#include <stdio.h>

#include "../kernels/relu.h"
#include "../runtime/evo.h"

#define RELU_N 10

int main(int argc, char **argv)
{
    const char *kernel_path = argc > 1 ? argv[1] : "../kernels/relu.bin";
    EvoDevice dev;
    uint32_t d_in;
    uint32_t d_out;
    uint32_t d_args;
    uint32_t d_kernel;
    uint32_t grid_dim[3] = { 2, 1, 1 };
    uint32_t block_dim[3] = { 8, 1, 1 };
    float in[RELU_N] = { -3.5f, -1.0f, -0.25f, 0.0f, 0.5f,
                         1.0f, 2.5f, -8.0f, 4.0f, -6.0f };
    float out[RELU_N] = { 0 };
    EvoReluArgs args;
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

    evoMalloc(&dev, &d_in, sizeof(in));
    evoMalloc(&dev, &d_out, sizeof(out));
    evoMalloc(&dev, &d_args, sizeof(args));

    args.in = d_in;
    args.out = d_out;
    args.n = RELU_N;

    evoMemcpyHostToDevice(&dev, d_in, in, sizeof(in));
    evoMemcpyHostToDevice(&dev, d_out, out, sizeof(out));
    evoMemcpyHostToDevice(&dev, d_args, &args, sizeof(args));

    ret = evoLaunchKernel(&dev, d_kernel, d_args, grid_dim, block_dim, 0);
    if (ret < 0) {
        printf("evoLaunchKernel failed: %d\n", ret);
        evoClose(&dev);
        return 1;
    }

    evoMemcpyDeviceToHost(&dev, out, d_out, sizeof(out));

    for (int i = 0; i < RELU_N; i++) {
        float expected = in[i] < 0.0f ? 0.0f : in[i];

        printf("out[%d] = %.2f\n", i, out[i]);
        if (out[i] != expected) {
            printf("relu mismatch at %d: got %.2f expected %.2f\n",
                   i, out[i], expected);
            evoClose(&dev);
            return 1;
        }
    }

    printf("relu test passed\n");
    evoClose(&dev);
    return 0;
}
