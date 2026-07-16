# EvoGPU

EvoGPU 是给当前 QEMU GPGPU 设备配套的最小类 CUDA 软件栈。
它已经从 QEMU 设备模型目录中独立出来，后续可以单独演进驱动、
runtime、kernel ABI、sample 和编译工具链。

## 目录结构

```text
include/   用户态和内核态共享的 UAPI
driver/    guest Linux PCI 字符设备驱动，生成 evo_gpu_drv.ko
runtime/   用户态类 CUDA API，生成 libevo.a
kernels/   当前设备解释器可执行的 RV32 kernel
samples/   info/mmap/memcpy/launch/vecadd 测试程序
docs/      设备 ABI、kernel ABI 和 runtime API 说明
```

## 在 guest 中构建

当前 QEMU 启动脚本只共享仓库根目录，所以在 guest 里进入：

```sh
cd /mnt/host/software/evo-gpu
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
make run-vecadd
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

## 推到独立 GitHub 仓库

如果只想发布 EvoGPU 软件栈，不要把整个 QEMU 仓库推上去。建议新建一个
独立仓库，然后只把 `software/evo-gpu` 作为仓库根目录提交。

使用 GitHub CLI 时可以直接创建并推送：

```sh
mkdir -p /root/evo-gpu-repo
cd /mnt/host/software/evo-gpu
tar --exclude='./build' -cf - . | tar -C /root/evo-gpu-repo -xf -
cd /root/evo-gpu-repo
git init
git add .
git commit -m "Initial EvoGPU software stack"
gh repo create CoEvolutio/evo-gpu --public --source=. --remote=origin --push
```

如果不用 GitHub CLI，就先在 GitHub 网页上创建空仓库，再执行：

```sh
cd /root/evo-gpu-repo
git remote add origin git@github.com:CoEvolutio/evo-gpu.git
git branch -M main
git push -u origin main
```
