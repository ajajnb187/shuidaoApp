package org.example.ai.controller;

import java.io.InputStream;

import org.example.ai.dto.ApiResponse;
import org.example.ai.dto.ChangePasswordRequest;
import org.example.ai.dto.HuaweiAccountLoginRequest;
import org.example.ai.dto.LoginRequest;
import org.example.ai.dto.LoginResponse;
import org.example.ai.dto.RegisterRequest;
import org.example.ai.dto.UpdateProfileRequest;
import org.example.ai.dto.UserVO;
import org.example.ai.service.MinioService;
import org.example.ai.service.UserService;
import org.springframework.core.io.InputStreamResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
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
    private final MinioService minioService;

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
     * 上传用户头像（Base64编码）
     */
    @Operation(summary = "上传用户头像（Base64）", 
               description = "上传Base64编码的用户头像图片到MinIO，返回访问URL")
    @PostMapping("/avatar/upload-base64")
    public ApiResponse<String> uploadAvatarBase64(@RequestBody java.util.Map<String, String> request) {
        try {
            String imageBase64 = request.get("imageBase64");
            String filename = request.get("filename");
            
            if (imageBase64 == null || imageBase64.isEmpty()) {
                return ApiResponse.error("图片数据不能为空");
            }
            
            log.info("📤 收到Base64头像上传请求，文件名: {}", filename);
            
            // 解码Base64
            byte[] imageBytes = java.util.Base64.getDecoder().decode(imageBase64);
            log.info("📷 Base64解码成功，图片大小: {} bytes", imageBytes.length);
            
            // 上传到MinIO
            String objectName = minioService.uploadAvatarBytes(imageBytes, filename != null ? filename : "avatar.jpg");
            
            // 🔥 返回代理URL（支持模拟器和真机动态切换）
            String proxyUrl = "/api/user/avatar-proxy/" + objectName;
            
            log.info("✅ 头像上传成功 - 对象名: {}, 代理URL: {}", objectName, proxyUrl);
            return ApiResponse.success("头像上传成功", proxyUrl);
        } catch (Exception e) {
            log.error("❌ 头像上传失败", e);
            return ApiResponse.error("头像上传失败：" + e.getMessage());
        }
    }
    
    /**
     * 上传用户头像（Multipart方式）
     */
    @Operation(summary = "上传用户头像（Multipart）", 
               description = "上传用户头像图片到MinIO，返回访问URL")
    @PostMapping("/avatar/upload")
    public ApiResponse<String> uploadAvatar(@org.springframework.web.bind.annotation.RequestParam("file") org.springframework.web.multipart.MultipartFile file) {
        try {
            log.info("📤 收到头像上传请求，文件大小: {} bytes", file.getSize());
            
            // 验证文件类型
            String contentType = file.getContentType();
            if (contentType == null || !contentType.startsWith("image/")) {
                return ApiResponse.error("只能上传图片文件");
            }
            
            // 上传到MinIO
            String objectName = minioService.uploadAvatarBytes(file.getBytes(), file.getOriginalFilename());
            
            // 🔥 返回代理URL（支持模拟器和真机动态切换）
            String proxyUrl = "/api/user/avatar-proxy/" + objectName;
            
            log.info("✅ 头像上传成功 - 对象名: {}, 代理URL: {}", objectName, proxyUrl);
            return ApiResponse.success("头像上传成功", proxyUrl);
        } catch (Exception e) {
            log.error("❌ 头像上传失败", e);
            return ApiResponse.error("头像上传失败：" + e.getMessage());
        }
    }
    
    /**
     * 头像图片代理接口 - 解决HarmonyOS模拟器无法直接访问MinIO的问题
     * 前端通过此接口访问MinIO头像图片，后端负责转发
     */
    @Operation(summary = "获取用户头像", description = "通过代理获取MinIO中的用户头像（用于HarmonyOS模拟器）")
    @SecurityRequirement(name = "")
    @GetMapping("/avatar-proxy/{objectName:.+}")
    public ResponseEntity<InputStreamResource> getAvatarImage(
            @io.swagger.v3.oas.annotations.Parameter(description = "MinIO对象名称") @PathVariable String objectName) {
        try {
            log.info("📷 头像代理请求 - 对象名: {}", objectName);
            
            // 从MinIO下载头像
            InputStream inputStream = minioService.downloadAvatar(objectName);
            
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
            log.error("❌ 获取头像失败: {}", objectName, e);
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * 获取当前登录状态
     */
    @Operation(summary = "获取登录状态", 
               description = "检查当前用户是否已登录")
    @SecurityRequirement(name = "")
    @GetMapping("/status")
    public ApiResponse<Object> getLoginStatus(HttpSession session) {
        Long userId = (Long) session.getAttribute("userId");
        
        if (userId != null) {
            return ApiResponse.success("已登录", null);
        } else {
            return ApiResponse.error("未登录");
        }
    }
}

