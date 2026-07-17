# EvoGPU

EvoGPU 是给当前 QEMU GPGPU 设备配套的最小类 CUDA 软件栈。
它已经从 QEMU 设备模型目录中独立出来，后续可以单独演进驱动、
runtime、kernel ABI、sample 和编译工具链。

使用的GPGPU外设参考：[qemu-camp-GPGPU](https://github.com/CoEvolutio/qemu-camp-GPGPU/tree/main/hw/gpgpu)

## 目录结构

```text
include/   用户态和内核态共享的 UAPI
driver/    guest Linux PCI 字符设备驱动，生成 evo_gpu_drv.ko
runtime/   用户态类 CUDA API，生成 libevo.a
kernels/   当前设备解释器可执行的 RV32 kernel
samples/   info/mmap/memcpy/launch/kernel 测试程序
docs/      设备 ABI、kernel ABI 和 runtime API 说明
```

## 在 guest 中构建

当前 QEMU 启动脚本只共享仓库根目录，所以在 guest 里进入：

```sh
cd evo-gpu
make
```

构建产物会进入 `build/<架构>-<内核版本>/`。这样 host 和 guest 共用
同一个目录时，不同架构的二进制不会互相覆盖。

加载驱动：

```sh
make load-driver
```

运行 smoke tests：

```sh
make run-info
make run-mmap
make run-memcpy
make run-launch
make run-kernels
```

如果要直接运行 sample，可以进入当前 guest 对应的 build 目录：

```sh
cd build/$(uname -m)-$(uname -r)/samples
./info_test
```

## 与 QEMU 设备的边界

EvoGPU 不包含 QEMU 设备模型。它只依赖 QEMU GPGPU 对外暴露的
PCI ID、BAR 布局、MMIO 寄存器和 kernel ABI。这样软件栈可以保持独立，
而 `hw/gpgpu` 继续作为“硬件模型”演进。

## TODO

EvoGPU 的目标不是一次性复刻完整 CUDA，而是沿着“可运行、可解释、
可扩展”的方向，把当前最小软件栈逐步补成一个能承载 CNN demo 的
教学型 GPGPU software stack。

### 0. 当前基线

- [x] guest PCI driver：绑定 QEMU GPGPU 设备并创建 `/dev/evo0`。
- [x] runtime 基础通道：`open + ioctl + mmap`。
- [x] 设备内存基础操作：`evoMalloc`、H2D、D2H。
- [x] kernel launch：把 kernel 地址、参数地址、grid/block 写给驱动。
- [x] 最小 kernel demo：`vecadd`、`elemul`、`saxpy`、`matmul2x2`、`vecadd_grid`、`relu`。

### 1. Driver 层：把设备能力暴露稳定

- [ ] 规范化错误码和日志，保证 `dmesg` 能清楚区分 probe、mmap、launch 失败。
- [ ] 在 `GET_INFO` 中返回更多设备能力：warp/lane 数、最大 grid/block、支持的 ISA/feature bit。
- [ ] 增加 launch 前参数校验：kernel/args 地址范围、grid/block 合法性、shared memory 上限。
- [ ] 增加简单同步接口：`EVO_GPU_IOCTL_SYNC` 或状态轮询，避免 runtime 假设 kernel 立即完成。
- [ ] 预留中断/MSI-X 路径，用于后续把 busy-wait 改成事件通知。

### 2. Runtime 层：靠近 CUDA Runtime API

- [ ] 把 `EvoDevice` 拆成显式 context：`evoInit`、`evoDeviceGet`、`evoCtxCreate`。
- [ ] 补齐内存 API：`evoFree`、`evoMemset`、`evoMemcpy` 方向枚举、边界检查。
- [ ] 设计 stream API 的最小版本：`evoStreamCreate`、`evoStreamSynchronize`。
- [ ] 引入统一错误类型：`EvoResult`、`evoGetErrorString`。
- [ ] 增加 kernel module 缓存：同一个 `.bin` 不重复加载到 VRAM。

### 3. Kernel ABI：让 kernel 更像 GPU kernel

- [x] 明确内置 CSR 约定：`threadIdx`、`blockIdx`、`blockDim`、`gridDim` 如何被 kernel 读取。
- [x] 支持 `n` 边界判断所需的基础分支指令，避免 kernel 只能假设 `n == blockDim.x`。
- [ ] 设计参数块 ABI：标量、指针、维度、对齐规则都写入文档。
- [ ] 支持 shared memory 的地址空间和访问接口。
- [ ] 为常用 kernel 写 ABI 测试：空 kernel、越界 kernel、多 block kernel、参数读取 kernel。

### 4. 编程模型：先降低手写 kernel 的成本

- [ ] 第一阶段：保留 RV32 汇编 kernel，提供清晰模板、寄存器约定和参数块模板。
- [ ] 第二阶段：整理 kernel 宏库，封装常见模式：读取内置 CSR、加载参数、边界判断、H2D/D2H 测试。
- [ ] 第三阶段：为 CNN 所需算子写固定模板：elementwise、matmul、conv2d、pooling、softmax。
- [ ] 第四阶段：写一个极小 kernel 生成器，可以用 Python 或 C 宏生成重复性的 RV32 指令。
- [ ] MLIR 暂时不进入主线。等 CNN demo 跑通、kernel ABI 稳定后，再考虑把 MLIR 作为自动化编译入口。

### 5. 算子库：先补 CNN 需要的最小集合

- [ ] `vector_add`：验证基础 launch、H2D、D2H。
- [x] `vecadd_grid`：验证 `threadIdx/blockIdx/blockDim` 和 `n` 边界判断。
- [x] `elemul` / `saxpy`：验证 FP32 multiply 和 multiply-add。
- [x] `matmul2x2`：验证展开版矩阵乘。
- [x] `relu`：验证 FP32 符号判断和 elementwise kernel。
- [ ] `sigmoid`：验证更复杂的 elementwise kernel。
- [ ] `matmul`：先做 naive 版本，再考虑 tiling/shared memory。
- [ ] `conv2d`：第一版可以 im2col + matmul，后续再做 direct conv。
- [ ] `maxpool2d` / `avgpool2d`：验证 reduction 和边界处理。
- [ ] `softmax`：验证多步 kernel 和 reduction。

### 6. CNN Demo：端到端证明外部效应

- [ ] 固定一个小模型：Conv -> ReLU -> Pool -> FC -> Softmax。
- [ ] 先用 C sample 手写调用 runtime 和 kernel，跑通 Host -> Device -> Host。
- [ ] 加 golden output，对比 CPU 参考实现。
- [ ] 记录每层耗时和数据搬运耗时，形成最小 profiler 输出。
- [ ] 再考虑接入 ONNX/MLIR，把模型描述自动 lowering 到 EvoGPU runtime 调用。

### 7. 后续编译栈：CNN 跑通后再引入 MLIR

- [ ] 先定义稳定的 EvoGPU kernel ABI 和算子调用约定。
- [ ] 设计 `EvoIR` 或直接使用 MLIR dialect 表达 kernel launch、memory copy 和 tensor op。
- [ ] 从 `linalg/affine/scf` lowering 到 EvoGPU kernel 模板或 RV32 指令。
- [ ] 让 MLIR 生成 runtime 调用代码，逐步替代手写 sample。

### 8. 工程化

- [ ] CI：至少编译 runtime/samples，并用 `make -n driver` 检查 Makefile。
- [ ] 文档：保持 `device_abi.md`、`kernel_abi.md`、`runtime_api.md` 和代码同步。
- [ ] 版本：给 UAPI 增加 `EVO_GPU_UAPI_VERSION`，避免 driver/runtime 不匹配。
- [ ] 发布：把 sample、driver、runtime 分成清晰的构建目标和安装目标。
