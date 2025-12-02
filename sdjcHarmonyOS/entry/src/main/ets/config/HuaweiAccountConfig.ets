/**
 * 华为账号登录配置
 * 
 * 配置步骤：
 * 1. 访问 AppGallery Connect: https://developer.huawei.com/consumer/cn/service/josp/agc/index.html
 * 2. 创建项目和应用
 * 3. 启用"账号服务"，获取 Client ID
 * 4. 将 Client ID 填写到下方配置中
 */

export class HuaweiAccountConfig {
  /**
   * OAuth 2.0 客户端ID
   * 从 AppGallery Connect 控制台获取
   * 路径：构建 -> 账号服务 -> 客户端ID
   */
  static readonly CLIENT_ID = '1824820108447475520';  // ⚠️ 请替换为你的 Client ID
  
  /**
   * 授权作用域
   * 可选值：openid, profile, email, https://www.huawei.com/auth/account
   */
  static readonly SCOPES = ['openid', 'profile', 'email'];
  
  /**
   * 授权回调URI（用于Web场景）
   * HarmonyOS App不需要配置，留空即可
   */
  static readonly REDIRECT_URI = '';
  
  /**
   * 检查配置是否完成
   */
  static isConfigured(): boolean {
    const clientId: string = HuaweiAccountConfig.CLIENT_ID;
    return clientId.length > 0 && clientId !== '';
  }
}
