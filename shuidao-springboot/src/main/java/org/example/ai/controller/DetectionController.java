package org.example.ai.controller;

import java.io.InputStream;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.DetectionRecordDTO;
import org.example.ai.dto.DetectionStatsDTO;
import org.example.ai.service.DetectionService;
import org.example.ai.service.MinioService;
import org.springframework.core.io.InputStreamResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 检测记录控制器
 */
@Tag(name = "检测记录", description = "用户病虫害检测历史记录管理")
@Slf4j
@RestController
@RequestMapping("/api/detection")
@RequiredArgsConstructor
public class DetectionController {

    private final DetectionService detectionService;
    private final MinioService minioService;

    /**
     * 获取用户检测历史列表
     */
    @Operation(summary = "获取检测历史", description = "分页获取当前用户的病虫害检测历史记录")
    @GetMapping("/history")
    public ApiResponse<Map<String, Object>> getDetectionHistory(
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "每页数量", example = "20") @RequestParam(defaultValue = "20") int size) {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 获取检测历史 - 用户ID: {}, 页码: {}, 每页: {}", userId, page, size);

            List<DetectionRecordDTO> records = detectionService.getUserDetectionHistory(userId, page, size);
            long total = detectionService.getUserDetectionCount(userId);

            Map<String, Object> result = new HashMap<>();
            result.put("records", records);
            result.put("total", total);
            result.put("page", page);
            result.put("size", size);

            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("获取检测历史失败", e);
            return ApiResponse.error("获取检测历史失败: " + e.getMessage());
        }
    }

    /**
     * 获取用户检测统计信息
     */
    @Operation(summary = "获取检测统计", 
               description = "获取当前用户的病虫害检测统计信息，包括总检测次数、各类型病虫害数量等，需要认证")
    @GetMapping("/stats")
    public ApiResponse<DetectionStatsDTO> getDetectionStats() {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 获取检测统计 - 用户ID: {}", userId);

            DetectionStatsDTO stats = detectionService.getUserDetectionStats(userId);
            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("获取检测统计失败", e);
            return ApiResponse.error("获取检测统计失败: " + e.getMessage());
        }
    }

    /**
     * 获取检测记录详情
     */
    @Operation(summary = "获取检测记录详情", 
               description = "根据记录ID获取病虫害检测的详细信息，需要认证")
    @GetMapping("/{recordId}")
    public ApiResponse<DetectionRecordDTO> getDetectionRecord(
            @Parameter(description = "检测记录ID", example = "1") @PathVariable Long recordId) {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 获取检测记录详情 - 用户ID: {}, 记录ID: {}", userId, recordId);

            DetectionRecordDTO record = detectionService.getDetectionRecordById(userId, recordId);
            return ApiResponse.success(record);
        } catch (Exception e) {
            log.error("获取检测记录详情失败", e);
            return ApiResponse.error("获取检测记录详情失败: " + e.getMessage());
        }
    }

    /**
     * 创建检测记录
     */
    @Operation(summary = "创建检测记录", 
               description = "手动创建一条病虫害检测记录，需要认证")
    @PostMapping
    public ApiResponse<DetectionRecordDTO> createDetectionRecord(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(
                description = "检测记录数据，包含病虫害类型、严重程度等信息",
                required = true
            )
            @RequestBody DetectionRecordDTO recordDTO) {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 创建检测记录 - 用户ID: {}", userId);

            DetectionRecordDTO record = detectionService.createDetectionRecord(userId, recordDTO);
            return ApiResponse.success(record);
        } catch (Exception e) {
            log.error("创建检测记录失败", e);
            return ApiResponse.error("创建检测记录失败: " + e.getMessage());
        }
    }

    /**
     * 删除检测记录
     */
    @Operation(summary = "删除检测记录", 
               description = "根据记录ID删除指定的病虫害检测记录，需要认证")
    @DeleteMapping("/{recordId}")
    public ApiResponse<Void> deleteDetectionRecord(
            @Parameter(description = "检测记录ID", example = "1") @PathVariable Long recordId) {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 删除检测记录 - 用户ID: {}, 记录ID: {}", userId, recordId);

            detectionService.deleteDetectionRecord(userId, recordId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("删除检测记录失败", e);
            return ApiResponse.error("删除检测记录失败: " + e.getMessage());
        }
    }

    /**
     * 清空检测历史
     */
    @Operation(summary = "清空检测历史", 
               description = "清空当前用户的所有病虫害检测历史记录，需要认证")
    @DeleteMapping("/clear")
    public ApiResponse<Void> clearDetectionHistory() {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 清空检测历史 - 用户ID: {}", userId);

            detectionService.clearUserDetectionHistory(userId);
            return ApiResponse.success(null);
        } catch (Exception e) {
            log.error("清空检测历史失败", e);
            return ApiResponse.error("清空检测历史失败: " + e.getMessage());
        }
    }

    /**
     * 上传检测图片到MinIO（Base64格式）
     */
    @Operation(summary = "上传检测图片（Base64）", 
               description = "上传Base64编码的病虫害检测图片到MinIO存储，返回图片访问URL")
    @PostMapping("/upload-image-base64")
    public ApiResponse<Map<String, String>> uploadDetectionImageBase64(@RequestBody Map<String, String> request) {
        log.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
        log.info("🔥 收到Base64图片上传请求");
        log.info("🔍 请求体keys: {}", request != null ? request.keySet() : "null");
        
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            String imageBase64 = request.get("imageBase64");
            String fileName = request.get("fileName");
            
            log.info("✅ 上传检测图片（Base64） - 用户ID: {}, 文件名: {}, Base64长度: {}", 
                    userId, fileName, imageBase64 != null ? imageBase64.length() : 0);

            // 验证参数
            if (imageBase64 == null || imageBase64.isEmpty()) {
                return ApiResponse.error("图片数据不能为空");
            }
            
            log.info("📝 收到Base64数据，原始长度: {}", imageBase64.length());
            log.info("📝 Base64前50字符: {}", imageBase64.substring(0, Math.min(50, imageBase64.length())));
            log.info("📝 Base64后20字符: {}", imageBase64.substring(Math.max(0, imageBase64.length() - 20)));
            
            // 检查并移除Base64前缀（如 data:image/png;base64,）
            String base64Content = imageBase64;
            if (imageBase64.contains(",")) {
                int commaIndex = imageBase64.indexOf(",");
                String prefix = imageBase64.substring(0, commaIndex);
                base64Content = imageBase64.substring(commaIndex + 1);
                log.info("🔍 检测到Base64前缀: {}", prefix);
                log.info("🔍 移除前缀后长度: {}", base64Content.length());
            }
            
            if (fileName == null || fileName.isEmpty()) {
                fileName = "detection_" + System.currentTimeMillis() + ".jpg";
            }

            // 解码Base64
            log.info("🔍 开始解码Base64...");
            byte[] imageBytes;
            try {
                imageBytes = java.util.Base64.getDecoder().decode(base64Content);
                log.info("✅ Base64解码成功，图片大小: {} bytes", imageBytes.length);
            } catch (IllegalArgumentException e) {
                log.error("❌ Base64解码失败: {}", e.getMessage());
                return ApiResponse.error("Base64解码失败: " + e.getMessage());
            }
            
            // 验证图片数据完整性（检查是否为有效的图片文件头）
            if (imageBytes.length < 10) {
                log.error("❌ 图片数据太小，可能不是有效的图片: {} bytes", imageBytes.length);
                return ApiResponse.error("图片数据无效，大小太小");
            }
            
            // 检查图片文件头魔数
            String fileHeader = String.format("%02X%02X%02X%02X", 
                imageBytes[0], imageBytes[1], imageBytes[2], imageBytes[3]);
            log.info("🔍 图片文件头魔数: {}", fileHeader);
            
            // JPEG: FFD8FFE0/FFD8FFE1, PNG: 89504E47, GIF: 47494638
            boolean isValidImage = fileHeader.startsWith("FFD8") || // JPEG
                                 fileHeader.startsWith("8950") || // PNG
                                 fileHeader.startsWith("4749");   // GIF
            
            if (!isValidImage) {
                log.warn("⚠️ 警告：文件头不符合常见图片格式，但继续上传");
            } else {
                log.info("✅ 图片格式验证通过");
            }
            
            // 直接上传字节数组到MinIO
            String objectName = minioService.uploadDetectionImageBytes(imageBytes, fileName);
            
            // 🔥 返回代理URL（支持模拟器和真机动态切换）
            String proxyUrl = "/api/detection/image-proxy/" + objectName;
            
            log.info("✅ 图片上传成功 - 对象名: {}, 代理URL: {}", objectName, proxyUrl);

            Map<String, String> result = new HashMap<>();
            result.put("objectName", objectName);
            result.put("imageUrl", proxyUrl);  // 返回相对路径，客户端自动补全
            result.put("originalName", fileName);

            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("上传检测图片失败", e);
            return ApiResponse.error("上传检测图片失败: " + e.getMessage());
        }
    }

    /**
     * 上传检测图片到MinIO（MultipartFile格式）
     */
    @Operation(summary = "上传检测图片", 
               description = "上传病虫害检测图片到MinIO存储，返回图片访问URL")
    @PostMapping(value = "/upload-image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<Map<String, String>> uploadDetectionImage(
            @Parameter(description = "检测图片文件", required = true)
            @RequestPart("file") MultipartFile file) {
        try {
            // 使用SaToken获取当前登录用户ID
            Long userId = StpUtil.getLoginIdAsLong();
            log.info("✅ 上传检测图片 - 用户ID: {}, 文件名: {}, 大小: {} bytes", 
                    userId, file.getOriginalFilename(), file.getSize());

            // 验证文件
            if (file.isEmpty()) {
                return ApiResponse.error("文件不能为空");
            }

            // 验证文件类型
            String contentType = file.getContentType();
            if (contentType == null || !contentType.startsWith("image/")) {
                return ApiResponse.error("只支持图片文件");
            }

            // 上传到MinIO检测图片专用bucket
            String objectName = minioService.uploadDetectionImage(file, file.getOriginalFilename());
            
            // 🔥 返回代理URL（支持模拟器和真机动态切换）
            String proxyUrl = "/api/detection/image-proxy/" + objectName;
            
            log.info("✅ 图片上传成功 - 对象名: {}, 代理URL: {}", objectName, proxyUrl);

            Map<String, String> result = new HashMap<>();
            result.put("objectName", objectName);
            result.put("imageUrl", proxyUrl);  // 返回相对路径，客户端自动补全
            result.put("originalName", file.getOriginalFilename());

            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("上传检测图片失败", e);
            return ApiResponse.error("上传检测图片失败: " + e.getMessage());
        }
    }
    
    /**
     * 获取所有病虫害名称列表（用于筛选）
     */
    @Operation(summary = "获取病虫害名称列表", description = "获取所有检测记录中出现的病虫害名称")
    @GetMapping("/disease-names")
    public ApiResponse<List<String>> getDiseaseNames() {
        try {
            List<String> diseaseNames = detectionService.getAllDiseaseNames();
            return ApiResponse.success(diseaseNames);
        } catch (Exception e) {
            log.error("获取病虫害名称列表失败", e);
            return ApiResponse.error("获取病虫害名称列表失败: " + e.getMessage());
        }
    }
    
    /**
     * 批量导出检测记录图片为数据集（zip压缩包）
     */
    @Operation(summary = "导出图片数据集", description = "根据病虫害名称批量导出检测图片为zip文件，用于数据集制作")
    @PostMapping("/export-dataset")
    public void exportDataset(
            @Parameter(description = "病虫害名称", example = "稻瘟病") @RequestParam(required = false) String diseaseName,
            @Parameter(description = "检测记录ID列表") @RequestBody(required = false) List<Long> recordIds,
            jakarta.servlet.http.HttpServletResponse response) {
        
        jakarta.servlet.ServletOutputStream outputStream = null;
        try {
            log.info("📦 开始导出数据集 - 病虫害: {}, 记录数: {}", 
                diseaseName, recordIds != null ? recordIds.size() : "全部");
            
            // 设置响应头（压缩包名直接使用病虫害名称）
            String filename = (diseaseName != null && !diseaseName.isEmpty()) 
                ? diseaseName + ".zip" 
                : "检测数据集.zip";
            
            // 对文件名进行URL编码，支持中文
            String encodedFilename = java.net.URLEncoder.encode(filename, "UTF-8").replaceAll("\\+", "%20");
            
            response.setContentType("application/zip");
            response.setCharacterEncoding("UTF-8");
            response.setHeader("Content-Disposition", "attachment; filename*=UTF-8''" + encodedFilename);
            
            // 获取输出流
            outputStream = response.getOutputStream();
            
            // 调用服务导出
            detectionService.exportDataset(diseaseName, recordIds, outputStream);
            
            // 确保数据写入
            outputStream.flush();
            
            log.info("✅ 数据集导出成功");
            
        } catch (Exception e) {
            log.error("❌ 导出数据集失败", e);
            // 清空响应
            response.reset();
            response.setContentType("application/json;charset=UTF-8");
            try {
                response.getWriter().write("{\"error\":\"" + e.getMessage() + "\"}");
            } catch (Exception ex) {
                log.error("写入错误响应失败", ex);
            }
        }
    }
    
    /**
     * 图片代理接口 - 解决HarmonyOS模拟器无法直接访问MinIO的问题
     * 前端通过此接口访问MinIO图片，后端负责转发
     */
    @Operation(summary = "获取检测图片", description = "通过代理获取MinIO中的检测图片（用于HarmonyOS模拟器）")
    @GetMapping("/image-proxy/{objectName:.+}")
    public ResponseEntity<InputStreamResource> getDetectionImage(
            @Parameter(description = "MinIO对象名称") @PathVariable String objectName) {
        try {
            log.info("📷 图片代理请求 - 对象名: {}", objectName);
            
            // 从MinIO下载图片
            InputStream inputStream = minioService.downloadDetectionImage(objectName);
            
            // 根据文件扩展名确定Content-Type
            String contentType = "image/jpeg"; // 默认
            if (objectName.toLowerCase().endsWith(".png")) {
                contentType = "image/png";
            } else if (objectName.toLowerCase().endsWith(".jpg") || objectName.toLowerCase().endsWith(".jpeg")) {
                contentType = "image/jpeg";
            } else if (objectName.toLowerCase().endsWith(".gif")) {
                contentType = "image/gif";
            }
            
            // 返回图片流
            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.parseMediaType(contentType));
            headers.setCacheControl("max-age=31536000"); // 缓存1年
            
            return ResponseEntity.ok()
                    .headers(headers)
                    .body(new InputStreamResource(inputStream));
                    
        } catch (Exception e) {
            log.error("❌ 获取检测图片失败 - 对象名: {}", objectName, e);
            return ResponseEntity.notFound().build();
        }
    }
}


