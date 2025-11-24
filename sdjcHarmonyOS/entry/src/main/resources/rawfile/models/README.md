# 模型文件说明

## 目录结构
```
models/
├── model_info.json                 # 模型配置信息
├── rice_detection_model.onnx       # YOLOv8模型文件 (需要复制)
├── rice_detection_model.om         # CANNKit转换后的模型 (可选)
└── README.md                       # 说明文档
```

## 模型文件获取

### 1. ONNX模型文件
将转换后的 `rice_detection_model.onnx` 文件复制到此目录：

```bash
# 从转换目录复制
cp model_conversion/converted_models/rice_detection_model.onnx sdjcHarmonyOS/entry/src/main/resources/rawfile/models/
```

### 2. CANNKit .om文件 (推荐)
如果成功转换为 .om 格式，复制到此目录：

```bash
# 从转换目录复制
cp model_conversion/converted_models/rice_detection_model.om sdjcHarmonyOS/entry/src/main/resources/rawfile/models/
```

## 模型使用

本地推理服务会自动加载此目录下的模型文件：
1. 优先使用 .om 格式 (CANNKit优化)
2. 备选使用 .onnx 格式 (通用格式)

## 注意事项

- 模型文件较大(约6MB)，确保有足够存储空间
- rawfile目录的文件会打包到应用中
- 建议在发布前进行充分测试
- 模型文件权限需要在module.json5中声明








































