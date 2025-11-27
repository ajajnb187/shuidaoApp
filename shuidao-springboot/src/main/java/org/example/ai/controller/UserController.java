package org.example.ai.controller;

import org.example.ai.dto.*;
import org.example.ai.service.UserService;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 用户控制器 - 使用简单的Session管理
 */
@Tag(name = "用户认证", description = "用户登录、注册、个人信息管理接口")
@Slf4j
@RestController
@RequestMapping("/api/user")
@RequiredArgsConstructor
public class UserController {

    private final UserService userService;

    /**
     * 用户登录
     * 不需要鉴权，所有人都可以访问
     */
    @Operation(summary = "用户登录", 
               description = "使用用户名和密码登录，返回token用于后续请求认证")
    @SecurityRequirement(name = "")
    @PostMapping("/login")
    public ApiResponse<LoginResponse> login(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(
                description = "登录请求，包含用户名和密码",
                required = true
            )
            @Validated @RequestBody LoginRequest request) {
        LoginResponse response = userService.login(request);
        log.info("用户登录成功: {}", request.getUsername());
        return ApiResponse.success("登录成功", response);
    }

    /**
     * 用户注册  
     * 不需要鉴权，所有人都可以访问
     */
    @Operation(summary = "用户注册", 
               description = "注册新用户账号")
    @SecurityRequirement(name = "")
    @PostMapping("/register")
    public ApiResponse<UserVO> register(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(
                description = "注册请求，包含用户名、密码等信息",
                required = true
            )
            @Validated @RequestBody RegisterRequest request) {
        UserVO user = userService.register(request);
        log.info("用户注册成功: {}", request.getUsername());
        return ApiResponse.success("注册成功", user);
    }

    /**
     * 华为账号一键登录
     * 不需要鉴权，所有人都可以访问
     */
    @Operation(summary = "华为账号一键登录", 
               description = "使用华为账号授权码登录，首次登录自动注册")
    @SecurityRequirement(name = "")
    @PostMapping("/huawei-login")
    public ApiResponse<LoginResponse> huaweiAccountLogin(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(
                description = "华为账号登录请求，包含授权码和用户信息",
                required = true
            )
            @Validated @RequestBody HuaweiAccountLoginRequest request) {
        LoginResponse response = userService.huaweiAccountLogin(request);
        log.info("华为账号登录成功: OpenID={}", request.getOpenId());
        return ApiResponse.success("登录成功", response);
    }

    /**
     * 获取当前用户信息
     */
    @Operation(summary = "获取当前用户信息", 
               description = "获取已登录用户的详细信息，需要认证")
    @GetMapping("/info")
    public ApiResponse<UserVO> getCurrentUser() {
        log.info("收到获取用户信息请求");
        try {
            UserVO user = userService.getCurrentUser();
            log.info("获取用户信息成功: {}", user.getUsername());
            return ApiResponse.success("获取成功", user);
        } catch (Exception e) {
            log.warn("获取用户信息失败: {}", e.getMessage());
            throw e;
        }
    }

    /**
     * 更新个人资料
     */
    @Operation(summary = "更新个人资料", 
               description = "更新用户的个人信息，需要认证")
    @PutMapping("/profile")
    public ApiResponse<UserVO> updateProfile(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(
                description = "更新资料请求",
                required = true
            )
            @RequestBody UpdateProfileRequest request) {
        UserVO user = userService.updateProfile(request);
        return ApiResponse.success("更新成功", user);
    }

    /**
     * 修改密码
     */
    @Operation(summary = "修改密码", 
               description = "修改当前用户的登录密码，需要认证")
    @PutMapping("/password")
    public ApiResponse<Void> changePassword(
            @io.swagger.v3.oas.annotations.parameters.RequestBody(
                description = "修改密码请求，包含旧密码和新密码",
                required = true
            )
            @RequestBody ChangePasswordRequest request) {
        userService.changePassword(request);
        return ApiResponse.success("密码修改成功", null);
    }

    /**
     * 用户登出
     */
    @Operation(summary = "用户登出", 
               description = "退出登录，清除认证信息")
    @PostMapping("/logout")
    public ApiResponse<Void> logout() {
        userService.logout();
        return ApiResponse.success("登出成功", null);
    }
    
    /**
     * 获取当前登录状态
     * 工具方法，用于前端检查登录状态
     */
    @Operation(summary = "获取登录状态", 
               description = "检查当前用户是否已登录")
    @SecurityRequirement(name = "")
    @GetMapping("/status")
    public ApiResponse<Object> getLoginStatus(HttpSession session) {
        Long userId = (Long) session.getAttribute("userId");
        boolean isLogin = (userId != null);
        
        if (isLogin) {
            String username = (String) session.getAttribute("username");
            String token = (String) session.getAttribute("token");
            
            return ApiResponse.success("已登录", new Object() {
                public final boolean isLogin = true;
                public final Long userId = UserController.this.getUserIdFromSession(session);
                public final String username = this.username;
                public final String tokenValue = token != null ? token : "";
            });
        } else {
            return ApiResponse.success("未登录", new Object() {
                public final boolean isLogin = false;
            });
        }
    }
    
    // 辅助方法
    private String getUsername(String username) {
        return username != null ? username : "";
    }
    
    private Long getUserIdFromSession(HttpSession session) {
        return (Long) session.getAttribute("userId");
    }
}

