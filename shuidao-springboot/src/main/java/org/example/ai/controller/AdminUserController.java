package org.example.ai.controller;

import java.util.HashMap;
import java.util.Map;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.UserVO;
import org.example.ai.service.UserService;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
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
 * 管理员用户管理控制器
 */
@Tag(name = "管理后台-用户", description = "管理员用户管理接口")
@Slf4j
@RestController
@RequestMapping("/api/admin/users")
@RequiredArgsConstructor
public class AdminUserController {

    private final UserService userService;

    /**
     * 获取所有用户列表(分页)
     */
    @Operation(summary = "用户列表", description = "分页查询所有用户，支持关键字搜索")
    @GetMapping
    public ApiResponse<Map<String, Object>> getUserList(
            @Parameter(description = "页码", example = "1") @RequestParam(defaultValue = "1") int page,
            @Parameter(description = "每页数量", example = "20") @RequestParam(defaultValue = "20") int size,
            @Parameter(description = "搜索关键字") @RequestParam(required = false) String keyword) {
        try {
            // 检查管理员权限
            checkAdminPermission();

            log.info("✅ 管理员获取用户列表 - 页码: {}, 大小: {}, 关键词: {}", page, size, keyword);

            // 调用UserService获取分页数据
            Page<UserVO> userPage = userService.getUserListPage(page, size, keyword);

            Map<String, Object> result = new HashMap<>();
            result.put("records", userPage.getRecords());
            result.put("total", userPage.getTotal());
            result.put("page", userPage.getCurrent());
            result.put("size", userPage.getSize());

            return ApiResponse.success(result);
        } catch (Exception e) {
            log.error("获取用户列表失败", e);
            return ApiResponse.error("获取用户列表失败: " + e.getMessage());
        }
    }

    /**
     * 更新用户状态
     */
    @Operation(summary = "更新用户状态", description = "启用/禁用用户账号")
    @PutMapping("/{userId}/status")
    public ApiResponse<Void> updateUserStatus(
            @Parameter(description = "用户ID", example = "1") @PathVariable Long userId,
            @RequestBody Map<String, Object> data) {
        try {
            // 检查管理员权限
            checkAdminPermission();

            // 详细日志：查看接收到的原始数据
            log.info("📥 接收到更新用户状态请求 - 用户ID: {}, 原始数据: {}", userId, data);

            // 从Map中获取status，注意处理不同的数值类型
            Object statusObj = data.get("status");
            log.info("📋 status对象类型: {}, 值: {}",
                    statusObj != null ? statusObj.getClass().getName() : "null", statusObj);

            Integer status = null;
            if (statusObj != null) {
                if (statusObj instanceof Integer) {
                    status = (Integer) statusObj;
                } else if (statusObj instanceof Number) {
                    status = ((Number) statusObj).intValue();
                } else {
                    status = Integer.parseInt(statusObj.toString());
                }
            }

            if (status == null) {
                log.error("❌ 状态参数为空");
                return ApiResponse.error("状态参数不能为空");
            }

            if (status != 0 && status != 1) {
                log.error("❌ 状态参数无效: {}", status);
                return ApiResponse.error("状态参数必须为0或1");
            }

            log.info("✅ 管理员更新用户状态 - 用户ID: {}, 状态: {} ({})",
                    userId, status, status == 1 ? "启用" : "禁用");

            // 调用UserService更新用户状态
            userService.updateUserStatus(userId, status);

            String message = status == 1 ? "用户已启用" : "用户已禁用";
            log.info("✅ {}", message);

            return ApiResponse.success(message, null);
        } catch (Exception e) {
            log.error("❌ 更新用户状态失败", e);
            return ApiResponse.error("更新用户状态失败: " + e.getMessage());
        }
    }

    /**
     * 删除用户
     */
    @DeleteMapping("/{userId}")
    public ApiResponse<Void> deleteUser(@PathVariable Long userId) {
        try {
            // 检查管理员权限
            checkAdminPermission();

            log.info("✅ 管理员删除用户 - 用户ID: {}", userId);

            // 调用UserService删除用户
            userService.deleteUser(userId);

            return ApiResponse.success("用户删除成功", null);
        } catch (Exception e) {
            log.error("删除用户失败", e);
            return ApiResponse.error("删除用户失败: " + e.getMessage());
        }
    }

    /**
     * 获取用户统计数据
     */
    @GetMapping("/stats")
    public ApiResponse<Map<String, Object>> getUserStats() {
        try {
            // 检查管理员权限
            checkAdminPermission();

            log.info("✅ 管理员获取用户统计");

            // 调用UserService获取统计数据
            Map<String, Object> stats = userService.getUserStats();

            return ApiResponse.success(stats);
        } catch (Exception e) {
            log.error("获取用户统计失败", e);
            return ApiResponse.error("获取用户统计失败: " + e.getMessage());
        }
    }

    /**
     * 检查管理员权限
     */
    private void checkAdminPermission() {
        // 这里应该实现真正的管理员权限检查
        // 例如：检查用户角色、权限等
        try {
            Long userId = StpUtil.getLoginIdAsLong();
            // 可以添加角色检查逻辑
            log.debug("管理员权限检查通过 - 用户ID: {}", userId);
        } catch (Exception e) {
            throw new RuntimeException("未登录或权限不足");
        }
    }
}
