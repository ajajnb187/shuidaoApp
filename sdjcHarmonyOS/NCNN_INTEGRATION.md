# NCNN YOLOv8 边缘计算集成指南

## 🎯 概述

本项目已完成 YOLOv8 模型到 NCNN 格式的转换，用于 HarmonyOS 边缘计算推理。

## ✅ 已完成工作

### 1. 模型转换
- ✅ YOLOv8 -> ONNX 导出
- ✅ ONNX -> NCNN 格式转换（使用 Ultralytics 内置 PNNX 工具）
- ✅ 模型文件已部署到 HarmonyOS 项目

### 2. 模型文件位置
```
sdjcHarmonyOS/entry/src/main/resources/rawfile/models/
├── yolov8.param          # NCNN 模型参数 (16.6 KB)
├── yolov8.bin            # NCNN 模型权重 (11.6 MB)
├── class_names.txt       # 类别名称
└── model_info.json       # 模型配置信息
```

### 3. 类别信息
| ID | 英文名 | 中文名 |
|----|--------|--------|
| 0 | leaf spot disease | 叶斑病 |
| 1 | Brownspot | 褐斑病 |
| 2 | Tungro | 东格鲁病毒病 |
| 3 | Bacterial blight | 水稻白枯病 |

## 🔧 下一步：Native C++ 集成

NCNN 推理需要 Native C++ 代码。已准备好以下文件：

### C++ 源码位置
```
ncnn_inference/cpp/
├── yolov8_ncnn.h         # 推理引擎头文件
├── yolov8_ncnn.cpp       # 推理引擎实现
├── napi_yolov8.cpp       # NAPI 封装层
└── CMakeLists.txt        # 编译配置
```

### ArkTS 封装
```
ncnn_inference/ets/
└── YoloV8Ncnn.ets        # TypeScript 封装
```

## 📦 集成步骤

### 步骤 1：编译 NCNN for HarmonyOS

需要使用 HarmonyOS SDK 交叉编译 NCNN 库：

```bash
# 设置 SDK 路径
export HM_SDK=/path/to/ohos-sdk/linux

# 编译 NCNN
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
```

### 步骤 2：配置 HarmonyOS 项目

1. 将编译好的 `libncnn.so` 复制到：
```
sdjcHarmonyOS/entry/libs/arm64-v8a/libncnn.so
```

2. 将 C++ 源码复制到项目：
```
sdjcHarmonyOS/entry/src/main/cpp/
├── yolov8_ncnn.h
├── yolov8_ncnn.cpp
├── napi_yolov8.cpp
└── CMakeLists.txt
```

3. 修改 `build-profile.json5`：
```json5
{
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "abiFilters": ["arm64-v8a"]
    }
  }
}
```

### 步骤 3：使用 NCNN 推理

```typescript
import { YoloV8NcnnService } from '../services/YoloV8Ncnn';

// 初始化
const ncnn = YoloV8NcnnService.getInstance();
await ncnn.init(context, 'models/yolov8.param', 'models/yolov8.bin');

// 推理
const results = ncnn.detect(imageData, width, height, 0.25, 0.45);

// 处理结果
for (const det of results) {
  console.log(`${det.className}: ${det.confidence}`);
}
```

## 🌐 当前可用方案：云端推理

在完成 Native 集成之前，可继续使用现有的**云端推理方案**：

```typescript
// ApiService.ets 中已实现
const result = await apiService.detectDiseaseWithPython(imageUri);
```

云端推理流程：
1. 图片上传到 Spring Boot 后端
2. 后端调用 Python YOLOv8 服务
3. 返回检测结果

## 📊 方案对比

| 特性 | NCNN 边缘计算 | 云端推理 |
|------|--------------|----------|
| 延迟 | 低（~100ms） | 高（1-2s） |
| 离线支持 | ✅ 支持 | ❌ 需要网络 |
| 电量消耗 | 较高 | 较低 |
| 实现复杂度 | 高（需要 Native 开发） | 低（已实现） |
| 当前状态 | 模型已准备，待集成 | ✅ 已可用 |

## 🔗 参考资料

- [NCNN 官方文档](https://github.com/Tencent/ncnn/wiki)
- [NCNN HarmonyOS 编译](https://github.com/Tencent/ncnn/wiki/how-to-build#build-for-harmonyos-with-cross-compiling)
- [Ultralytics NCNN 导出](https://docs.ultralytics.com/integrations/ncnn/)
- [HarmonyOS NAPI 开发](https://developer.harmonyos.com/cn/docs/documentation/doc-guides/napi-guidelines-0000001493903956)

## 📁 相关文件

- 模型转换脚本: `ncnn_inference/scripts/export_ncnn_direct.py`
- C++ 推理代码: `ncnn_inference/cpp/`
- 集成指南: `ncnn_inference/INTEGRATION_GUIDE.md`
