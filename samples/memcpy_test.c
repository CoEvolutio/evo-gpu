#include <stdio.h>

#include "../runtime/evo.h"

int main(void)
{
    EvoDevice dev;
    uint32_t d_a;
    float a[4] = {1, 2, 3, 4};
    float b[4] = {0};

    if (evoOpen(&dev) < 0) {
        printf("evoOpen failed\n");
        return 1;
    }

    evoMalloc(&dev, &d_a, sizeof(a));
    evoMemcpyHostToDevice(&dev, d_a, a, sizeof(a));
    evoMemcpyDeviceToHost(&dev, b, d_a, sizeof(b));

    for (int i = 0; i < 4; i++) {
        printf("b[%d] = %.1f\n", i, b[i]);
    }

    evoClose(&dev);
    return 0;
}
