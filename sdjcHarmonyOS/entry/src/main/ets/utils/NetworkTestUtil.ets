// 网络连接测试工具
import { ApiService } from '../services/ApiService';
import { ApiConfig } from '../config/ApiConfig';
import http from '@ohos.net.http';

export interface NetworkTestResult {
  url: string;
  success: boolean;
  responseTime: number;
  error?: string;
  statusCode?: number;
}

export class NetworkTestUtil {
  private static instance: NetworkTestUtil;
  
  static getInstance(): NetworkTestUtil {
    if (!NetworkTestUtil.instance) {
      NetworkTestUtil.instance = new NetworkTestUtil();
    }
    return NetworkTestUtil.instance;
  }
  
  // 测试单个URL连接
  async testConnection(url: string, timeout: number = 5000): Promise<NetworkTestResult> {
    const startTime = Date.now();
    const testUrl = url.endsWith('/health') ? url : `${url}/health`;
    
    try {
      const httpRequest = http.createHttp();
      
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.GET,
        header: {
          'Content-Type': 'application/json',
          'Accept': 'application/json'
        },
        readTimeout: timeout,
        connectTimeout: timeout
      };
      
      console.info(`[NetworkTest] 测试连接: ${testUrl}`);
      const response = await httpRequest.request(testUrl, options);
      const responseTime = Date.now() - startTime;
      
      httpRequest.destroy();
      
      return {
        url: url,
        success: response.responseCode === 200,
        responseTime: responseTime,
        statusCode: response.responseCode
      };
      
    } catch (error) {
      const responseTime = Date.now() - startTime;
      console.error(`[NetworkTest] 连接失败: ${testUrl}`, error);
      
      return {
        url: url,
        success: false,
        responseTime: responseTime,
        error: error instanceof Error ? error.message : '未知错误'
      };
    }
  }
  
  // 测试所有可用的API地址
  async testAllApiUrls(): Promise<NetworkTestResult[]> {
    const apiConfig = ApiConfig.getInstance();
    const environments = apiConfig.getAllEnvironments();
    const results: NetworkTestResult[] = [];
    
    console.info('[NetworkTest] 开始测试所有API地址...');
    
    for (const env of environments) {
      const result = await this.testConnection(env.url);
      results.push(result);
      console.info(`[NetworkTest] ${env.name}: ${result.success ? '成功' : '失败'} (${result.responseTime}ms)`);
    }
    
    return results;
  }
  
  // 自动选择最佳API地址
  async selectBestApiUrl(): Promise<string | null> {
    const results = await this.testAllApiUrls();
    
    // 找到第一个成功的连接
    const successfulResult = results.find(result => result.success);
    
    if (successfulResult) {
      console.info(`[NetworkTest] 选择最佳API地址: ${successfulResult.url}`);
      ApiService.getInstance().setBaseUrl(successfulResult.url);
      return successfulResult.url;
    } else {
      console.warn('[NetworkTest] 没有找到可用的API地址');
      return null;
    }
  }
  
  // 诊断网络问题
  async diagnoseNetworkIssue(): Promise<string> {
    const results = await this.testAllApiUrls();
    const apiConfig = ApiConfig.getInstance();
    
    let diagnosis = '网络连接诊断报告：\n\n';
    
    // 检查每个环境的连接状态
    results.forEach(result => {
      const env = apiConfig.getAllEnvironments().find(e => e.url === result.url);
      diagnosis += `${env?.name || '未知环境'}:\n`;
      diagnosis += `  地址: ${result.url}\n`;
      diagnosis += `  状态: ${result.success ? '✅ 可连接' : '❌ 连接失败'}\n`;
      diagnosis += `  响应时间: ${result.responseTime}ms\n`;
      
      if (result.error) {
        diagnosis += `  错误信息: ${result.error}\n`;
      }
      
      if (result.statusCode) {
        diagnosis += `  状态码: ${result.statusCode}\n`;
      }
      
      diagnosis += '\n';
    });
    
    // 提供解决建议
    diagnosis += '解决建议：\n';
    
    const hasAnySuccess = results.some(r => r.success);
    
    if (!hasAnySuccess) {
      diagnosis += '📋 所有连接都失败，请检查：\n';
      diagnosis += '  1. 后端服务是否已启动 (mvn spring-boot:run)\n';
      diagnosis += '  2. 端口8880是否被占用或被防火墙阻挡\n';
      diagnosis += '  3. 如果使用真机，请确保手机和电脑在同一网络\n';
      diagnosis += '  4. 如果使用模拟器，10.0.2.2应该指向宿主机\n';
    } else {
      const successfulUrl = results.find(r => r.success)?.url;
      diagnosis += `✅ 建议使用: ${successfulUrl}\n`;
      diagnosis += '   此地址连接正常，已自动设置为当前API地址。\n';
    }
    
    return diagnosis;
  }
  
  // 生成网络配置帮助信息
  generateNetworkHelp(): string {
    return `
🌐 网络配置帮助

📱 模拟器环境:
   使用地址: http://10.0.2.2:8880/api
   说明: 10.0.2.2 是模拟器访问宿主机的特殊IP地址

📲 真机测试:
   使用地址: http://[你的电脑IP]:8880/api
   说明: 需要将电脑IP替换为实际的局域网IP地址
   查看电脑IP: ipconfig (Windows) 或 ifconfig (Mac/Linux)

🖥️ 本地开发:
   使用地址: http://localhost:8880/api
   说明: 仅在电脑本地浏览器测试时使用

🌍 生产环境:
   使用地址: https://your-domain.com/api
   说明: 部署到云服务器后的正式地址

🔧 常见问题解决:
   1. 连接被拒绝 → 检查后端服务是否启动
   2. 超时错误 → 检查网络连接和防火墙设置
   3. 真机无法连接 → 确保手机和电脑在同一WiFi网络
   4. 模拟器连接失败 → 尝试重启模拟器和开发工具

💡 提示: 可以在应用设置中手动切换API地址进行测试
`;
  }
}

























