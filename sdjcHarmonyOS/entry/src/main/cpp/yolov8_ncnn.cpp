/**
 * YOLOv8 NCNN 推理引擎实现
 * 
 * 参考:
 * - https://github.com/FeiGeChuanShu/ncnn-android-yolov8
 * - https://github.com/Tencent/ncnn
 */

#include "yolov8_ncnn.h"
#include <algorithm>
#include <cmath>

namespace yolov8 {

// 默认类别名称 (水稻病虫害检测)
const std::vector<std::string> YoloV8Detector::DEFAULT_CLASS_NAMES = {
    "leaf_spot_disease",    // 叶斑病
    "brown_spot",           // 褐斑病
    "Tungro",               // 东格鲁病毒病
    "Bacterial_blight"      // 水稻白枯病
};

YoloV8Detector::YoloV8Detector()
    : initialized_(false)
    , input_size_(640)
    , num_classes_(4)
    , class_names_(DEFAULT_CLASS_NAMES) {
}

YoloV8Detector::~YoloV8Detector() {
    release();
}

bool YoloV8Detector::init(const std::string& param_path,
                          const std::string& bin_path,
                          int num_threads) {
    if (initialized_) {
        release();
    }

    net_.opt.num_threads = num_threads;
    net_.opt.use_vulkan_compute = false;  // HarmonyOS 暂不启用 Vulkan
    net_.opt.use_fp16_packed = true;
    net_.opt.use_fp16_storage = true;
    net_.opt.use_fp16_arithmetic = true;

    int ret = net_.load_param(param_path.c_str());
    if (ret != 0) {
        return false;
    }

    ret = net_.load_model(bin_path.c_str());
    if (ret != 0) {
        return false;
    }

    initialized_ = true;
    return true;
}

bool YoloV8Detector::initFromMemory(const unsigned char* param_buffer, int param_size,
                                    const unsigned char* bin_buffer, int bin_size,
                                    int num_threads) {
    if (initialized_) {
        release();
    }

    net_.opt.num_threads = num_threads;
    net_.opt.use_vulkan_compute = false;
    net_.opt.use_fp16_packed = true;
    net_.opt.use_fp16_storage = true;
    net_.opt.use_fp16_arithmetic = true;

    int ret = net_.load_param_mem(reinterpret_cast<const char*>(param_buffer));
    if (ret != 0) {
        return false;
    }

    ret = net_.load_model(bin_buffer);
    if (ret != 0) {
        return false;
    }

    initialized_ = true;
    return true;
}

void YoloV8Detector::setClassNames(const std::vector<std::string>& names) {
    class_names_ = names;
    num_classes_ = static_cast<int>(names.size());
}

void YoloV8Detector::release() {
    if (initialized_) {
        net_.clear();
        initialized_ = false;
    }
}

void YoloV8Detector::preprocess(const unsigned char* rgb_data, int width, int height,
                                ncnn::Mat& input) {
    // 创建 NCNN Mat 从 RGB 数据
    ncnn::Mat in = ncnn::Mat::from_pixels(rgb_data, ncnn::Mat::PIXEL_RGB, width, height);

    // 计算缩放比例 (letterbox)
    float scale = std::min(static_cast<float>(input_size_) / width,
                           static_cast<float>(input_size_) / height);
    int new_width = static_cast<int>(width * scale);
    int new_height = static_cast<int>(height * scale);

    // 缩放
    ncnn::Mat resized;
    ncnn::resize_bilinear(in, resized, new_width, new_height);

    // Letterbox padding
    int pad_w = (input_size_ - new_width) / 2;
    int pad_h = (input_size_ - new_height) / 2;

    ncnn::copy_make_border(resized, input,
                           pad_h, input_size_ - new_height - pad_h,
                           pad_w, input_size_ - new_width - pad_w,
                           ncnn::BORDER_CONSTANT, 114.0f);

    // 归一化: /255.0
    const float norm_vals[3] = {1.0f / 255.0f, 1.0f / 255.0f, 1.0f / 255.0f};
    input.substract_mean_normalize(nullptr, norm_vals);
}

void YoloV8Detector::postprocess(const ncnn::Mat& output,
                                 int orig_width, int orig_height,
                                 float conf_threshold, float nms_threshold,
                                 std::vector<DetectionResult>& results) {
    results.clear();

    // YOLOv8 输出格式: [num_classes + 4, num_boxes]
    // 4 个边界框参数 (cx, cy, w, h) + num_classes 个类别概率
    int num_boxes = output.w;
    int num_features = output.h;  // 4 + num_classes

    // 计算缩放和偏移
    float scale = std::min(static_cast<float>(input_size_) / orig_width,
                           static_cast<float>(input_size_) / orig_height);
    int pad_w = (input_size_ - static_cast<int>(orig_width * scale)) / 2;
    int pad_h = (input_size_ - static_cast<int>(orig_height * scale)) / 2;

    for (int i = 0; i < num_boxes; i++) {
        // 获取边界框参数
        float cx = output.row(0)[i];
        float cy = output.row(1)[i];
        float w = output.row(2)[i];
        float h = output.row(3)[i];

        // 获取最大类别概率
        int class_id = 0;
        float max_conf = 0.0f;
        for (int c = 0; c < num_classes_; c++) {
            float conf = output.row(4 + c)[i];
            if (conf > max_conf) {
                max_conf = conf;
                class_id = c;
            }
        }

        if (max_conf < conf_threshold) {
            continue;
        }

        // 转换到原始图像坐标
        float x1 = (cx - w / 2.0f - pad_w) / scale;
        float y1 = (cy - h / 2.0f - pad_h) / scale;
        float x2 = (cx + w / 2.0f - pad_w) / scale;
        float y2 = (cy + h / 2.0f - pad_h) / scale;

        // 裁剪到图像边界
        x1 = std::max(0.0f, std::min(x1, static_cast<float>(orig_width)));
        y1 = std::max(0.0f, std::min(y1, static_cast<float>(orig_height)));
        x2 = std::max(0.0f, std::min(x2, static_cast<float>(orig_width)));
        y2 = std::max(0.0f, std::min(y2, static_cast<float>(orig_height)));

        DetectionResult result;
        result.class_id = class_id;
        result.confidence = max_conf;
        result.x = x1 / orig_width;
        result.y = y1 / orig_height;
        result.width = (x2 - x1) / orig_width;
        result.height = (y2 - y1) / orig_height;

        if (class_id < static_cast<int>(class_names_.size())) {
            result.class_name = class_names_[class_id];
        } else {
            result.class_name = "class_" + std::to_string(class_id);
        }

        results.push_back(result);
    }

    // NMS
    nms(results, nms_threshold);
}

float YoloV8Detector::iou(const DetectionResult& a, const DetectionResult& b) {
    float ax1 = a.x, ay1 = a.y;
    float ax2 = a.x + a.width, ay2 = a.y + a.height;
    float bx1 = b.x, by1 = b.y;
    float bx2 = b.x + b.width, by2 = b.y + b.height;

    float inter_x1 = std::max(ax1, bx1);
    float inter_y1 = std::max(ay1, by1);
    float inter_x2 = std::min(ax2, bx2);
    float inter_y2 = std::min(ay2, by2);

    float inter_w = std::max(0.0f, inter_x2 - inter_x1);
    float inter_h = std::max(0.0f, inter_y2 - inter_y1);
    float inter_area = inter_w * inter_h;

    float area_a = a.width * a.height;
    float area_b = b.width * b.height;
    float union_area = area_a + area_b - inter_area;

    return union_area > 0 ? inter_area / union_area : 0.0f;
}

void YoloV8Detector::nms(std::vector<DetectionResult>& results, float nms_threshold) {
    // 按置信度排序
    std::sort(results.begin(), results.end(),
              [](const DetectionResult& a, const DetectionResult& b) {
                  return a.confidence > b.confidence;
              });

    std::vector<bool> suppressed(results.size(), false);
    std::vector<DetectionResult> filtered;

    for (size_t i = 0; i < results.size(); i++) {
        if (suppressed[i]) continue;

        filtered.push_back(results[i]);

        for (size_t j = i + 1; j < results.size(); j++) {
            if (suppressed[j]) continue;
            if (results[i].class_id != results[j].class_id) continue;

            if (iou(results[i], results[j]) > nms_threshold) {
                suppressed[j] = true;
            }
        }
    }

    results = std::move(filtered);
}

std::vector<DetectionResult> YoloV8Detector::detect(const unsigned char* rgb_data,
                                                    int width, int height,
                                                    float conf_threshold,
                                                    float nms_threshold) {
    std::vector<DetectionResult> results;

    if (!initialized_) {
        return results;
    }

    // 预处理
    ncnn::Mat input;
    preprocess(rgb_data, width, height, input);

    // 推理
    ncnn::Extractor ex = net_.create_extractor();
    ex.set_light_mode(true);
    ex.input("images", input);  // YOLOv8 默认输入名称

    ncnn::Mat output;
    ex.extract("output0", output);  // YOLOv8 默认输出名称

    // 后处理
    postprocess(output, width, height, conf_threshold, nms_threshold, results);

    return results;
}

} // namespace yolov8
