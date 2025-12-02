# -*- coding: utf-8 -*-
"""
HarmonyOS 水稻病害检测 - 云端推理服务
使用 FastAPI + YOLOv8 提供推理接口
"""

from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import List, Optional
from contextlib import asynccontextmanager
import uvicorn
import cv2
import numpy as np
from ultralytics import YOLO
import base64
from io import BytesIO
from PIL import Image
from datetime import datetime
import os
import sys

# 全局变量
model = None

# 类别映射
CLASS_NAMES = {
    0: "叶斑病",           # leaf spot disease
    1: "褐斑病",           # Brownspot
    2: "东格鲁病毒病",     # Tungro
    3: "细菌性枯萎病"      # Bacterial blight
}

# 严重程度评估
def get_severity(box_area, image_area):
    """根据病害占比评估严重程度"""
    ratio = box_area / image_area
    if ratio < 0.05:
        return "轻度"
    elif ratio < 0.15:
        return "中度"
    else:
        return "重度"

class DetectionBox(BaseModel):
    """单个检测框"""
    class_id: int
    class_name: str
    confidence: float
    bbox: List[float]  # [x1, y1, x2, y2]
    area: float
    severity: str

class InferenceResponse(BaseModel):
    """推理响应"""
    success: bool
    detections: List[DetectionBox]
    total_count: int
    image_width: int
    image_height: int
    inference_time_ms: float
    message: str = ""

# 使用 lifespan 事件处理器（新的推荐方式）
@asynccontextmanager
async def lifespan(app: FastAPI):
    """应用生命周期管理"""
    # 启动时执行
    global model
    try:
        # 获取当前脚本所在目录
        current_dir = os.path.dirname(os.path.abspath(__file__))
        print(f"📂 当前脚本目录: {current_dir}")
        print(f"📂 工作目录: {os.getcwd()}")
        
        # 尝试多个可能的模型路径
        possible_paths = [
            # 1. 绝对路径（Docker容器内）
            "/app/model/best.pt",
            # 2. 相对于脚本的上级目录
            os.path.join(current_dir, "..", "model", "best.pt"),
            # 3. 相对于工作目录
            os.path.join(os.getcwd(), "model", "best.pt"),
            # 4. 当前目录的 model 子目录
            os.path.join(current_dir, "model", "best.pt"),
            # 5. 开发环境路径
            r"D:\yoloV8shuidaojiance\runs\detect\rice_optimized\weights\best.pt",
            # 6. 服务器路径
            "/opt/shuidao-app/src/main/resources/model/best.pt"
        ]
        
        # 查找存在的模型文件
        model_path = None
        for path in possible_paths:
            abs_path = os.path.abspath(path)
            if os.path.exists(abs_path):
                model_path = abs_path
                break
        
        if model_path is None:
            print("❌ 未找到模型文件，尝试的路径：")
            for path in possible_paths:
                print(f"   - {os.path.abspath(path)}")
            raise FileNotFoundError("模型文件不存在")
        
        # 加载 YOLOv8 模型
        model = YOLO(model_path)
        print(f"✅ 模型已加载: {model_path}")
        print(f"📋 支持的类别: {CLASS_NAMES}")
    except Exception as e:
        print(f"❌ 模型加载失败: {e}")
        model = None
    
    yield  # 应用运行期间
    
    # 关闭时执行（如果需要清理资源）
    print("📴 推理服务关闭")

# 创建 FastAPI 应用
app = FastAPI(
    title="水稻病害检测推理服务", 
    version="1.0.0",
    lifespan=lifespan
)

# 配置 CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # 生产环境应限制具体域名
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
async def root():
    """健康检查"""
    return {
        "service": "水稻病害检测推理服务",
        "status": "running",
        "model_loaded": model is not None
    }

# 添加请求体模型
class ImageBase64Request(BaseModel):
    imageBase64: str

@app.post("/api/detect", response_model=InferenceResponse)
async def detect_disease(request: ImageBase64Request):
    """
    推理接口 - 接收 base64 编码的图片，返回检测结果
    """
    print("="*60)
    print("📥 收到推理请求！")
    print(f"⏰ 时间: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    
    if model is None:
        print("❌ 错误：模型未加载")
        raise HTTPException(status_code=500, detail="模型未加载")
    
    try:
        import time
        start_time = time.time()
        
        # 从 base64 解码图片
        print(f"📂 接收 base64 图片")
        print(f"📏 base64 长度: {len(request.imageBase64)}")
        print(f"📋 base64 前50字符: {request.imageBase64[:50]}...")
        
        # 解码 base64
        image_bytes = base64.b64decode(request.imageBase64)
        nparr = np.frombuffer(image_bytes, np.uint8)
        image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        if image is None:
            raise HTTPException(status_code=400, detail="无法解码 base64 图片")
        
        height, width = image.shape[:2]
        image_area = width * height
        
        # YOLOv8 推理
        results = model(image, conf=0.25, iou=0.45)
        
        # 解析结果
        detections = []
        for r in results:
            boxes = r.boxes
            for box in boxes:
                # 提取信息
                x1, y1, x2, y2 = box.xyxy[0].tolist()
                conf = float(box.conf[0])
                cls = int(box.cls[0])
                
                # 计算面积
                box_area = (x2 - x1) * (y2 - y1)
                severity = get_severity(box_area, image_area)
                
                detection = DetectionBox(
                    class_id=cls,
                    class_name=CLASS_NAMES.get(cls, f"未知类别{cls}"),
                    confidence=conf,
                    bbox=[float(x1), float(y1), float(x2), float(y2)],
                    area=float(box_area),
                    severity=severity
                )
                detections.append(detection)
        
        inference_time = (time.time() - start_time) * 1000  # 毫秒
        
        response = InferenceResponse(
            success=True,
            detections=detections,
            total_count=len(detections),
            image_width=width,
            image_height=height,
            inference_time_ms=round(inference_time, 2),
            message=f"检测到 {len(detections)} 个病虫害"
        )
        
        return response
        
    except Exception as e:
        print(f"❌ 推理错误: {e}")
        raise HTTPException(status_code=500, detail=f"推理失败: {str(e)}")

if __name__ == "__main__":
    # 设置UTF-8输出编码（避免Windows GBK编码问题）
    if sys.platform == 'win32':
        import io
        sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
        sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8')
    
    print("==========================================")
    print("[YOLOv8] Starting Rice Disease Detection Service")
    print("[INFO] Address: http://0.0.0.0:8888")
    print("[INFO] API Docs: http://localhost:8888/docs")
    print("==========================================")
    print("[NOTE] This service provides inference only")
    print("[NOTE] HarmonyOS app uploads results to Spring Boot")
    print("==========================================")
    
    uvicorn.run(
        app,
        host="0.0.0.0",
        port=8888,
        log_level="info"
    )
