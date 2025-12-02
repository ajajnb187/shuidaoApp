package org.example.ai.dto;

import lombok.Data;
import jakarta.validation.constraints.NotBlank;

/**
 * 华为账号登录请求DTO
 */
@Data
public class HuaweiAccountLoginRequest {

    /**
     * 华为账号授权码
     */
    @NotBlank(message = "授权码不能为空")
    private String authorizationCode;

    /**
     * ID Token（可选）
     */
    private String idToken;

    /**
     * 华为账号OpenID
     */
    @NotBlank(message = "OpenID不能为空")
    private String openId;

    /**
     * 华为账号UnionID
     */
    @NotBlank(message = "UnionID不能为空")
    private String unionId;

    /**
     * 用户显示名称
     */
    @NotBlank(message = "显示名称不能为空")
    private String displayName;

    /**
     * 头像URL（可选）
     */
    private String avatarUrl;

    /**
     * 邮箱（可选）
     */
    private String email;
}
