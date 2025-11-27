package org.example.ai.controller;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.AppVersionInfo;
import org.example.ai.service.AppVersionService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 应用管理控制器 - 客户端API
 */
@Tag(name = "应用管理", description = "应用版本检查、配置等接口")
@Slf4j
@RestController
@RequestMapping("/api/app")
@RequiredArgsConstructor
public class AppController {

    private final AppVersionService appVersionService;
    
    /**
     * 检查应用更新
     * 公开接口，无需认证
     */
    @Operation(
        summary = "检查应用更新",
        description = "检查是否有新版本可用，返回版本信息和更新内容"
    )
    @SecurityRequirement(name = "")
    @GetMapping("/check-update")
    public ApiResponse<AppVersionInfo> checkUpdate(
            @Parameter(description = "当前版本号", example = "1.0.0")
            @RequestParam(required = false) String currentVersion,
            
            @Parameter(description = "当前版本代码", example = "1000000")
            @RequestParam(required = false) Integer currentVersionCode,
            
            @Parameter(description = "平台", example = "harmonyos")
            @RequestParam(required = false, defaultValue = "harmonyos") String platform) {
        
        log.info("收到版本检查请求 - 当前版本: {}, 版本代码: {}, 平台: {}", currentVersion, currentVersionCode, platform);
        
        try {
            // 从数据库查询最新版本信息
            AppVersionInfo versionInfo = appVersionService.checkUpdate(currentVersionCode, platform);
            
            log.info("版本检查结果 - 需要更新: {}, 最新版本: {}", 
                    versionInfo.getNeedUpdate(), versionInfo.getVersionName());
            
            return ApiResponse.success(
                versionInfo.getNeedUpdate() ? "发现新版本" : "已是最新版本",
                versionInfo
            );
        } catch (Exception e) {
            log.error("版本检查失败", e);
            return ApiResponse.error("版本检查失败: " + e.getMessage());
        }
    }
    
    /**
     * 获取版本更新日志
     */
    @Operation(
        summary = "获取版本更新日志",
        description = "获取指定版本的更新内容"
    )
    @SecurityRequirement(name = "")
    @GetMapping("/changelog")
    public ApiResponse<String> getChangeLog(
            @Parameter(description = "平台", example = "harmonyos")
            @RequestParam(required = false, defaultValue = "harmonyos") String platform) {
        
        try {
            var latestVersion = appVersionService.getLatestVersion(platform);
            if (latestVersion != null && latestVersion.getChangeLog() != null) {
                return ApiResponse.success("获取更新日志成功", latestVersion.getChangeLog());
            }
            return ApiResponse.error("未找到更新日志");
        } catch (Exception e) {
            log.error("获取更新日志失败", e);
            return ApiResponse.error("获取更新日志失败: " + e.getMessage());
        }
    }
    
    /**
     * 应用健康检查
     */
    @Operation(
        summary = "应用健康检查",
        description = "检查应用服务是否正常运行"
    )
    @SecurityRequirement(name = "")
    @GetMapping("/health")
    public ApiResponse<Object> healthCheck() {
        return ApiResponse.success("应用服务运行正常", null);
    }
}
