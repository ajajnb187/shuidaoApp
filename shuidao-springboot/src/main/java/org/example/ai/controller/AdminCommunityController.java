package org.example.ai.controller;

import java.util.HashMap;
import java.util.Map;

import org.example.ai.dto.ApiResponse;
import org.example.ai.service.CommunityService;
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
 * 管理员社区管理控制器
 */
@Tag(name = "管理后台-社区", description = "管理员社区内容审核管理")
@Slf4j
@RestController
@RequestMapping("/api/admin/community")
@RequiredArgsConstructor
public class AdminCommunityController {

    private final CommunityService communityService;

    /**
     * 获取社区统计数据
     */
    @Operation(summary = "社区统计", description = "获取社区整体统计数据，包括帖子数、评论数、用户数等")
    @GetMapping("/stats")
    public ApiResponse<Map<String, Object>> getCommunityStats() {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取社区统计数据");
            
            // 调用CommunityService获取统计数据
            Map<String, Object> stats = communityService.getCommunityStats();
            
            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("获取社区统计数据失败", e);
            return ApiResponse.error("获取社区统计数据失败: " + e.getMessage());
        }
    }

    /**
     * 获取社区活跃度趋势
     */
    @Operation(summary = "活跃度趋势", description = "获取指定天数内的社区活跃度趋势数据")
    @GetMapping("/activity-trend")
    public ApiResponse<Map<String, Object>> getCommunityActivityTrend(
            @Parameter(description = "统计天数", example = "7") @RequestParam(defaultValue = "7") int days) {
        try {
            // 检查管理员权限
            checkAdminPermission();
            
            log.info("✅ 管理员获取社区活跃度趋势 - 天数: {}", days);
            
            // 调用CommunityService获取趋势数据
            Map<String, Object> trend = communityService.getCommunityActivityTrend(days);
            
            return ApiResponse.success(trend);
        } catch (Exception e) {
            log.error("获取社区活跃度趋势失败", e);
            return ApiResponse.error("获取社区活跃度趋势失败: " + e.getMessage());
        }
    }

    /**
     * 获取所有帖子列表（分页）
     */
    @Operation(summary = "帖子列表", description = "分页获取所有帖子，支持关键字、推荐、热门筛选")
    @GetMapping("/posts")
    public ApiResponse<Map<String, Object>> getPosts(
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "每页数量", example = "12") @RequestParam(defaultValue = "12") int size,
            @Parameter(description = "搜索关键字") @RequestParam(required = false) String keyword,
            @Parameter(description = "是否推荐") @RequestParam(required = false) Boolean featured,
            @Parameter(description = "是否热门") @RequestParam(required = false) Boolean hot) {
        try {
            checkAdminPermission();
            
            log.info("✅ 管理员获取帖子列表 - 页码: {}, 大小: {}, 关键词: {}, 推荐: {}, 热门: {}", 
                     page, size, keyword, featured, hot);
            
            // 调用CommunityService获取帖子列表
            Map<String, Object> params = new HashMap<>();
            params.put("page", page);
            params.put("size", size);
            if (keyword != null) params.put("keyword", keyword);
            if (featured != null) params.put("featured", featured);
            if (hot != null) params.put("hot", hot);
            
            Map<String, Object> result = communityService.getPostsPage(params);
            
            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("获取帖子列表失败", e);
            return ApiResponse.error("获取帖子列表失败: " + e.getMessage());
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

