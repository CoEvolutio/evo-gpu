#ifndef EVO_GPU_KERNEL_ABI_H
#define EVO_GPU_KERNEL_ABI_H

/*
 * EvoGPU kernel 内置 CSR。
 *
 * 这些值必须和 QEMU GPGPU core 中的 CSR_GPGPU_* 定义保持一致。
 * RV32 kernel 使用 csrrs rd, CSR, x0 读取它们。
 */
#define EVO_CSR_THREAD_ID_X 0x7c0
#define EVO_CSR_THREAD_ID_Y 0x7c1
#define EVO_CSR_THREAD_ID_Z 0x7c2
#define EVO_CSR_BLOCK_ID_X  0x7c3
#define EVO_CSR_BLOCK_ID_Y  0x7c4
#define EVO_CSR_BLOCK_ID_Z  0x7c5
#define EVO_CSR_BLOCK_DIM_X 0x7c6
#define EVO_CSR_BLOCK_DIM_Y 0x7c7
#define EVO_CSR_BLOCK_DIM_Z 0x7c8
#define EVO_CSR_GRID_DIM_X  0x7c9
#define EVO_CSR_GRID_DIM_Y  0x7ca
#define EVO_CSR_GRID_DIM_Z  0x7cb
#define EVO_CSR_WARP_ID     0x7cc
#define EVO_CSR_LANE_ID     0x7cd

#endif /* EVO_GPU_KERNEL_ABI_H */
