/**
 * 环境检测工具类
 * 用于自动检测当前运行环境（模拟器/真机）并配置相应的 API 地址
 */
import { ApiConfig } from '../config/ApiConfig';
import deviceInfo from '@ohos.deviceInfo';
import preferences from '@ohos.data.preferences';
import { common } from '@kit.AbilityKit';

export enum EnvironmentType {
  AUTO = 'auto',           // 自动检测
  SIMULATOR = 'simulator', // 模拟器环境
  LOCALHOST = 'localhost', // 本地环境
  DEVELOPMENT = 'development', // 开发环境（服务器）
  PRODUCTION = 'production'    // 生产环境
}

export class EnvironmentDetector {
  private static readonly PREF_NAME = 'environment_settings';
  private static readonly KEY_SELECTED_ENV = 'selected_environment';
  private static store: preferences.Preferences | null = null;

  /**
   * 初始化环境检测器
   * 在应用启动时调用，自动配置 API 地址
   */
  static async initialize(context: common.UIAbilityContext): Promise<void> {
    try {
      console.info('[EnvDetector] 🚀 开始初始化环境检测');
      
      // 初始化 Preferences 存储
      EnvironmentDetector.store = await preferences.getPreferences(context, EnvironmentDetector.PREF_NAME);
      
      // 获取用户选择的环境（如果有）
      const selectedEnv = await EnvironmentDetector.store.get(EnvironmentDetector.KEY_SELECTED_ENV, EnvironmentType.AUTO) as string;
      console.info('[EnvDetector] 📋 用户选择的环境:', selectedEnv);
      
      // 根据配置决定 API 地址
      let apiUrl: string;
      let pythonUrl: string;
      
      if (selectedEnv === EnvironmentType.AUTO) {
        // 自动检测环境
        const detectedEnv = await EnvironmentDetector.detectEnvironment();
        console.info('[EnvDetector] 🔍 自动检测到环境:', detectedEnv);
        const urls = EnvironmentDetector.getUrlsForEnvironment(detectedEnv);
        apiUrl = urls[0];
        pythonUrl = urls[1];
      } else {
        // 使用用户选择的环境
        const urls = EnvironmentDetector.getUrlsForEnvironment(selectedEnv);
        apiUrl = urls[0];
        pythonUrl = urls[1];
      }
      
      // 配置 API 地址
      ApiConfig.getInstance().setBaseUrl(apiUrl);
      ApiConfig.getInstance().setPythonInferenceUrl(pythonUrl);
      
      console.info('[EnvDetector] ✅ 环境初始化完成');
      console.info('[EnvDetector]    API地址:', apiUrl);
      console.info('[EnvDetector]    Python地址:', pythonUrl);
      
    } catch (error) {
      console.error('[EnvDetector] ❌ 环境初始化失败:', error);
      // 失败时使用默认环境（模拟器）
      ApiConfig.getInstance().setBaseUrl(ApiConfig.ENVIRONMENTS.SIMULATOR);
      ApiConfig.getInstance().setPythonInferenceUrl(ApiConfig.PYTHON_INFERENCE.SIMULATOR);
    }
  }

  /**
   * 自动检测当前运行环境
   * 返回检测到的环境类型
   */
  private static async detectEnvironment(): Promise<string> {
    try {
      // 方法1: 检查设备信息
      const deviceType = deviceInfo.deviceType;
      const model = deviceInfo.marketName || deviceInfo.productModel;
      
      console.info('[EnvDetector] 设备类型:', deviceType);
      console.info('[EnvDetector] 设备型号:', model);
      
      // 模拟器的特征
      // HarmonyOS 模拟器通常包含 "emulator" 或类似标识
      const isEmulator = 
        model.toLowerCase().includes('emulator') ||
        model.toLowerCase().includes('simulator') ||
        model.toLowerCase().includes('virtual') ||
        deviceType === 'emulator';
      
      if (isEmulator) {
        console.info('[EnvDetector] ✅ 检测到模拟器环境');
        return EnvironmentType.SIMULATOR;
      }
      
      // 真机环境 - 默认使用开发服务器
      console.info('[EnvDetector] ✅ 检测到真机环境');
      return EnvironmentType.DEVELOPMENT;
      
    } catch (error) {
      console.error('[EnvDetector] ⚠️ 设备检测失败，使用模拟器作为默认环境:', error);
      return EnvironmentType.SIMULATOR;
    }
  }

  /**
   * 根据环境类型获取对应的 URL
   */
  private static getUrlsForEnvironment(envType: string): [string, string] {
    switch (envType) {
      case EnvironmentType.SIMULATOR:
        return [
          ApiConfig.ENVIRONMENTS.SIMULATOR,
          ApiConfig.PYTHON_INFERENCE.SIMULATOR
        ];
      case EnvironmentType.LOCALHOST:
        return [
          ApiConfig.ENVIRONMENTS.LOCAL,
          ApiConfig.PYTHON_INFERENCE.LOCAL
        ];
      case EnvironmentType.DEVELOPMENT:
        return [
          ApiConfig.ENVIRONMENTS.DEVELOPMENT,
          ApiConfig.PYTHON_INFERENCE.DEVELOPMENT
        ];
      case EnvironmentType.PRODUCTION:
        return [
          ApiConfig.ENVIRONMENTS.PRODUCTION,
          ApiConfig.PYTHON_INFERENCE.PRODUCTION
        ];
      default:
        // 默认返回模拟器环境
        return [
          ApiConfig.ENVIRONMENTS.SIMULATOR,
          ApiConfig.PYTHON_INFERENCE.SIMULATOR
        ];
    }
  }

  /**
   * 手动切换环境
   * 在设置页面调用
   */
  static async switchEnvironment(envType: string, context: common.UIAbilityContext): Promise<void> {
    try {
      console.info('[EnvDetector] 🔄 切换环境到:', envType);
      
      // 保存用户选择
      if (!EnvironmentDetector.store) {
        EnvironmentDetector.store = await preferences.getPreferences(context, EnvironmentDetector.PREF_NAME);
      }
      await EnvironmentDetector.store.put(EnvironmentDetector.KEY_SELECTED_ENV, envType);
      await EnvironmentDetector.store.flush();
      
      // 应用新环境
      if (envType === EnvironmentType.AUTO) {
        // 重新自动检测
        const detectedEnv = await EnvironmentDetector.detectEnvironment();
        const urls = EnvironmentDetector.getUrlsForEnvironment(detectedEnv);
        ApiConfig.getInstance().setBaseUrl(urls[0]);
        ApiConfig.getInstance().setPythonInferenceUrl(urls[1]);
      } else {
        // 使用指定环境
        const urls = EnvironmentDetector.getUrlsForEnvironment(envType);
        ApiConfig.getInstance().setBaseUrl(urls[0]);
        ApiConfig.getInstance().setPythonInferenceUrl(urls[1]);
      }
      
      console.info('[EnvDetector] ✅ 环境切换成功');
      console.info('[EnvDetector]    当前API:', ApiConfig.getInstance().getBaseUrl());
      
    } catch (error) {
      console.error('[EnvDetector] ❌ 环境切换失败:', error);
      throw new Error('环境切换失败');
    }
  }

  /**
   * 获取当前选择的环境类型
   */
  static async getCurrentEnvironment(context: common.UIAbilityContext): Promise<string> {
    try {
      if (!EnvironmentDetector.store) {
        EnvironmentDetector.store = await preferences.getPreferences(context, EnvironmentDetector.PREF_NAME);
      }
      return await EnvironmentDetector.store.get(EnvironmentDetector.KEY_SELECTED_ENV, EnvironmentType.AUTO) as string;
    } catch (error) {
      console.error('[EnvDetector] 获取当前环境失败:', error);
      return EnvironmentType.AUTO;
    }
  }

  /**
   * 获取环境显示名称
   */
  static getEnvironmentName(envType: string): string {
    switch (envType) {
      case EnvironmentType.AUTO:
        return '🔄 自动检测';
      case EnvironmentType.SIMULATOR:
        return '📱 模拟器 (10.0.2.2)';
      case EnvironmentType.LOCALHOST:
        return '💻 本地 (localhost)';
      case EnvironmentType.DEVELOPMENT:
        return '🌐 开发服务器';
      case EnvironmentType.PRODUCTION:
        return '🚀 生产服务器';
      default:
        return '未知环境';
    }
  }

  /**
   * 获取当前实际使用的 API 地址
   */
  static getCurrentApiUrl(): string {
    return ApiConfig.getInstance().getBaseUrl();
  }

  /**
   * 检测网络连接
   * 测试当前配置的 API 地址是否可访问
   */
  static async testConnection(): Promise<boolean> {
    try {
      const baseUrl = ApiConfig.getInstance().getBaseUrl();
      // 这里可以添加实际的网络测试逻辑
      // 暂时返回 true
      console.info('[EnvDetector] 测试连接:', baseUrl);
      return true;
    } catch (error) {
      console.error('[EnvDetector] 连接测试失败:', error);
      return false;
    }
  }
}
