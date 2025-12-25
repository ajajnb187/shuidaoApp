/**
 * NAPI 封装层 - YOLOv8 NCNN 推理
 * 
 * 用于 HarmonyOS ArkTS 调用 C++ NCNN 推理
 * 
 * 参考:
 * - https://developer.harmonyos.com/cn/docs/documentation/doc-guides/napi-guidelines-0000001493903956
 * - https://gitee.com/openharmony/docs/blob/master/zh-cn/application-dev/napi/napi-guidelines.md
 */

#include <napi/native_api.h>
#include <hilog/log.h>
#include <rawfile/raw_file_manager.h>
#include <cstring>
#include "yolov8_ncnn.h"

#define LOG_TAG "YoloV8NCNN"
#define LOGI(...) OH_LOG_INFO(LOG_APP, __VA_ARGS__)
#define LOGE(...) OH_LOG_ERROR(LOG_APP, __VA_ARGS__)

// 全局检测器实例
static yolov8::YoloV8Detector* g_detector = nullptr;

/**
 * 初始化模型
 * napi_value init(resourceManager: ResourceManager, paramFile: string, binFile: string): boolean
 */
static napi_value Init(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value args[3];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    if (argc < 3) {
        LOGE("Init requires 3 arguments: resourceManager, paramFile, binFile");
        napi_value result;
        napi_get_boolean(env, false, &result);
        return result;
    }

    // 获取 ResourceManager
    NativeResourceManager* resMgr = OH_ResourceManager_InitNativeResourceManager(env, args[0]);
    if (!resMgr) {
        LOGE("Failed to get ResourceManager");
        napi_value result;
        napi_get_boolean(env, false, &result);
        return result;
    }

    // 获取文件名
    char paramFile[256] = {0};
    char binFile[256] = {0};
    size_t len;
    napi_get_value_string_utf8(env, args[1], paramFile, sizeof(paramFile), &len);
    napi_get_value_string_utf8(env, args[2], binFile, sizeof(binFile), &len);

    LOGI("Loading model: %s, %s", paramFile, binFile);

    // 读取 param 文件
    RawFile* paramRawFile = OH_ResourceManager_OpenRawFile(resMgr, paramFile);
    if (!paramRawFile) {
        LOGE("Failed to open param file: %s", paramFile);
        OH_ResourceManager_ReleaseNativeResourceManager(resMgr);
        napi_value result;
        napi_get_boolean(env, false, &result);
        return result;
    }

    long paramSize = OH_ResourceManager_GetRawFileSize(paramRawFile);
    unsigned char* paramBuffer = new unsigned char[paramSize + 1];
    OH_ResourceManager_ReadRawFile(paramRawFile, paramBuffer, paramSize);
    paramBuffer[paramSize] = '\0';
    OH_ResourceManager_CloseRawFile(paramRawFile);

    // 读取 bin 文件
    RawFile* binRawFile = OH_ResourceManager_OpenRawFile(resMgr, binFile);
    if (!binRawFile) {
        LOGE("Failed to open bin file: %s", binFile);
        delete[] paramBuffer;
        OH_ResourceManager_ReleaseNativeResourceManager(resMgr);
        napi_value result;
        napi_get_boolean(env, false, &result);
        return result;
    }

    long binSize = OH_ResourceManager_GetRawFileSize(binRawFile);
    unsigned char* binBuffer = new unsigned char[binSize];
    OH_ResourceManager_ReadRawFile(binRawFile, binBuffer, binSize);
    OH_ResourceManager_CloseRawFile(binRawFile);

    OH_ResourceManager_ReleaseNativeResourceManager(resMgr);

    // 初始化检测器
    if (g_detector) {
        delete g_detector;
    }
    g_detector = new yolov8::YoloV8Detector();

    bool success = g_detector->initFromMemory(paramBuffer, paramSize, binBuffer, binSize, 4);

    delete[] paramBuffer;
    delete[] binBuffer;

    if (success) {
        LOGI("Model initialized successfully");
    } else {
        LOGE("Failed to initialize model");
    }

    napi_value result;
    napi_get_boolean(env, success, &result);
    return result;
}

/**
 * 设置类别名称
 * napi_value setClassNames(names: string[]): void
 */
static napi_value SetClassNames(napi_env env, napi_callback_info info) {
    if (!g_detector) {
        return nullptr;
    }

    size_t argc = 1;
    napi_value args[1];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    if (argc < 1) {
        return nullptr;
    }

    uint32_t length;
    napi_get_array_length(env, args[0], &length);

    std::vector<std::string> names;
    for (uint32_t i = 0; i < length; i++) {
        napi_value item;
        napi_get_element(env, args[0], i, &item);
        
        char buffer[128];
        size_t len;
        napi_get_value_string_utf8(env, item, buffer, sizeof(buffer), &len);
        names.push_back(std::string(buffer));
    }

    g_detector->setClassNames(names);
    return nullptr;
}

/**
 * 执行检测
 * napi_value detect(imageData: ArrayBuffer, width: number, height: number, 
 *                   confThreshold: number, nmsThreshold: number): DetectionResult[]
 */
static napi_value Detect(napi_env env, napi_callback_info info) {
    napi_value emptyArray;
    napi_create_array(env, &emptyArray);

    if (!g_detector || !g_detector->isInitialized()) {
        LOGE("Detector not initialized");
        return emptyArray;
    }

    size_t argc = 5;
    napi_value args[5];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    if (argc < 5) {
        LOGE("Detect requires 5 arguments");
        return emptyArray;
    }

    // 获取图像数据
    void* imageData;
    size_t dataLength;
    napi_get_arraybuffer_info(env, args[0], &imageData, &dataLength);

    // 获取参数
    int32_t width, height;
    double confThreshold, nmsThreshold;
    napi_get_value_int32(env, args[1], &width);
    napi_get_value_int32(env, args[2], &height);
    napi_get_value_double(env, args[3], &confThreshold);
    napi_get_value_double(env, args[4], &nmsThreshold);

    LOGI("Detecting: %dx%d, conf=%.2f, nms=%.2f", width, height, confThreshold, nmsThreshold);

    // 执行检测
    std::vector<yolov8::DetectionResult> results = g_detector->detect(
        static_cast<unsigned char*>(imageData),
        width, height,
        static_cast<float>(confThreshold),
        static_cast<float>(nmsThreshold)
    );

    LOGI("Detected %zu objects", results.size());

    // 创建结果数组
    napi_value resultArray;
    napi_create_array_with_length(env, results.size(), &resultArray);

    for (size_t i = 0; i < results.size(); i++) {
        const auto& det = results[i];

        napi_value obj;
        napi_create_object(env, &obj);

        napi_value classId, confidence, x, y, w, h, className;
        napi_create_int32(env, det.class_id, &classId);
        napi_create_double(env, det.confidence, &confidence);
        napi_create_double(env, det.x, &x);
        napi_create_double(env, det.y, &y);
        napi_create_double(env, det.width, &w);
        napi_create_double(env, det.height, &h);
        napi_create_string_utf8(env, det.class_name.c_str(), det.class_name.length(), &className);

        napi_set_named_property(env, obj, "classId", classId);
        napi_set_named_property(env, obj, "confidence", confidence);
        napi_set_named_property(env, obj, "x", x);
        napi_set_named_property(env, obj, "y", y);
        napi_set_named_property(env, obj, "width", w);
        napi_set_named_property(env, obj, "height", h);
        napi_set_named_property(env, obj, "className", className);

        napi_set_element(env, resultArray, i, obj);
    }

    return resultArray;
}

/**
 * 释放资源
 * napi_value release(): void
 */
static napi_value Release(napi_env env, napi_callback_info info) {
    if (g_detector) {
        g_detector->release();
        delete g_detector;
        g_detector = nullptr;
        LOGI("Detector released");
    }
    return nullptr;
}

/**
 * 检查是否已初始化
 * napi_value isInitialized(): boolean
 */
static napi_value IsInitialized(napi_env env, napi_callback_info info) {
    napi_value result;
    bool initialized = g_detector && g_detector->isInitialized();
    napi_get_boolean(env, initialized, &result);
    return result;
}

/**
 * 模块初始化
 */
EXTERN_C_START
static napi_value ModuleInit(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"init", nullptr, Init, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"setClassNames", nullptr, SetClassNames, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"detect", nullptr, Detect, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"release", nullptr, Release, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"isInitialized", nullptr, IsInitialized, nullptr, nullptr, nullptr, napi_default, nullptr},
    };

    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

/**
 * 模块注册
 */
static napi_module yolov8Module = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = ModuleInit,
    .nm_modname = "yolov8_ncnn",
    .nm_priv = nullptr,
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterYoloV8Module(void) {
    napi_module_register(&yolov8Module);
}
