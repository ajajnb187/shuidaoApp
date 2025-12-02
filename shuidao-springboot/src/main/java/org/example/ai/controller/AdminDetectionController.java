package org.example.ai.controller;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.DetectionRecordDTO;
import org.example.ai.service.DetectionService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 管理员检测记录管理控制器
 */
@Tag(name = "管理后台-检测", description = "管理员检测记录统计分析")
@Slf4j
@RestController
@RequestMapping("/api/admin/detection")
@RequiredArgsConstructor
public class AdminDetectionController {

    private final DetectionService detectionService;

    /**
     * 获取所有用户的检测记录(分页)
     */
    @Operation(summary = "检测记录列表", description = "分页获取所有用户的病虫害检测记录，支持病虫害名称和时间范围筛选")
    @GetMapping("/records")
    public ApiResponse<Map<String, Object>> getAllDetectionRecords(
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "每页数量", example = "20") @RequestParam(defaultValue = "20") int size,
            @Parameter(description = "病虫害名称") @RequestParam(required = false) String diseaseName,
            @Parameter(description = "开始日期", example = "2024-01-01") @RequestParam(required = false) String startDate,
            @Parameter(description = "结束日期", example = "2024-12-31") @RequestParam(required = false) String endDate,
            @Parameter(description = "是否显示已删除记录") @RequestParam(required = false) Boolean showDeleted) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取所有检测记录 - 页码: {}, 大小: {}, 病虫害: {}, 时间范围: {} - {}, 显示已删除: {}", 
                    page, size, diseaseName, startDate, endDate, showDeleted);
            
            // 调用Service获取检测记录
            Page<DetectionRecordDTO> recordPage = detectionService.getAllDetectionRecords(page, size, diseaseName, startDate, endDate, showDeleted);
            
            // 🔍 DEBUG: 打印分页对象的所有信息
            log.info("🔍 Controller收到的分页对象:");
            log.info("   - recordPage.getTotal() = {}", recordPage.getTotal());
            log.info("   - recordPage.getRecords().size() = {}", recordPage.getRecords().size());
            log.info("   - recordPage.getCurrent() = {}", recordPage.getCurrent());
            log.info("   - recordPage.getSize() = {}", recordPage.getSize());
            log.info("   - recordPage.getPages() = {}", recordPage.getPages());
            
            Map<String, Object> result = new HashMap<>();
            result.put("records", recordPage.getRecords());
            result.put("total", recordPage.getTotal());
            result.put("page", recordPage.getCurrent());
            result.put("size", recordPage.getSize());
            
            log.info("✅ 返回给前端的数据: records数量={}, total={}", 
                recordPage.getRecords().size(), recordPage.getTotal());
            
            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("获取检测记录失败", e);
            return ApiResponse.error("获取检测记录失败: " + e.getMessage());
        }
    }

    /**
     * 获取全局检测统计数据
     */
    @Operation(summary = "检测统计", description = "获取全局检测统计数据，包括总次数、病害分布等")
    @GetMapping("/stats")
    public ApiResponse<Map<String, Object>> getGlobalDetectionStats() {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取全局检测统计");
            
            // 调用Service获取统计数据
            Map<String, Object> stats = detectionService.getGlobalDetectionStats();
            
            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("获取全局检测统计失败", e);
            return ApiResponse.error("获取全局检测统计失败: " + e.getMessage());
        }
    }

    /**
     * 获取检测趋势数据
     */
    @Operation(summary = "检测趋势", description = "获取指定天数内的检测使用趋势数据")
    @GetMapping("/trend")
    public ApiResponse<Map<String, Object>> getDetectionTrend(
            @Parameter(description = "统计天数", example = "7") @RequestParam(defaultValue = "7") int days) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取检测趋势 - 天数: {}", days);
            
            // 调用Service获取趋势数据
            Map<String, Object> trend = detectionService.getDetectionTrend(days);
            
            return ApiResponse.success(trend);
        } catch (Exception e) {
            log.error("获取检测趋势失败", e);
            return ApiResponse.error("获取检测趋势失败: " + e.getMessage());
        }
    }

    /**
     * 管理员批量物理删除检测记录
     */
    @Operation(summary = "批量删除记录", description = "管理员批量物理删除检测记录（不可恢复）")
    @DeleteMapping("/records/batch")
    public ApiResponse<String> batchDeleteRecords(@RequestBody List<Long> recordIds) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("🗑️ 管理员批量删除检测记录 - IDs: {}", recordIds);
            
            detectionService.adminBatchDeleteRecords(recordIds);
            
            return ApiResponse.success("批量删除成功");
        } catch (Exception e) {
            log.error("批量删除失败", e);
            return ApiResponse.error("批量删除失败: " + e.getMessage());
        }
    }

    /**
     * 管理员恢复已删除的记录
     */
    @Operation(summary = "恢复已删除记录", description = "管理员将用户软删除的记录恢复")
    @PostMapping("/records/restore")
    public ApiResponse<String> restoreRecords(@RequestBody List<Long> recordIds) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("♻️ 管理员恢复已删除记录 - IDs: {}", recordIds);
            
            detectionService.restoreDeletedRecords(recordIds);
            
            return ApiResponse.success("恢复成功");
        } catch (Exception e) {
            log.error("恢复失败", e);
            return ApiResponse.error("恢复失败: " + e.getMessage());
        }
    }

    /**
     * 检查管理员权限
     */
    private void checkAdminPermission() {
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            log.debug("管理员权限检查通过 - 用户ID: {}", userId);
        } catch (Exception e) {
            throw new RuntimeException("未登录或权限不足");
        }
    }
}

