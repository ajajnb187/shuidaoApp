# NCNN 库文件目录

此目录用于存放编译好的 NCNN 库文件。

## 目录结构

编译完成后，此目录应包含：

```
arm64-v8a/
├── include/
│   └── ncnn/
│       ├── allocator.h
│       ├── benchmark.h
│       ├── blob.h
│       ├── command.h
│       ├── cpu.h
│       ├── datareader.h
│       ├── gpu.h
│       ├── layer.h
│       ├── layer_type.h
│       ├── mat.h
│       ├── modelbin.h
│       ├── net.h
│       ├── option.h
│       ├── paramdict.h
│       ├── pipeline.h
│       ├── simpleocv.h
│       └── simpleomp.h
├── lib/
│   └── libncnn.a
└── README.md
```

## 编译方法

### 方法一：使用 WSL/Linux 编译脚本

```bash
# 在 WSL 或 Linux 中运行
cd ncnn_inference
chmod +x build_ncnn_harmonyos.sh
./build_ncnn_harmonyos.sh
```

### 方法二：手动编译

1. 下载 HarmonyOS SDK
2. 下载 NCNN 源码
3. 使用以下命令编译：

```bash
export HM_SDK=/path/to/ohos-sdk/linux

cd ncnn
mkdir build-ohos && cd build-ohos

${HM_SDK}/native/build-tools/cmake/bin/cmake \
    -DOHOS_STL=c++_static \
    -DOHOS_ARCH=arm64-v8a \
    -DOHOS_PLATFORM=OHOS \
    -DCMAKE_TOOLCHAIN_FILE=${HM_SDK}/native/build/cmake/ohos.toolchain.cmake \
    -DNCNN_VULKAN=OFF \
    -DNCNN_SIMPLEOMP=ON \
    ..

make -j$(nproc)
make install
```

4. 将 `install` 目录中的文件复制到此处

## 参考

- [NCNN 官方编译指南](https://github.com/Tencent/ncnn/wiki/how-to-build)
- [HarmonyOS NDK 开发](https://developer.harmonyos.com/cn/docs/documentation/doc-guides/ndk-development-overview-0000001589125742)
