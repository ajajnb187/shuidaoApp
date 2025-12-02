package org.example.ai.controller;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.AppVersionCreateRequest;
import org.example.ai.entity.AppVersion;
import org.example.ai.service.AppVersionService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;

import cn.dev33.satoken.annotation.SaCheckLogin;
import cn.dev33.satoken.stp.StpUtil;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * APP版本管理控制器 - 管理端API
 * 需要管理员登录认证
 */
@Tag(name = "APP版本管理", description = "管理员管理APP版本的接口")
@Slf4j
@RestController
@RequestMapping("/api/admin/app-version")
@RequiredArgsConstructor
@SaCheckLogin
public class AdminAppVersionController {
    
    private final AppVersionService appVersionService;
    
    /**
     * 获取版本列表（分页）
     */
    @Operation(summary = "获取版本列表", description = "分页查询APP版本列表")
    @GetMapping("/list")
    public ApiResponse<Page<AppVersion>> getVersionList(
            @Parameter(description = "页码") @RequestParam(defaultValue = "1") Integer page,
            @Parameter(description = "每页大小") @RequestParam(defaultValue = "10") Integer size,
            @Parameter(description = "平台") @RequestParam(required = false) String platform) {
        
        try {
            Page<AppVersion> versionPage = appVersionService.getVersionList(page, size, platform);
            return ApiResponse.success("查询成功", versionPage);
        } catch (Exception e) {
            log.error("查询版本列表失败", e);
            return ApiResponse.error("查询失败: " + e.getMessage());
        }
    }
    
    /**
     * 创建版本
     */
    @Operation(summary = "创建版本", description = "创建新的APP版本")
    @PostMapping
    public ApiResponse<AppVersion> createVersion(
            @Valid @RequestBody AppVersionCreateRequest request) {
        
        try {
            // 从SaToken中获取当前登录用户
            String creator = "admin"; // 默认使用admin
            try {
                Object loginId = StpUtil.getLoginId();
                creator = loginId != null ? loginId.toString() : "admin";
            } catch (Exception e) {
                log.warn("获取登录用户失败，使用默认值: {}", e.getMessage());
            }
            
            AppVersion appVersion = appVersionService.createVersion(request, creator);
            return ApiResponse.success("创建成功", appVersion);
        } catch (Exception e) {
            log.error("创建版本失败", e);
            return ApiResponse.error("创建失败: " + e.getMessage());
        }
    }
    
    /**
     * 更新版本
     */
    @Operation(summary = "更新版本", description = "更新APP版本信息")
    @PutMapping("/{id}")
    public ApiResponse<AppVersion> updateVersion(
            @Parameter(description = "版本ID") @PathVariable Long id,
            @Valid @RequestBody AppVersionCreateRequest request) {
        
        try {
            // 从SaToken中获取当前登录用户
            String updater = "admin"; // 默认使用admin
            try {
                Object loginId = StpUtil.getLoginId();
                updater = loginId != null ? loginId.toString() : "admin";
            } catch (Exception e) {
                log.warn("获取登录用户失败，使用默认值: {}", e.getMessage());
            }
            
            AppVersion appVersion = appVersionService.updateVersion(id, request, updater);
            return ApiResponse.success("更新成功", appVersion);
        } catch (Exception e) {
            log.error("更新版本失败", e);
            return ApiResponse.error("更新失败: " + e.getMessage());
        }
    }
    
    /**
     * 删除版本
     */
    @Operation(summary = "删除版本", description = "删除APP版本")
    @DeleteMapping("/{id}")
    public ApiResponse<Void> deleteVersion(
            @Parameter(description = "版本ID") @PathVariable Long id) {
        
        try {
            appVersionService.deleteVersion(id);
            return ApiResponse.success("删除成功", null);
        } catch (Exception e) {
            log.error("删除版本失败", e);
            return ApiResponse.error("删除失败: " + e.getMessage());
        }
    }
    
    /**
     * 启用/禁用版本
     */
    @Operation(summary = "启用/禁用版本", description = "切换APP版本的启用状态")
    @PutMapping("/{id}/toggle-status")
    public ApiResponse<AppVersion> toggleStatus(
            @Parameter(description = "版本ID") @PathVariable Long id,
            @Parameter(description = "是否启用") @RequestParam Boolean enabled) {
        
        try {
            AppVersion appVersion = appVersionService.toggleVersionStatus(id, enabled);
            return ApiResponse.success("操作成功", appVersion);
        } catch (Exception e) {
            log.error("切换版本状态失败", e);
            return ApiResponse.error("操作失败: " + e.getMessage());
        }
    }
    
    /**
     * 获取最新版本
     */
    @Operation(summary = "获取最新版本", description = "获取指定平台的最新版本")
    @GetMapping("/latest")
    public ApiResponse<AppVersion> getLatestVersion(
            @Parameter(description = "平台") @RequestParam(defaultValue = "harmonyos") String platform) {
        
        try {
            AppVersion latestVersion = appVersionService.getLatestVersion(platform);
            if (latestVersion != null) {
                return ApiResponse.success("查询成功", latestVersion);
            }
            return ApiResponse.error("未找到版本信息");
        } catch (Exception e) {
            log.error("查询最新版本失败", e);
            return ApiResponse.error("查询失败: " + e.getMessage());
        }
    }
}
