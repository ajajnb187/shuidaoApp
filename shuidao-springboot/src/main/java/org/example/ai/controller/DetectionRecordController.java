package org.example.ai.controller;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.DetectionRecordDTO;
import org.example.ai.dto.SaveDetectionRequest;
import org.example.ai.service.DetectionService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 检测记录控制器 - 专门处理检测结果保存
 */
@Slf4j
@RestController
@RequestMapping("/api/detection-records")
@RequiredArgsConstructor
@Tag(name = "检测记录管理", description = "病虫害检测记录的保存和查询")
public class DetectionRecordController {

    private final DetectionService detectionService;

    /**
     * 保存检测记录（JSON格式，图片URL已通过其他接口上传）
     * 
     * @param request 检测记录请求
     * @return 保存结果
     */
    @Operation(summary = "保存检测记录", 
               description = "保存检测结果到数据库，图片URL需要预先通过上传接口获取")
    @PostMapping("/save")
    public ResponseEntity<Map<String, Object>> saveDetectionRecord(
            @RequestBody SaveDetectionRequest request) {
        
        log.info("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
        log.info("🔥 收到检测记录保存请求");
        log.info("🔍 请求体完整内容: {}", request);
        log.info("🔍 检测ID: [{}]", request.getDetectionId());
        log.info("🔍 病害名称: [{}] (类型: {})", request.getDiseaseName(), 
            request.getDiseaseName() != null ? request.getDiseaseName().getClass().getSimpleName() : "null");
        log.info("🔍 置信度: [{}]", request.getConfidence());
        log.info("🔍 严重程度: [{}]", request.getSeverity());
        log.info("🔍 图片URL: [{}]", request.getImageUrl());
        
        log.info("🔍 步骤1: 开始获取用户ID...");
        
        Map<String, Object> response = new HashMap<>();
        
        try {
            // 1. 获取用户ID
            Long userId;
            try {
                userId = StpUtil.getLoginIdAsLong();
                log.info("✅ 用户ID: {}", userId);
            } catch (Exception e) {
                log.error("❌ 用户未登录: {}", e.getMessage());
                response.put("success", false);
                response.put("message", "用户未登录，请先登录");
                return ResponseEntity.status(401).body(response);
            }
            
            log.info("🔍 步骤2: 开始构建检测记录DTO...");
            // 2. 构建检测记录DTO
            DetectionRecordDTO recordDTO = new DetectionRecordDTO();
            recordDTO.setDetectionId(request.getDetectionId());
            recordDTO.setDiseaseName(request.getDiseaseName());
            recordDTO.setConfidence(request.getConfidence());
            recordDTO.setSeverity(request.getSeverity());
            recordDTO.setImageUrl(request.getImageUrl());
            recordDTO.setUserQuestion("检测到水稻病虫害：" + request.getDiseaseName());
            recordDTO.setAiDiagnosis(""); // 设置空字符串作为默认值，AI诊断将在后续更新
            
            log.info("✅ DTO构建完成: {}", recordDTO);
            log.info("   - 检测ID: {}", recordDTO.getDetectionId());
            log.info("   - 病害名称: {}", recordDTO.getDiseaseName());
            log.info("   - 图片URL: {}", recordDTO.getImageUrl());
            
            log.info("🔍 步骤3: 开始调用DetectionService保存到数据库...");
            // 3. 保存检测记录到数据库
            DetectionRecordDTO savedRecord = detectionService.createDetectionRecord(userId, recordDTO);
            log.info("✅ DetectionService返回结果: {}", savedRecord);
            log.info("✅ 检测记录保存成功，记录ID: {}", savedRecord.getId());
            
            // 4. 返回成功响应
            response.put("success", true);
            response.put("message", "检测记录保存成功");
            
            // 构建响应数据，处理可能的null值
            Map<String, Object> responseData = new HashMap<>();
            responseData.put("recordId", savedRecord.getId());
            responseData.put("imageUrl", request.getImageUrl() != null ? request.getImageUrl() : "");
            responseData.put("detectionId", request.getDetectionId() != null ? request.getDetectionId() : "");
            responseData.put("diseaseName", request.getDiseaseName() != null ? request.getDiseaseName() : "");
            
            response.put("data", responseData);
            
            log.info("🔍 响应数据详情:");
            log.info("   - recordId: {}", savedRecord.getId());
            log.info("   - imageUrl: {}", request.getImageUrl());
            log.info("   - detectionId: {}", request.getDetectionId());
            log.info("   - diseaseName: {}", request.getDiseaseName());
            
            log.info("🔍 步骤4: 构建响应数据...");
            log.info("✅ 响应数据: {}", response);
            log.info("=====检测记录保存完成=====");
            return ResponseEntity.ok(response);
            
        } catch (Exception e) {
            log.error("❌ 保存检测记录失败 - 异常类型: {}", e.getClass().getSimpleName());
            log.error("❌ 异常消息: {}", e.getMessage());
            log.error("❌ 异常堆栈:", e);
            response.put("success", false);
            response.put("message", "保存检测记录失败: " + e.getMessage());
            log.info("❌ 返回错误响应: {}", response);
            return ResponseEntity.status(500).body(response);
        }
    }

    /**
     * 获取用户最近的检测记录
     * 
     * @param limit 获取记录数量，默认为3条
     * @return 检测记录列表
     */
    @Operation(summary = "获取最近检测记录", 
               description = "获取用户最近的检测记录，用于首页展示")
    @GetMapping("/recent")
    public ResponseEntity<Map<String, Object>> getRecentDetections(
            @Parameter(description = "获取记录数量") 
            @RequestParam(defaultValue = "3") int limit) {
        
        log.info("收到获取最近检测记录请求 - 数量限制: {}", limit);
        
        Map<String, Object> response = new HashMap<>();
        
        try {
            // 获取用户ID
            Long userId;
            try {
                userId = StpUtil.getLoginIdAsLong();
                log.info("用户ID: {}", userId);
            } catch (Exception e) {
                log.error("用户未登录: {}", e.getMessage());
                response.put("success", false);
                response.put("message", "用户未登录，请先登录");
                return ResponseEntity.status(401).body(response);
            }
            
            // 获取最近的检测记录（第1页，指定数量）
            List<DetectionRecordDTO> records = detectionService.getUserDetectionHistory(userId, 1, limit);
            
            log.info("成功获取 {} 条最近检测记录", records.size());
            
            response.put("success", true);
            response.put("message", "获取检测记录成功");
            response.put("data", records);
            
            return ResponseEntity.ok(response);
            
        } catch (Exception e) {
            log.error("获取最近检测记录失败", e);
            response.put("success", false);
            response.put("message", "获取检测记录失败: " + e.getMessage());
            return ResponseEntity.status(500).body(response);
        }
    }

    /**
     * 删除单条检测记录（软删除）
     * 
     * @param recordId 记录ID
     * @return 删除结果
     */
    @Operation(summary = "删除检测记录", description = "用户删除单条检测记录（软删除，管理员仍可查看）")
    @DeleteMapping("/{recordId}")
    public ResponseEntity<Map<String, Object>> deleteRecord(
            @Parameter(description = "记录ID") @PathVariable Long recordId) {
        
        log.info("🗑️ 收到删除检测记录请求 - 记录ID: {}", recordId);
        
        Map<String, Object> response = new HashMap<>();
        
        try {
            // 获取用户ID
            Long userId;
            try {
                userId = StpUtil.getLoginIdAsLong();
                log.info("用户ID: {}", userId);
            } catch (Exception e) {
                log.error("用户未登录: {}", e.getMessage());
                response.put("success", false);
                response.put("message", "用户未登录，请先登录");
                return ResponseEntity.status(401).body(response);
            }
            
            // 软删除检测记录
            detectionService.deleteDetectionRecord(userId, recordId);
            
            log.info("✅ 删除检测记录成功");
            
            response.put("success", true);
            response.put("message", "删除成功");
            
            return ResponseEntity.ok(response);
            
        } catch (Exception e) {
            log.error("删除检测记录失败", e);
            response.put("success", false);
            response.put("message", "删除失败: " + e.getMessage());
            return ResponseEntity.status(500).body(response);
        }
    }

    /**
     * 批量删除检测记录（软删除）
     * 
     * @param recordIds 记录ID列表
     * @return 删除结果
     */
    @Operation(summary = "批量删除检测记录", description = "用户批量删除检测记录（软删除，管理员仍可查看）")
    @DeleteMapping("/batch")
    public ResponseEntity<Map<String, Object>> batchDeleteRecords(
            @RequestBody List<Long> recordIds) {
        
        log.info("🗑️ 收到批量删除检测记录请求 - 记录数量: {}", recordIds.size());
        
        Map<String, Object> response = new HashMap<>();
        
        try {
            // 获取用户ID
            Long userId;
            try {
                userId = StpUtil.getLoginIdAsLong();
                log.info("用户ID: {}", userId);
            } catch (Exception e) {
                log.error("用户未登录: {}", e.getMessage());
                response.put("success", false);
                response.put("message", "用户未登录，请先登录");
                return ResponseEntity.status(401).body(response);
            }
            
            // 批量软删除检测记录
            detectionService.batchDeleteDetectionRecords(userId, recordIds);
            
            log.info("✅ 批量删除检测记录成功");
            
            response.put("success", true);
            response.put("message", "批量删除成功");
            
            return ResponseEntity.ok(response);
            
        } catch (Exception e) {
            log.error("批量删除检测记录失败", e);
            response.put("success", false);
            response.put("message", "批量删除失败: " + e.getMessage());
            return ResponseEntity.status(500).body(response);
        }
    }

    /**
     * 清空用户检测历史（软删除）
     * 
     * @return 清空结果
     */
    @Operation(summary = "清空检测历史", description = "用户清空所有检测历史（软删除，管理员仍可查看）")
    @DeleteMapping("/clear")
    public ResponseEntity<Map<String, Object>> clearHistory() {
        
        log.info("🗑️ 收到清空检测历史请求");
        
        Map<String, Object> response = new HashMap<>();
        
        try {
            // 获取用户ID
            Long userId;
            try {
                userId = StpUtil.getLoginIdAsLong();
                log.info("用户ID: {}", userId);
            } catch (Exception e) {
                log.error("用户未登录: {}", e.getMessage());
                response.put("success", false);
                response.put("message", "用户未登录，请先登录");
                return ResponseEntity.status(401).body(response);
            }
            
            // 清空用户检测历史（软删除）
            detectionService.clearUserDetectionHistory(userId);
            
            log.info("✅ 清空检测历史成功");
            
            response.put("success", true);
            response.put("message", "清空成功");
            
            return ResponseEntity.ok(response);
            
        } catch (Exception e) {
            log.error("清空检测历史失败", e);
            response.put("success", false);
            response.put("message", "清空失败: " + e.getMessage());
            return ResponseEntity.status(500).body(response);
        }
    }
}
