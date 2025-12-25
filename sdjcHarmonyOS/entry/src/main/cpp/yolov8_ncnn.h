/**
 * YOLOv8 NCNN 推理引擎
 * 
 * 基于 NCNN 框架实现 YOLOv8 目标检测推理
 * 适用于 HarmonyOS 端侧 AI 推理
 * 
 * 参考:
 * - https://github.com/FeiGeChuanShu/ncnn-android-yolov8
 * - https://github.com/Tencent/ncnn
 */

#ifndef YOLOV8_NCNN_H
#define YOLOV8_NCNN_H

#include <vector>
#include <string>
#include "ncnn/net.h"

namespace yolov8 {

/**
 * 检测结果结构
 */
struct DetectionResult {
    int class_id;           // 类别 ID
    float confidence;       // 置信度
    float x;                // 边界框 x (归一化 0-1)
    float y;                // 边界框 y (归一化 0-1)
    float width;            // 边界框宽度 (归一化 0-1)
    float height;           // 边界框高度 (归一化 0-1)
    std::string class_name; // 类别名称
};

/**
 * YOLOv8 NCNN 推理类
 */
class YoloV8Detector {
public:
    YoloV8Detector();
    ~YoloV8Detector();

    /**
     * 初始化模型
     * @param param_path NCNN param 文件路径
     * @param bin_path NCNN bin 文件路径
     * @param num_threads 推理线程数
     * @return 是否成功
     */
    bool init(const std::string& param_path, 
              const std::string& bin_path,
              int num_threads = 4);

    /**
     * 从内存初始化模型
     * @param param_buffer param 文件内容
     * @param bin_buffer bin 文件内容
     * @param num_threads 推理线程数
     * @return 是否成功
     */
    bool initFromMemory(const unsigned char* param_buffer, int param_size,
                        const unsigned char* bin_buffer, int bin_size,
                        int num_threads = 4);

    /**
     * 设置类别名称
     * @param names 类别名称列表
     */
    void setClassNames(const std::vector<std::string>& names);

    /**
     * 执行检测
     * @param rgb_data RGB 图像数据 (HWC 格式)
     * @param width 图像宽度
     * @param height 图像高度
     * @param conf_threshold 置信度阈值
     * @param nms_threshold NMS 阈值
     * @return 检测结果列表
     */
    std::vector<DetectionResult> detect(const unsigned char* rgb_data,
                                        int width, int height,
                                        float conf_threshold = 0.25f,
                                        float nms_threshold = 0.45f);

    /**
     * 释放资源
     */
    void release();

    /**
     * 是否已初始化
     */
    bool isInitialized() const { return initialized_; }

    /**
     * 获取输入尺寸
     */
    int getInputSize() const { return input_size_; }

private:
    // 预处理
    void preprocess(const unsigned char* rgb_data, int width, int height,
                    ncnn::Mat& input);

    // 后处理
    void postprocess(const ncnn::Mat& output,
                     int orig_width, int orig_height,
                     float conf_threshold, float nms_threshold,
                     std::vector<DetectionResult>& results);

    // NMS
    void nms(std::vector<DetectionResult>& results, float nms_threshold);

    // 计算 IoU
    float iou(const DetectionResult& a, const DetectionResult& b);

private:
    ncnn::Net net_;
    bool initialized_;
    int input_size_;
    int num_classes_;
    std::vector<std::string> class_names_;
    
    // 默认类别名称 (水稻病虫害)
    static const std::vector<std::string> DEFAULT_CLASS_NAMES;
};

} // namespace yolov8

#endif // YOLOV8_NCNN_H
