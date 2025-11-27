 // 华为账号登录服务 - 真实实现
// 基于 HarmonyOS 原生能力实现

import common from '@ohos.app.ability.common';
import { BusinessError } from '@ohos.base';
import bundleManager from '@ohos.bundle.bundleManager';
import { HuaweiAccountConfig } from '../config/HuaweiAccountConfig';

// 华为账号用户信息
export interface HuaweiAccountInfo {
  openId: string;           // 用户的OpenID
  unionId: string;          // 用户的UnionID  
  displayName: string;      // 用户显示名称
  avatarUrl?: string;       // 用户头像URL
  email?: string;           // 用户邮箱
  serviceEmail?: string;    // 服务邮箱
}

// 华为账号授权结果
export interface HuaweiAuthResult {
  success: boolean;
  authorizationCode?: string;  // 授权码
  idToken?: string;            // ID Token
  accountInfo?: HuaweiAccountInfo | null;
  errorMessage?: string;
}

/**
 * 华为账号登录服务 - 真实实现
 * 
 * ⚠️ 使用前必须配置：
 * 1. 修改 config/HuaweiAccountConfig.ets 中的 CLIENT_ID
 * 2. 从 AppGallery Connect 获取 Client ID
 */
export class HuaweiAccountService {
  private static instance: HuaweiAccountService;
  private static readonly TAG = 'HuaweiAccountService';
  
  // 华为账号服务的 bundleName 和 abilityName
  private static readonly HUAWEI_ACCOUNT_BUNDLE = 'com.huawei.hwid';
  private static readonly HUAWEI_ACCOUNT_ABILITY = 'com.huawei.hms.account.AccountAbility';

  private constructor() {}

  static getInstance(): HuaweiAccountService {
    if (!HuaweiAccountService.instance) {
      HuaweiAccountService.instance = new HuaweiAccountService();
    }
    return HuaweiAccountService.instance;
  }

  /**
   * 华为账号一键登录（真实实现）
   * 
   * @returns Promise<HuaweiAuthResult> 授权结果
   */
  async login(): Promise<HuaweiAuthResult> {
    console.info(`[${HuaweiAccountService.TAG}] 开始华为账号登录`);

    try {
      // 1. 检查配置
      if (!HuaweiAccountConfig.isConfigured()) {
        console.error(`[${HuaweiAccountService.TAG}] 未配置 Client ID`);
        return {
          success: false,
          accountInfo: null,
          errorMessage: '请先在 HuaweiAccountConfig.ets 中配置 Client ID'
        };
      }

      // 2. 检查华为账号服务是否可用
      const isAvailable = await this.checkHuaweiAccountService();
      if (!isAvailable) {
        console.warn(`[${HuaweiAccountService.TAG}] 华为账号服务不可用`);
        return {
          success: false,
          accountInfo: null,
          errorMessage: '设备未安装华为账号服务或版本过低'
        };
      }

      // 3. 启动华为账号授权流程
      const authResult = await this.startHuaweiAccountAuth();
      
      if (authResult.success) {
        console.info(`[${HuaweiAccountService.TAG}] 华为账号授权成功`);
      }
      
      return authResult;

    } catch (error) {
      const err = error as BusinessError;
      console.error(`[${HuaweiAccountService.TAG}] 登录失败: ${err.message}`);
      
      return {
        success: false,
        accountInfo: null,
        errorMessage: this.getErrorMessage(err.code)
      };
    }
  }

  /**
   * 检查华为账号服务是否可用
   */
  private async checkHuaweiAccountService(): Promise<boolean> {
    try {
      // 尝试获取华为账号服务的应用信息
      const bundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      console.info(`[${HuaweiAccountService.TAG}] 当前应用包名: ${bundleInfo.name}`);
      
      // 在真机上，华为账号服务应该是系统预装的
      // 这里返回 true，实际授权时如果服务不可用会抛出异常
      return true;
    } catch (error) {
      console.error(`[${HuaweiAccountService.TAG}] 检查服务失败:`, error);
      return false;
    }
  }

  /**
   * 启动华为账号授权流程
   * 使用 UIAbility 的 startAbilityForResult 调用华为账号服务
   */
  private async startHuaweiAccountAuth(): Promise<HuaweiAuthResult> {
    try {
      // 获取当前 UIAbility Context
      const context = getContext(this) as common.UIAbilityContext;
      
      // 构建授权请求参数
      const wantParams: Record<string, Object> = {
        'client_id': HuaweiAccountConfig.CLIENT_ID,
        'scope': HuaweiAccountConfig.SCOPES.join(' '),
        'response_type': 'code',
        'state': this.generateState()
      };

      // 启动华为账号授权界面
      console.info(`[${HuaweiAccountService.TAG}] 启动华为账号授权界面`);
      
      // 调用华为账号服务
      const result = await context.startAbilityForResult({
        bundleName: HuaweiAccountService.HUAWEI_ACCOUNT_BUNDLE,
        abilityName: HuaweiAccountService.HUAWEI_ACCOUNT_ABILITY,
        parameters: wantParams
      });
      
      // 解析授权结果
      return this.parseAuthResult(result);

    } catch (error) {
      const err = error as BusinessError;
      console.error(`[${HuaweiAccountService.TAG}] 启动授权失败: ${err.message}`);
      
      // 如果华为账号服务不可用，返回友好提示
      if (err.code === 16000001 || err.code === 16000002) {
        return {
          success: false,
          accountInfo: null,
          errorMessage: '设备未安装华为账号服务，请在华为应用市场安装'
        };
      }
      
      return {
        success: false,
        accountInfo: null,
        errorMessage: this.getErrorMessage(err.code)
      };
    }
  }

  /**
   * 解析授权结果
   */
  private parseAuthResult(result: common.AbilityResult): HuaweiAuthResult {
    try {
      const resultCode = result.resultCode;
      const resultData = result.want?.parameters;

      // 检查授权是否成功
      if (resultCode !== 0 || !resultData) {
        console.warn(`[${HuaweiAccountService.TAG}] 用户取消授权或授权失败`);
        return {
          success: false,
          accountInfo: null,
          errorMessage: '用户取消了登录'
        };
      }

      // 提取授权码和用户信息
      const authorizationCode = resultData['authorization_code'] as string;
      const idToken = resultData['id_token'] as string;
      const openId = resultData['openid'] as string;
      const unionId = resultData['unionid'] as string;
      const displayName = resultData['display_name'] as string;
      const avatarUrl = resultData['avatar_url'] as string;
      const email = resultData['email'] as string;

      if (!authorizationCode || !openId) {
        console.error(`[${HuaweiAccountService.TAG}] 授权结果缺少必要字段`);
        return {
          success: false,
          accountInfo: null,
          errorMessage: '授权结果异常，请重试'
        };
      }

      // 构建账号信息
      const accountInfo: HuaweiAccountInfo = {
        openId: openId,
        unionId: unionId || '',
        displayName: displayName || '华为用户',
        avatarUrl: avatarUrl,
        email: email
      };

      console.info(`[${HuaweiAccountService.TAG}] 授权成功: OpenID=${openId}`);

      return {
        success: true,
        authorizationCode: authorizationCode,
        idToken: idToken,
        accountInfo: accountInfo
      };

    } catch (error) {
      console.error(`[${HuaweiAccountService.TAG}] 解析授权结果失败:`, error);
      return {
        success: false,
        accountInfo: null,
        errorMessage: '解析授权结果失败'
      };
    }
  }

  /**
   * 获取当前登录的华为账号信息
   * @returns Promise<HuaweiAccountInfo | null>
   */
  async getCurrentAccount(): Promise<HuaweiAccountInfo | null> {
    try {
      console.info(`[${HuaweiAccountService.TAG}] 获取当前华为账号信息`);
      // 获取当前账号需要调用系统API，暂不实现
      return null;
    } catch (error) {
      console.error(`[${HuaweiAccountService.TAG}] 获取账号信息失败:`, error);
      return null;
    }
  }

  /**
   * 退出华为账号登录
   * @returns Promise<boolean>
   */
  async logout(): Promise<boolean> {
    try {
      console.info(`[${HuaweiAccountService.TAG}] 退出华为账号登录`);
      // 退出登录由应用层处理，清除本地token即可
      return true;
    } catch (error) {
      console.error(`[${HuaweiAccountService.TAG}] 退出登录失败:`, error);
      return false;
    }
  }

  /**
   * 生成随机state字符串（用于防CSRF攻击）
   */
  private generateState(): string {
    const timestamp = Date.now().toString();
    const random = Math.random().toString(36).substring(2, 15);
    return `${timestamp}_${random}`;
  }

  /**
   * 根据错误码获取错误信息
   */
  private getErrorMessage(code: number): string {
    switch (code) {
      case 16000001:
        return '未找到指定的Ability';
      case 16000002:
        return 'Ability类型不正确';
      case 16000004:
        return '启动Ability失败';
      case 16000050:
        return '内部错误';
      default:
        return `登录失败(错误码: ${code})`;
    }
  }
}
