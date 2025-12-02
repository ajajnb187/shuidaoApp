// 环境配置接口
interface EnvironmentConfig {
  SIMULATOR: string;
  DEVELOPMENT: string;
  PRODUCTION: string;
  LOCAL: string;
}

// 环境选项接口
export interface EnvironmentOption {
  name: string;
  url: string;
}

// API配置管理
export class ApiConfig {
  private static instance: ApiConfig;
  
  // 环境配置
  public static readonly ENVIRONMENTS: EnvironmentConfig = {
    // 模拟器环境 - 使用 10.0.2.2 访问宿主机
    SIMULATOR: 'http://10.0.2.2:8084/api',
    // 真机开发环境（腾讯云服务器）
    DEVELOPMENT: 'http://119.91.136.214:8084/api',
    // 生产环境
    PRODUCTION: 'http://119.91.136.214:8084/api',
    // 本地测试
    LOCAL: 'http://localhost:8084/api'
  };
  
  // Python 推理服务配置（端口8888）
  public static readonly PYTHON_INFERENCE: EnvironmentConfig = {
    // 模拟器环境
    SIMULATOR: 'http://10.0.2.2:8888/api/detect',
    // 真机开发环境（腾讯云服务器）
    DEVELOPMENT: 'http://119.91.136.214:8888/api/detect',
    // 生产环境
    PRODUCTION: 'http://119.91.136.214:8888/api/detect',
    // 本地测试
    LOCAL: 'http://localhost:8888/api/detect'
  };
  
  // 当前使用的API基地址
  // 默认使用模拟器环境，启动时由 EnvironmentDetector 自动检测并设置
  private currentBaseUrl: string = ApiConfig.ENVIRONMENTS.SIMULATOR;
  
  // 当前使用的Python推理服务地址
  // 默认使用模拟器环境，启动时由 EnvironmentDetector 自动检测并设置
  private currentPythonInferenceUrl: string = ApiConfig.PYTHON_INFERENCE.SIMULATOR;
  
  static getInstance(): ApiConfig {
    if (!ApiConfig.instance) {
      ApiConfig.instance = new ApiConfig();
    }
    return ApiConfig.instance;
  }
  
  // 获取当前API基地址
  getBaseUrl(): string {
    return this.currentBaseUrl;
  }
  
  // 设置API基地址
  setBaseUrl(url: string): void {
    this.currentBaseUrl = url;
    console.info('[ApiConfig] API基地址已更新为:', url);
  }
  
  // 获取Python推理服务地址
  getPythonInferenceUrl(): string {
    return this.currentPythonInferenceUrl;
  }
  
  // 设置Python推理服务地址
  setPythonInferenceUrl(url: string): void {
    this.currentPythonInferenceUrl = url;
    console.info('[ApiConfig] Python推理服务地址已更新为:', url);
  }
  
  // 自动检测并设置最佳API地址
  async detectAndSetBestUrl(): Promise<string> {
    const urlsToTest = [
      ApiConfig.ENVIRONMENTS.SIMULATOR,
      ApiConfig.ENVIRONMENTS.LOCAL,
      ApiConfig.ENVIRONMENTS.DEVELOPMENT
    ];
    
    for (const url of urlsToTest) {
      if (await this.testConnection(url)) {
        this.setBaseUrl(url);
        return url;
      }
    }
    
    // 如果都连不上，返回默认的模拟器地址
    console.warn('[ApiConfig] 无法连接到任何API服务器，使用默认地址');
    return this.currentBaseUrl;
  }
  
  // 测试连接
  private async testConnection(baseUrl: string): Promise<boolean> {
    try {
      // 这里可以发送一个简单的健康检查请求
      // 暂时返回 false，等 ApiService 初始化后再实现
      console.info('[ApiConfig] 测试连接:', baseUrl);
      return false;
    } catch (error) {
      console.warn('[ApiConfig] 连接测试失败:', baseUrl, error);
      return false;
    }
  }
  
  // 获取所有可用的环境选项
  getAllEnvironments(): EnvironmentOption[] {
    const envOptions: EnvironmentOption[] = [
      { name: '模拟器环境', url: ApiConfig.ENVIRONMENTS.SIMULATOR },
      { name: '本地环境', url: ApiConfig.ENVIRONMENTS.LOCAL },
      { name: '开发环境', url: ApiConfig.ENVIRONMENTS.DEVELOPMENT },
      { name: '生产环境', url: ApiConfig.ENVIRONMENTS.PRODUCTION }
    ];
    return envOptions;
  }
  
  // 判断是否为开发环境
  isDevelopment(): boolean {
    return this.currentBaseUrl.includes('localhost') || 
           this.currentBaseUrl.includes('10.0.2.2') ||
           this.currentBaseUrl.includes('192.168.');
  }
  
  // 获取网络调试信息
  getDebugInfo(): string {
    return `当前API地址: ${this.currentBaseUrl}\n环境: ${this.isDevelopment() ? '开发' : '生产'}`;
  }
}
