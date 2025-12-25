# 边缘计算推理指南

## 概述

本项目实现了**边缘计算优先、云端备选**的智能病虫害检测策略：
- **优先**：使用设备端 MindSpore Lite 进行本地推理（边缘计算）
- **备选**：当本地推理不可用时，自动降级到云端 Python 推理服务

## ⚠️ 重要：设备兼容性说明

### 模拟器 vs 真机

| 环境 | 边缘计算支持 | 云端推理 | 说明 |
|------|-------------|----------|------|
| **模拟器** | ❌ 不推荐 | ✅ 正常 | MindSpore Lite Kit 在模拟器上支持有限，可能不响应 |
| **真机** | ✅ 完全支持 | ✅ 正常 | 建议使用真机进行边缘计算测试 |

### 模拟器限制

根据华为官方文档和开发者社区反馈：
1. **HarmonyOS NEXT 模拟器只支持部分 Kit**
2. **MindSpore Lite 在模拟器上可能无响应**（多位开发者报告此问题）
3. 模拟器无法模拟真实的 NPU/GPU 硬件加速

### 自动处理策略

本项目已实现智能设备检测：
- **模拟器**：自动跳过本地推理初始化，直接使用云端推理
- **真机**：正常加载本地模型，优先使用边缘计算

```typescript
// 初始化时会自动检测设备类型
await apiService.initializeLocalInference(context);
// 模拟器：跳过本地推理，使用云端
// 真机：加载模型，启用边缘计算
```

### 强制模式（仅供调试）

如需在模拟器上测试边缘计算（可能不稳定）：

```typescript
// 强制初始化（忽略模拟器检测）
await apiService.initializeLocalInference(context, true);
```

## 架构图

```
┌─────────────────────────────────────────────────────────────┐
│                    HarmonyOS 应用                            │
├─────────────────────────────────────────────────────────────┤
│  ApiService.detectDiseaseWithFallback()                     │
│       │                                                      │
│       ├──────► 本地推理（边缘计算）                          │
│       │        LocalInferenceService                        │
│       │        ├── MindSpore Lite                           │
│       │        └── rice_detection_model.ms                  │
│       │                                                      │
│       └──────► 云端推理（备选）                              │
│                detectDiseaseWithPython()                     │
│                └── Python FastAPI + YOLOv8                  │
└─────────────────────────────────────────────────────────────┘
```

## 模型文件

### 位置
```
sdjcHarmonyOS/entry/src/main/resources/rawfile/models/
├── rice_detection_model.ms      # MindSpore Lite 模型（边缘计算）
├── rice_detection_model.onnx    # ONNX 模型（备份）
├── model_info.json              # 模型配置信息
└── EDGE_COMPUTING_GUIDE.md      # 本指南
```

### 模型规格
- **输入形状**: [1, 3, 640, 640] (NCHW格式)
- **输入格式**: RGB 图像
- **输出**: YOLOv8 检测结果
- **类别数**: 4

### 支持的病虫害类别
| ID | 英文名 | 中文名 |
|----|--------|--------|
| 0 | leaf_spot_disease | 叶斑病 |
| 1 | brown_spot | 褐斑病 |
| 2 | tungro | 东格鲁病毒病 |
| 3 | bacterial_blight | 水稻白枯病 |

## 使用方法

### 1. 初始化本地推理服务

在应用启动时（如 EntryAbility 的 onCreate 中）调用：

```typescript
import { ApiService } from '../services/ApiService';
import { common } from '@kit.AbilityKit';

export default class EntryAbility extends UIAbility {
  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    // 获取应用上下文
    const context = this.context as common.UIAbilityContext;
    
    // 初始化本地推理服务（边缘计算）
    const apiService = ApiService.getInstance();
    const success = await apiService.initializeLocalInference(context);
    
    if (success) {
      console.info('✅ 边缘计算已启用');
    } else {
      console.info('⚠️ 边缘计算不可用，将使用云端推理');
    }
  }
}
```

### 2. 执行病虫害检测

使用 `detectDiseaseWithFallback` 方法，它会自动选择最优推理方式：

```typescript
import { ApiService } from '../services/ApiService';

// 执行智能推理
const apiService = ApiService.getInstance();
const result = await apiService.detectDiseaseWithFallback(imageUri);

if (result) {
  console.info('检测到病虫害:', result.detectedDiseases);
} else {
  console.info('未检测到病虫害');
}
```

### 3. 检查本地推理状态

```typescript
const apiService = ApiService.getInstance();

// 检查本地推理是否可用
if (apiService.isLocalInferenceAvailable()) {
  console.info('📱 本地推理可用');
} else {
  console.info('🌐 使用云端推理');
}
```

## 技术实现

### LocalInferenceService.ets

核心功能：
- **模型加载**：从 rawfile 读取 .ms 模型文件
- **图像预处理**：调整尺寸、格式转换
- **模型推理**：使用 MindSpore Lite API 执行推理
- **后处理**：解析 YOLOv8 输出、NMS 过滤、严重程度评估

关键方法：
- `setContext(ctx)`: 设置应用上下文
- `initializeModel()`: 加载模型
- `predict(pixelMap)`: 执行推理
- `isAvailable()`: 检查服务状态

### ApiService.ets

新增方法：
- `initializeLocalInference(context)`: 初始化边缘计算
- `isLocalInferenceAvailable()`: 检查本地推理状态
- `detectDiseaseLocally(imageUri)`: 执行本地推理
- `detectDiseaseWithFallback(imageUri)`: 智能推理（已修改）

保留方法（云端推理）：
- `detectDiseaseWithPython(imageUri)`: 云端 Python 推理

## 降级策略

```
detectDiseaseWithFallback()
    │
    ├── 尝试本地推理
    │   ├── 成功 ──► 返回结果
    │   └── 失败 ──┐
    │              │
    └──────────────┴── 降级到云端推理
                       └── 返回结果
```

### 降级触发条件
1. 模型文件不存在
2. 模型加载失败
3. 本地推理执行失败
4. 未调用 `initializeLocalInference()`

## 性能对比

| 指标 | 边缘计算（本地） | 云端推理 |
|------|------------------|----------|
| 延迟 | 100-500ms | 500-2000ms |
| 网络依赖 | 无 | 需要网络 |
| 隐私性 | 数据本地处理 | 数据上传云端 |
| 功耗 | 较高（CPU/NPU） | 较低 |
| 模型更新 | 需要更新APP | 服务端更新 |

## 模型转换（开发者参考）

如需重新转换模型，请按以下步骤：

### 1. PyTorch → ONNX
```python
from ultralytics import YOLO

model = YOLO("best.pt")
model.export(format="onnx", imgsz=640)
```

### 2. ONNX → MindSpore Lite (.ms)
```bash
# 下载 MindSpore Lite 转换工具
# https://www.mindspore.cn/lite/docs/zh-CN/master/use/converter_tool.html

converter_lite \
  --fmk=ONNX \
  --modelFile=best.onnx \
  --outputFile=rice_detection_model \
  --inputShape="images:[1,3,640,640]"
```

## 常见问题

### Q: 模型加载失败
A: 检查以下几点：
1. 模型文件是否在 `rawfile/models/` 目录
2. 文件名是否为 `rice_detection_model.ms`
3. 是否在初始化前调用了 `setContext()`

### Q: 本地推理结果与云端不一致
A: 可能原因：
1. 模型版本不同
2. 预处理/后处理参数差异
3. 量化导致的精度损失

### Q: 如何强制使用云端推理？
A: 直接调用 `detectDiseaseWithPython(imageUri)`，跳过本地推理。

### Q: 模拟器上边缘计算不工作
A: **这是预期行为**。根据华为官方文档，HarmonyOS NEXT 模拟器只支持部分 Kit，MindSpore Lite Kit 在模拟器上支持有限。

解决方案：
1. **推荐**：使用真机进行边缘计算测试
2. **临时**：模拟器会自动使用云端推理，功能正常
3. **调试**：可使用 `initializeLocalInference(context, true)` 强制尝试（可能不稳定）

### Q: 如何检查当前运行环境？
A: 
```typescript
const apiService = ApiService.getInstance();
if (apiService.isRunningOnEmulator()) {
  console.info('当前在模拟器上运行');
} else {
  console.info('当前在真机上运行');
}
```

### Q: 真机上边缘计算失败
A: 检查以下几点：
1. 设备是否支持 MindSpore Lite（需要华为设备）
2. 模型文件是否正确放入 rawfile/models/ 目录
3. 查看日志获取详细错误信息
4. 确保在 `initializeLocalInference()` 之后调用检测方法

## 调试建议

### 模拟器调试
```
推理策略：云端推理
优点：稳定可靠
缺点：需要网络连接
```

### 真机调试
```
推理策略：边缘计算优先，云端备选
优点：低延迟、离线可用
注意：确保模型文件正确部署
```

### 日志关键字
- `📱 设备信息检测` - 设备类型检测结果
- `⚠️ 检测到模拟器环境` - 在模拟器上运行
- `✅ 检测到真机环境` - 在真机上运行
- `🔧 初始化本地推理模型` - 开始加载模型
- `✅ 本地模型加载成功` - 模型加载成功
- `🌐 调用 Python 推理服务` - 使用云端推理

## 相关文件

- `LocalInferenceService.ets` - 本地推理服务实现
- `ApiService.ets` - API服务（含智能推理逻辑）
- `model_info.json` - 模型配置信息
- `yolov8_inference_service.py` - 云端推理服务
