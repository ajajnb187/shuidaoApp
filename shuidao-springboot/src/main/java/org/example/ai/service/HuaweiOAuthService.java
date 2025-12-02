package org.example.ai.service;

import org.example.ai.dto.HuaweiAccountLoginRequest;

/**
 * 华为OAuth服务接口
 */
public interface HuaweiOAuthService {
    
    /**
     * 验证华为账号授权码并获取用户信息
     * 
     * @param authorizationCode 授权码
     * @return 验证后的用户信息，如果验证失败返回null
     */
    HuaweiAccountLoginRequest verifyAndGetUserInfo(String authorizationCode);
    
    /**
     * 仅验证授权码是否有效
     * 
     * @param authorizationCode 授权码
     * @return 是否有效
     */
    boolean verifyAuthorizationCode(String authorizationCode);
}
