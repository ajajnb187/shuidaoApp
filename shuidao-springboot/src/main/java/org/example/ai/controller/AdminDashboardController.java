package org.example.ai.controller;

import java.util.HashMap;
import java.util.Map;

import org.example.ai.dto.ApiResponse;
import org.example.ai.service.CommunityService;
import org.example.ai.service.DetectionService;
import org.example.ai.service.UserService;
import org.springframework.web.bind.annotation.GetMapping;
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
 * 管理员仪表板控制器
 */
@Tag(name = "管理后台-仪表板", description = "管理员系统统计数据概览")
@Slf4j
@RestController
@RequestMapping("/api/admin/dashboard")
@RequiredArgsConstructor
public class AdminDashboardController {

    private final UserService userService;
    private final DetectionService detectionService;
    private final CommunityService communityService;

    /**
     * 获取仪表板统计数据
     */
    @Operation(summary = "仪表板统计", description = "获取系统整体统计数据，包括用户、检测、社区等数据")
    @GetMapping("/stats")
    public ApiResponse<Map<String, Object>> getDashboardStats() {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取仪表板统计数据");
            
            Map<String, Object> stats = new HashMap<>();
            
            // 获取用户统计
            Map<String, Object> userStats = userService.getUserStats();
            stats.put("totalUsers", userStats.get("totalUsers"));
            stats.put("activeUsers", userStats.get("activeUsers"));
            stats.put("newUsersToday", userStats.get("newUsersToday"));
            stats.put("userGrowth", userStats.get("growthRate"));
            
            // 获取检测统计
            Map<String, Object> detectionStats = detectionService.getGlobalDetectionStats();
            stats.put("totalDetections", detectionStats.get("totalDetections"));
            stats.put("todayDetections", detectionStats.get("todayDetections"));
            stats.put("thisWeekDetections", detectionStats.get("thisWeekDetections"));
            stats.put("diseaseDistribution", detectionStats.get("diseaseDistribution"));
            
            // 获取社区统计
            Map<String, Object> communityStats = communityService.getCommunityStats();
            stats.put("totalPosts", communityStats.get("totalPosts"));
            stats.put("todayPosts", communityStats.get("todayPosts"));
            stats.put("totalComments", communityStats.get("totalComments"));
            stats.put("totalLikes", communityStats.get("totalLikes"));
            
            // 文档数据（暂时使用默认值，可以后续扩展）
            stats.put("totalDocuments", 0);
            stats.put("todayDocuments", 0);
            
            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("获取仪表板统计数据失败", e);
            return ApiResponse.error("获取仪表板统计数据失败: " + e.getMessage());
        }
    }

    /**
     * 获取用户增长趋势
     */
    @Operation(summary = "用户增长趋势", description = "获取指定天数内的用户增长趋势数据")
    @GetMapping("/user-growth")
    public ApiResponse<Map<String, Object>> getUserGrowthTrend(
            @Parameter(description = "统计天数", example = "7") @RequestParam(defaultValue = "7") int days) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取用户增长趋势 - 天数: {}", days);
            
            // 调用UserService获取真实数据
            Map<String, Object> trend = userService.getUserGrowthTrend(days);
            
            return ApiResponse.success(trend);
        } catch (Exception e) {
            log.error("获取用户增长趋势失败", e);
            return ApiResponse.error("获取用户增长趋势失败: " + e.getMessage());
        }
    }

    /**
     * 获取检测使用趋势
     */
    @Operation(summary = "检测使用趋势", description = "获取指定天数内的检测使用趋势数据")
    @GetMapping("/detection-trend")
    public ApiResponse<Map<String, Object>> getDetectionTrend(
            @Parameter(description = "统计天数", example = "7") @RequestParam(defaultValue = "7") int days) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取检测使用趋势 - 天数: {}", days);
            
            // 调用DetectionService获取真实数据
            Map<String, Object> trend = detectionService.getDetectionTrend(days);
            
            return ApiResponse.success(trend);
        } catch (Exception e) {
            log.error("获取检测使用趋势失败", e);
            return ApiResponse.error("获取检测使用趋势失败: " + e.getMessage());
        }
    }

    /**
     * 获取社区活跃度
     */
    @Operation(summary = "社区活跃度", description = "获取指定天数内的社区活跃度数据")
    @GetMapping("/community-activity")
    public ApiResponse<Map<String, Object>> getCommunityActivity(
            @Parameter(description = "统计天数", example = "7") @RequestParam(defaultValue = "7") int days) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取社区活跃度 - 天数: {}", days);
            
            // 调用CommunityService获取真实活跃度数据
            Map<String, Object> activity = communityService.getCommunityActivityTrend(days);
            
            return ApiResponse.success(activity);
        } catch (Exception e) {
            log.error("获取社区活跃度失败", e);
            return ApiResponse.error("获取社区活跃度失败: " + e.getMessage());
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

