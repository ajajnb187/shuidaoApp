import { ApiConfig } from '../config/ApiConfig';

/**
 * 图片URL处理工具类
 * 统一处理MinIO URL和代理URL的转换
 */
export class ImageUrlHelper {
  
  /**
   * 将各种格式的图片URL转换为完整的可访问URL
   * 
   * 支持的输入格式：
   * 1. 相对代理路径: /api/detection/image-proxy/xxx.jpg
   * 2. MinIO URL: http://localhost:9000/rice-disease-images/xxx.jpg?签名参数
   * 3. 完整代理URL: http://10.0.2.2:8084/api/detection/image-proxy/xxx.jpg
   * 
   * @param imageUrl 图片URL（任意格式）
   * @param logPrefix 日志前缀，用于调试
   * @returns 完整的可访问URL
   */
  static convertToAccessibleUrl(imageUrl: string | undefined, logPrefix: string = '[ImageUrl]'): string | undefined {
    if (!imageUrl) return undefined;
    
    try {
      // 情况1：相对代理路径（后端新版本返回格式）
      if (imageUrl.startsWith('/api/detection/image-proxy/') || imageUrl.startsWith('/api/user/avatar-proxy/')) {
        const baseUrl = ApiConfig.getInstance().getBaseUrl();
        // 移除imageUrl开头的/api，因为baseUrl已包含/api
        const pathWithoutApi = imageUrl.replace(/^\/api/, '');
        const fullUrl = `${baseUrl}${pathWithoutApi}`;
        console.info(`${logPrefix} ✅ 补全相对路径`);
        console.info(`${logPrefix}    原始: ${imageUrl}`);
        console.info(`${logPrefix}    补全: ${fullUrl}`);
        return fullUrl;
      }
      
      // 情况2：已经是完整的代理URL
      if (imageUrl.includes('/detection/image-proxy/') || imageUrl.includes('/user/avatar-proxy/')) {
        console.info(`${logPrefix} ✅ 已是完整URL: ${imageUrl}`);
        return imageUrl;
      }
      
      // 情况3：MinIO格式URL（旧版本格式，兼容处理）
      const minioMatch = imageUrl.match(/rice-disease-images\/([^?]+)/);
      if (minioMatch && minioMatch[1]) {
        const objectName = minioMatch[1];
        const baseUrl = ApiConfig.getInstance().getBaseUrl();
        const proxyUrl = `${baseUrl}/detection/image-proxy/${objectName}`;
        console.info(`${logPrefix} 🔄 转换MinIO URL`);
        console.info(`${logPrefix}    原始: ${imageUrl}`);
        console.info(`${logPrefix}    转换: ${proxyUrl}`);
        return proxyUrl;
      }
      
      // 情况4：头像MinIO URL
      const avatarMatch = imageUrl.match(/avatars\/([^?]+)/);
      if (avatarMatch && avatarMatch[1]) {
        const objectName = avatarMatch[1];
        const baseUrl = ApiConfig.getInstance().getBaseUrl();
        const proxyUrl = `${baseUrl}/user/avatar-proxy/${objectName}`;
        console.info(`${logPrefix} 🔄 转换头像URL`);
        console.info(`${logPrefix}    原始: ${imageUrl}`);
        console.info(`${logPrefix}    转换: ${proxyUrl}`);
        return proxyUrl;
      }
      
    } catch (e) {
      console.error(`${logPrefix} ❌ URL转换失败:`, e);
    }
    
    console.warn(`${logPrefix} ⚠️ 无法识别的URL格式: ${imageUrl}`);
    return imageUrl; // 转换失败，返回原URL
  }
  
  /**
   * 批量转换URL数组
   * @param urls URL数组
   * @param logPrefix 日志前缀
   * @returns 转换后的URL数组
   */
  static convertUrlArray(urls: (string | undefined)[], logPrefix: string = '[ImageUrl]'): (string | undefined)[] {
    return urls.map(url => ImageUrlHelper.convertToAccessibleUrl(url, logPrefix));
  }
  
  /**
   * 检查URL是否为相对路径
   */
  static isRelativePath(url: string | undefined): boolean {
    if (!url) return false;
    return url.startsWith('/');
  }
  
  /**
   * 检查URL是否为代理URL
   */
  static isProxyUrl(url: string | undefined): boolean {
    if (!url) return false;
    return url.includes('/image-proxy/') || url.includes('/avatar-proxy/');
  }
  
  /**
   * 检查URL是否为MinIO URL
   */
  static isMinioUrl(url: string | undefined): boolean {
    if (!url) return false;
    return url.includes('rice-disease-images/') || url.includes('avatars/');
  }
}
