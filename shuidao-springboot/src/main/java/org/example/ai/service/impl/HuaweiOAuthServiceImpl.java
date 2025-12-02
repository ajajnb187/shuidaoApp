package org.example.ai.service.impl;

import org.example.ai.config.HuaweiAccountConfig;
import org.example.ai.dto.HuaweiAccountLoginRequest;
import org.example.ai.service.HuaweiOAuthService;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Service;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestTemplate;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 华为OAuth服务实现
 * 负责与华为OAuth服务器通信，验证授权码
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class HuaweiOAuthServiceImpl implements HuaweiOAuthService {
    
    private final HuaweiAccountConfig config;
    private final RestTemplate restTemplate = new RestTemplate();
    private final ObjectMapper objectMapper = new ObjectMapper();
    
    @Override
    public HuaweiAccountLoginRequest verifyAndGetUserInfo(String authorizationCode) {
        log.info("开始验证华为账号授权码");
        
        try {
            // 1. 检查配置
            if (!config.isConfigured()) {
                log.error("华为账号配置未完成，请在 application.yml 中配置 clientId 和 clientSecret");
                return null;
            }
            
            // 2. 如果禁用了验证，直接返回（仅开发环境）
            if (!config.isEnableAuthCodeVerification()) {
                log.warn("⚠️ 授权码验证已禁用（开发模式），生产环境请务必启用");
                return null; // 返回null表示跳过验证
            }
            
            // 3. 用授权码换取访问令牌
            String accessToken = exchangeAccessToken(authorizationCode);
            if (accessToken == null) {
                log.error("获取访问令牌失败");
                return null;
            }
            
            log.info("✅ 成功获取访问令牌");
            
            // 4. 使用访问令牌获取用户信息
            HuaweiAccountLoginRequest userInfo = getUserInfo(accessToken);
            if (userInfo == null) {
                log.error("获取用户信息失败");
                return null;
            }
            
            log.info("✅ 成功获取用户信息: OpenID={}", userInfo.getOpenId());
            return userInfo;
            
        } catch (Exception e) {
            log.error("验证华为账号授权码失败", e);
            return null;
        }
    }
    
    @Override
    public boolean verifyAuthorizationCode(String authorizationCode) {
        HuaweiAccountLoginRequest userInfo = verifyAndGetUserInfo(authorizationCode);
        return userInfo != null;
    }
    
    /**
     * 用授权码换取访问令牌
     */
    private String exchangeAccessToken(String authorizationCode) {
        try {
            // 构建请求参数
            MultiValueMap<String, String> params = new LinkedMultiValueMap<>();
            params.add("grant_type", "authorization_code");
            params.add("code", authorizationCode);
            params.add("client_id", config.getClientId());
            params.add("client_secret", config.getClientSecret());
            
            if (config.getRedirectUri() != null && !config.getRedirectUri().isEmpty()) {
                params.add("redirect_uri", config.getRedirectUri());
            }
            
            // 构建请求头
            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_FORM_URLENCODED);
            
            // 发送请求
            HttpEntity<MultiValueMap<String, String>> request = new HttpEntity<>(params, headers);
            
            log.info("向华为OAuth服务器请求访问令牌: {}", config.getTokenUrl());
            ResponseEntity<String> response = restTemplate.exchange(
                config.getTokenUrl(),
                HttpMethod.POST,
                request,
                String.class
            );
            
            if (response.getStatusCode() == HttpStatus.OK && response.getBody() != null) {
                // 解析响应
                JsonNode jsonNode = objectMapper.readTree(response.getBody());
                
                // 检查是否有错误
                if (jsonNode.has("error")) {
                    String error = jsonNode.get("error").asText();
                    String errorDesc = jsonNode.has("error_description") ? 
                        jsonNode.get("error_description").asText() : "未知错误";
                    log.error("华为OAuth返回错误: {} - {}", error, errorDesc);
                    return null;
                }
                
                // 提取访问令牌
                if (jsonNode.has("access_token")) {
                    return jsonNode.get("access_token").asText();
                }
            }
            
            log.error("换取访问令牌失败: HTTP {}", response.getStatusCode());
            return null;
            
        } catch (Exception e) {
            log.error("换取访问令牌时发生异常", e);
            return null;
        }
    }
    
    /**
     * 使用访问令牌获取用户信息
     */
    private HuaweiAccountLoginRequest getUserInfo(String accessToken) {
        try {
            // 构建请求参数
            String url = config.getUserInfoUrl() + "?nsp_svc=OpenUP.User.getInfo&access_token=" + accessToken;
            
            // 构建请求头
            HttpHeaders headers = new HttpHeaders();
            headers.set("Authorization", "Bearer " + accessToken);
            
            // 发送请求
            HttpEntity<String> request = new HttpEntity<>(headers);
            
            log.info("向华为账号服务器请求用户信息");
            ResponseEntity<String> response = restTemplate.exchange(
                url,
                HttpMethod.GET,
                request,
                String.class
            );
            
            if (response.getStatusCode() == HttpStatus.OK && response.getBody() != null) {
                // 解析响应
                JsonNode jsonNode = objectMapper.readTree(response.getBody());
                
                // 检查返回码
                if (jsonNode.has("retcode") && jsonNode.get("retcode").asInt() == 0) {
                    JsonNode userInfo = jsonNode.get("userInfo");
                    
                    // 构建用户信息对象
                    HuaweiAccountLoginRequest accountInfo = new HuaweiAccountLoginRequest();
                    accountInfo.setOpenId(userInfo.has("openID") ? userInfo.get("openID").asText() : "");
                    accountInfo.setUnionId(userInfo.has("unionID") ? userInfo.get("unionID").asText() : "");
                    accountInfo.setDisplayName(userInfo.has("displayName") ? userInfo.get("displayName").asText() : "华为用户");
                    accountInfo.setAvatarUrl(userInfo.has("headPictureURL") ? userInfo.get("headPictureURL").asText() : "");
                    accountInfo.setEmail(userInfo.has("email") ? userInfo.get("email").asText() : "");
                    
                    return accountInfo;
                } else {
                    log.error("获取用户信息失败，返回码: {}", jsonNode.has("retcode") ? jsonNode.get("retcode").asInt() : "未知");
                }
            }
            
            return null;
            
        } catch (Exception e) {
            log.error("获取用户信息时发生异常", e);
            return null;
        }
    }
}
