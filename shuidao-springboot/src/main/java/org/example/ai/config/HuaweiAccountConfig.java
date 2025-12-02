package org.example.ai.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Configuration;

/**
 * 华为账号OAuth配置
 * 
 * 配置步骤：
 * 1. 访问 AppGallery Connect (https://developer.huawei.com/consumer/cn/service/josp/agc/index.html)
 * 2. 创建应用并启用账号服务
 * 3. 获取 Client ID 和 Client Secret
 * 4. 在 application.yml 中配置相关参数
 */
@Data
@Configuration
@ConfigurationProperties(prefix = "huawei.account")
public class HuaweiAccountConfig {
    
    /**
     * OAuth 2.0 客户端ID
     * 从 AppGallery Connect 控制台获取
     */
    private String clientId = "YOUR_CLIENT_ID";
    
    /**
     * OAuth 2.0 客户端密钥
     * 从 AppGallery Connect 控制台获取
     */
    private String clientSecret = "YOUR_CLIENT_SECRET";
    
    /**
     * 华为OAuth Token接口地址
     */
    private String tokenUrl = "https://oauth-login.cloud.huawei.com/oauth2/v3/token";
    
    /**
     * 华为账号信息接口地址
     */
    private String userInfoUrl = "https://account.cloud.huawei.com/rest.php";
    
    /**
     * 重定向URI（与前端配置保持一致，HarmonyOS App可留空）
     */
    private String redirectUri = "";
    
    /**
     * 是否启用授权码验证
     * 开发环境可设为false跳过验证，生产环境必须为true
     */
    private boolean enableAuthCodeVerification = true;
    
    /**
     * 检查配置是否完成
     */
    public boolean isConfigured() {
        return clientId != null && !clientId.equals("YOUR_CLIENT_ID") 
            && clientSecret != null && !clientSecret.equals("YOUR_CLIENT_SECRET");
    }
}
