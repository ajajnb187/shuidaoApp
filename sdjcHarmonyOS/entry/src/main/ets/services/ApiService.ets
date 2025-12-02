// API服务 - 基于HarmonyOS网络通信
import http from '@ohos.net.http';
import { rcp } from '@kit.RemoteCommunicationKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@ohos.base';
import fs from '@ohos.file.fs';
import { common } from '@kit.AbilityKit';
import { User, LoginRequest, RegisterRequest, LoginResponse, UpdateProfileRequest, ChangePasswordRequest, HuaweiAccountLoginRequest } from '../models/UserModel';
import { UserManager } from '../models/UserModel';
import { ApiConfig } from '../config/ApiConfig';
import { 
  FarmActivityInfo, 
  FarmActivityCreateRequest, 
  FarmActivityUpdateRequest, 
  FarmActivityPageResult, 
  FarmReminderInfo, 
  FarmReminderCreateRequest,
  AIRecommendResponse,
  PesticideListResponse,
  PesticideItem,
  CostCalculation
} from '../models/FarmModel';
import {
  Post,
  PostCreateRequest,
  PostUpdateRequest,
  PostPageResult,
  Topic,
  UserInteractionStats,
  Comment,
  PostGenerateResponse
} from '../models/CommunityModel';

// API响应基础类型（匹配后端ApiResponse<T>）
export interface ApiResponse<T> {
  success: boolean;
  data?: T;
  message?: string;
  code?: number;
}

// 评论创建请求接口
interface CommentCreateRequest {
  postId: number;
  content: string;
  parentId?: number;
}

// 上传图片Base64请求接口
interface UploadImageBase64Request {
  imageBase64: string;
}

// 保存检测记录请求接口
interface SaveDetectionRequest {
  detectionId: string;
  diseaseName: string;
  confidence: number;
  severity: string;
  imageUrl: string;
}

// 保存检测记录数据接口
interface SaveDetectionData {
  recordId: number;
  imageUrl: string;
  detectionId: string;
  diseaseName: string;
}

// 保存检测记录响应接口
interface SaveDetectionResult {
  success: boolean;
  message: string;
  data?: SaveDetectionData;
}

// 会话管理相关接口
interface CreateConversationRequest {
  title: string;
  type: string;
}

// 请求配置接口
interface RequestConfig {
  timeout?: number;
  maxRetries?: number;
  retryDelay?: number;
}

// API错误类型
enum ApiErrorType {
  NETWORK_ERROR = 'network_error',
  SERVER_ERROR = 'server_error',
  TIMEOUT_ERROR = 'timeout_error',
  AUTH_ERROR = 'auth_error',
  VALIDATION_ERROR = 'validation_error'
}

// API错误类
class ApiError extends Error {
  public type: ApiErrorType;
  public statusCode?: number;
  public originalError?: Error;

  constructor(message: string, type: ApiErrorType, statusCode?: number, originalError?: Error) {
    super(message);
    this.type = type;
    this.statusCode = statusCode;
    this.originalError = originalError;
  }
}

// 健康检查响应接口
interface HealthCheckResponse {
  status: string;
  timestamp: number;
}

// WebFlux流式响应数据接口
interface StreamResponseData {
  type: string;
  content: string;
}

// AI检测记录接口（适配chat-flux诊断）
export interface DetectionRecord {
  id: string;  // 字符串类型ID，如：det_20240115_002
  userId: number;
  conversationId?: string;
  imageUrl?: string;
  userQuestion?: string;
  aiDiagnosis: string;
  diseaseName?: string;
  diseaseType?: string;
  severity?: string;
  confidenceLevel?: string;
  detectTime: string;
}

// 检测统计接口
export interface DetectionStats {
  totalCount: number;
  healthyCount: number;
  diseaseCount: number;
}

// 检测历史响应接口
export interface DetectionHistoryResponse {
  records: DetectionRecord[];
  total: number;
  page: number;
  size: number;
}

// 图片上传结果接口
export interface UploadImageResult {
  imageUrl: string;
  objectName: string;
}

// API服务类 - 使用真实HTTP请求
export class ApiService {
  private static instance: ApiService;

  // 默认配置
  private defaultConfig: RequestConfig = {
    timeout: 15000,      // 15秒超时
    maxRetries: 3,       // 最多重试3次
    retryDelay: 1000     // 重试延迟1秒
  };

  // 活跃请求管理
  private activeRequests: Map<string, http.HttpRequest> = new Map();
  
  // AI推荐请求ID（用于取消）
  private aiRecommendRequestId: string | null = null;
  
  // 流式请求会话管理
  private streamingSession: rcp.Session | null = null;
  private currentStreamRequestId: string | null = null;
  private isStreamCancelled: boolean = false; // 标记流式请求是否被用户取消

  static getInstance(): ApiService {
    if (!ApiService.instance) {
      ApiService.instance = new ApiService();
    }
    return ApiService.instance;
  }

  /**
   * 通用HTTP请求方法（使用指定requestId） - 支持重试、超时、错误处理
   */
  private async httpRequestWithId<T>(
    requestId: string,
    url: string,
    method: http.RequestMethod,
    data?: Object,
    customHeaders?: Record<string, string>,
    config?: RequestConfig
  ): Promise<ApiResponse<T>> {
    // ArkTS 不支持对象展开运算符，手动合并配置
    const requestConfig: RequestConfig = {
      timeout: config?.timeout !== undefined ? config.timeout : this.defaultConfig.timeout!,
      maxRetries: config?.maxRetries !== undefined ? config.maxRetries : this.defaultConfig.maxRetries!,
      retryDelay: config?.retryDelay !== undefined ? config.retryDelay : this.defaultConfig.retryDelay!
    };
    let lastError: Error | null = null;

    for (let attempt = 0; attempt <= requestConfig.maxRetries!; attempt++) {
      try {
      const httpRequest = http.createHttp();
        this.activeRequests.set(requestId, httpRequest);

        const headers = this.buildHeaders(customHeaders);
      const options: http.HttpRequestOptions = {
        method: method,
          header: headers,
          readTimeout: requestConfig.timeout,
          connectTimeout: requestConfig.timeout,
        extraData: data ? JSON.stringify(data) : undefined
      };

        console.info(`[API] ${method} ${url} - 尝试 ${attempt + 1}/${requestConfig.maxRetries! + 1}`);

        const response = await httpRequest.request(url, options);
        this.activeRequests.delete(requestId);

        // 处理响应
          if (response.responseCode === 200) {
            try {
            const result = JSON.parse(response.result as string) as ApiResponse<T>;
            console.info(`[API] ${method} ${url} - 成功:`, result);
            return result;
          } catch (parseError) {
            console.error(`[API] ${method} ${url} - 解析错误:`, parseError);
            throw new ApiError('响应数据解析失败', ApiErrorType.SERVER_ERROR, response.responseCode, parseError as Error);
            }
          } else {
          console.error(`[API] ${method} ${url} - HTTP错误: ${response.responseCode}`);
          throw this.handleApiError(new Error(`HTTP ${response.responseCode}`), response);
        }

      } catch (error) {
        this.activeRequests.delete(requestId);
        lastError = error as Error;
        console.error(`[API] ${method} ${url} - 尝试 ${attempt + 1} 失败:`, error);

        // 如果是最后一次尝试，直接抛出错误
        if (attempt === requestConfig.maxRetries) {
          break;
        }

        // 对于某些错误类型，不进行重试
        if (error instanceof ApiError) {
          if (error.type === ApiErrorType.AUTH_ERROR || error.type === ApiErrorType.VALIDATION_ERROR) {
            throw error;
          }
        }

        // 等待后重试
        if (requestConfig.retryDelay && requestConfig.retryDelay > 0) {
          await this.sleep(requestConfig.retryDelay * (attempt + 1)); // 指数退避
        }
      }
    }

    // 所有重试都失败了
    if (lastError instanceof ApiError) {
      throw lastError;
    }
    throw this.handleApiError(lastError!, undefined);
  }

  /**
   * 通用HTTP请求方法 - 支持重试、超时、错误处理
   */
  private async httpRequest<T>(
    url: string,
    method: http.RequestMethod,
    data?: Object,
    customHeaders?: Record<string, string>,
    config?: RequestConfig
  ): Promise<ApiResponse<T>> {
    // ArkTS 不支持对象展开运算符，手动合并配置
    const requestConfig: RequestConfig = {
      timeout: config?.timeout !== undefined ? config.timeout : this.defaultConfig.timeout!,
      maxRetries: config?.maxRetries !== undefined ? config.maxRetries : this.defaultConfig.maxRetries!,
      retryDelay: config?.retryDelay !== undefined ? config.retryDelay : this.defaultConfig.retryDelay!
    };
    const requestId = this.generateRequestId();
    let lastError: Error | null = null;

    for (let attempt = 0; attempt <= requestConfig.maxRetries!; attempt++) {
      try {
      const httpRequest = http.createHttp();
        this.activeRequests.set(requestId, httpRequest);

        const headers = this.buildHeaders(customHeaders);
      const options: http.HttpRequestOptions = {
        method: method,
          header: headers,
          readTimeout: requestConfig.timeout,
          connectTimeout: requestConfig.timeout,
        extraData: data ? JSON.stringify(data) : undefined
      };

        console.info(`[API] ${method} ${url} - 尝试 ${attempt + 1}/${requestConfig.maxRetries! + 1}`);

        const response = await httpRequest.request(url, options);
        this.activeRequests.delete(requestId);

        // 处理响应
          if (response.responseCode === 200) {
            try {
            const result = JSON.parse(response.result as string) as ApiResponse<T>;
            console.info(`[API] ${method} ${url} - 成功:`, result);
            return result;
          } catch (parseError) {
            console.error(`[API] ${method} ${url} - 解析错误:`, parseError);
            throw new ApiError('响应数据解析失败', ApiErrorType.SERVER_ERROR, response.responseCode, parseError as Error);
            }
          } else {
          console.error(`[API] ${method} ${url} - HTTP错误: ${response.responseCode}`);
          throw this.handleApiError(new Error(`HTTP ${response.responseCode}`), response);
        }

      } catch (error) {
        this.activeRequests.delete(requestId);
        lastError = error as Error;
        console.error(`[API] ${method} ${url} - 尝试 ${attempt + 1} 失败:`, error);

        // 如果是最后一次尝试，直接抛出错误
        if (attempt === requestConfig.maxRetries) {
          break;
        }

        // 对于某些错误类型，不进行重试
        if (error instanceof ApiError) {
          if (error.type === ApiErrorType.AUTH_ERROR || error.type === ApiErrorType.VALIDATION_ERROR) {
            throw error;
          }
        }

        // 等待后重试
        if (requestConfig.retryDelay && requestConfig.retryDelay > 0) {
          await this.sleep(requestConfig.retryDelay * (attempt + 1)); // 指数退避
        }
      }
    }

    // 所有重试都失败了
    if (lastError instanceof ApiError) {
      throw lastError;
    } else {
      throw this.handleApiError(lastError || new Error('未知错误'));
    }
  }

  /**
   * 构建请求头
   */
  private buildHeaders(customHeaders?: Record<string, string>): Record<string, string> {
    const headers: Record<string, string> = {
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    };

    // 添加SaToken认证token
    const token = UserManager.getInstance().getToken();
    if (token) {
      headers['Authorization'] = token;
      console.info('[API] ✅ 请求头添加Authorization:', token.substring(0, 10) + '...');
    } else {
      console.info('[API] ℹ️ 未登录，不添加Token（公开接口可访问）');
    }

    // 合并自定义请求头
    if (customHeaders) {
      Object.keys(customHeaders).forEach((key: string) => {
        headers[key] = customHeaders[key];
      });
    }

    return headers;
  }


  /**
   * 错误处理
   */
  private handleApiError(error: Error, response?: http.HttpResponse): ApiError {
    if (response) {
      switch (response.responseCode) {
        case 401:
          return new ApiError('认证失败，请重新登录', ApiErrorType.AUTH_ERROR, 401, error);
        case 403:
          return new ApiError('权限不足', ApiErrorType.AUTH_ERROR, 403, error);
        case 400:
          return new ApiError('请求参数错误', ApiErrorType.VALIDATION_ERROR, 400, error);
        case 500:
          return new ApiError('服务器内部错误', ApiErrorType.SERVER_ERROR, 500, error);
        default:
          return new ApiError(`请求失败 (${response.responseCode})`, ApiErrorType.SERVER_ERROR, response.responseCode, error);
      }
    }

    // 网络相关错误
    if (error.message.includes('timeout')) {
      return new ApiError('请求超时，请重试', ApiErrorType.TIMEOUT_ERROR, undefined, error);
    } else {
      return new ApiError('网络连接失败', ApiErrorType.NETWORK_ERROR, undefined, error);
    }
  }

  /**
   * 生成请求ID
   */
  private generateRequestId(): string {
    return `req_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
  }

  /**
   * 延迟函数
   */
  private sleep(ms: number): Promise<void> {
    return new Promise<void>(resolve => setTimeout(resolve, ms));
  }

  // ===================
  // 用户相关API
  // ===================

  /**
   * 用户登录
   */
  async login(request: LoginRequest): Promise<ApiResponse<LoginResponse>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/login`;
    console.info('[API] 发起登录请求:', request.username);

    try {
      const response = await this.httpRequest<LoginResponse>(
        url,
        http.RequestMethod.POST,
        request
      );

      // 登录成功后保存用户信息和token
      if (response.success && response.data) {
        console.info('[API] ✅ 登录成功，开始保存用户数据');
        try {
          await UserManager.getInstance().setLoginData(response.data.user, response.data.token);
          console.info('[API] ✅ 用户数据和SaToken已保存到本地');
        } catch (saveError) {
          console.error('[API] ❌ 保存用户数据失败:', saveError);
        }
      }

      return response;
    } catch (error) {
      console.error('[API] 登录失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('登录请求失败');
      }
    }
  }

  /**
   * 用户注册
   */
  async register(request: RegisterRequest): Promise<ApiResponse<User>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/register`;
    console.info('[API] 发起注册请求:', request.username);

    try {
      const response = await this.httpRequest<User>(
        url,
        http.RequestMethod.POST,
        request
      );

      // 注册成功后设置用户信息（后端会自动登录）
      if (response.success && response.data) {
        console.info('[API] 注册成功，开始保存用户数据');
        try {
          await UserManager.getInstance().setCurrentUser(response.data);
          console.info('[API] 注册用户数据保存完成');
        } catch (saveError) {
          console.error('[API] 保存注册用户数据失败:', saveError);
        }
      }

      return response;
    } catch (error) {
      console.error('[API] 注册失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('注册请求失败');
      }
    }
  }

  /**
   * 华为账号登录
   */
  async huaweiAccountLogin(request: HuaweiAccountLoginRequest): Promise<ApiResponse<LoginResponse>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/huawei-login`;
    console.info('[API] 发起华为账号登录请求:', request.openId);

    try {
      const response = await this.httpRequest<LoginResponse>(
        url,
        http.RequestMethod.POST,
        request
      );

      // 登录成功后保存用户信息和token
      if (response.success && response.data) {
        console.info('[API] ✅ 华为账号登录成功，开始保存用户数据');
        try {
          await UserManager.getInstance().setLoginData(response.data.user, response.data.token);
          console.info('[API] ✅ 华为账号用户数据和Token已保存到本地');
        } catch (saveError) {
          console.error('[API] ❌ 保存华为账号用户数据失败:', saveError);
        }
      }

      return response;
    } catch (error) {
      console.error('[API] 华为账号登录失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('华为账号登录请求失败');
      }
    }
  }

  /**
   * 获取当前用户信息
   */
  async getUserInfo(): Promise<ApiResponse<User>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/info`;
    console.info('[API] 获取用户信息');

    try {
      const response = await this.httpRequest<User>(
        url,
        http.RequestMethod.GET
      );

      // 更新本地用户信息
      if (response.success && response.data) {
        console.info('[API] 获取用户信息成功，开始更新本地数据');
        try {
          await UserManager.getInstance().setCurrentUser(response.data);
          console.info('[API] 本地用户信息更新完成');
        } catch (saveError) {
          console.error('[API] 保存用户信息失败:', saveError);
        }
      }

      return response;
    } catch (error) {
      console.error('[API] 获取用户信息失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取用户信息失败');
      }
    }
  }

  /**
   * 用户登出
   */
  async logout(): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/logout`;
    console.info('[API] 发起登出请求');

    try {
      const response = await this.httpRequest<void>(
        url,
        http.RequestMethod.POST
      );

      // 清除本地用户信息
      console.info('[API] 登出成功，开始清除本地数据');
      try {
        await UserManager.getInstance().logout();
        console.info('[API] 本地用户数据清除完成');
      } catch (clearError) {
        console.error('[API] 清除本地数据失败:', clearError);
      }

      return response;
    } catch (error) {
      console.error('[API] 登出失败:', error);
      // 即使登出失败，也清除本地信息
      console.info('[API] 强制清除本地用户数据');
      try {
        await UserManager.getInstance().logout();
        console.info('[API] 强制清除完成');
      } catch (clearError) {
        console.error('[API] 强制清除失败:', clearError);
      }
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('登出请求失败');
      }
    }
  }

  /**
   * 检查登录状态
   */
  async checkLoginStatus(): Promise<ApiResponse<Object>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/status`;
    console.info('[API] 检查登录状态');

    try {
      return await this.httpRequest<Object>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 检查登录状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('检查登录状态失败');
      }
    }
  }

  /**
   * 上传用户头像（使用Base64编码）
   */
  async uploadAvatar(imageBuffer: ArrayBuffer, filename: string): Promise<ApiResponse<string>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/avatar/upload-base64`;
    console.info('[API] 上传用户头像');

    try {
      // 将 ArrayBuffer 转换为 Base64
      const uint8Array = new Uint8Array(imageBuffer);
      const base64Helper = new util.Base64Helper();
      const base64: string = base64Helper.encodeToStringSync(uint8Array);
      
      console.info('[API] 图片转Base64成功，长度:', base64.length);
      
      const token = UserManager.getInstance().getToken();
      console.info('[API] 头像上传Token:', token ? `已获取(${token.substring(0, 10)}...)` : '未获取');
      
      const httpRequest = http.createHttp();
      
      console.info('[API] 发送请求到:', url);
      console.info('[API] Base64长度:', base64.length);
      console.info('[API] Token:', token?.substring(0, 20) + '...');
      
      const response = await httpRequest.request(url, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': token
        },
        extraData: JSON.stringify({ 
          imageBase64: base64,
          filename: filename
        })
      });

      httpRequest.destroy();

      console.info('[API] 响应状态码:', response.responseCode);
      console.info('[API] 响应内容:', response.result);

      if (response.responseCode !== 200) {
        const errorMsg = `HTTP ${response.responseCode}: 头像上传失败`;
        throw new Error(errorMsg);
      }

      const apiResponse = JSON.parse(response.result as string) as ApiResponse<string>;
      console.info('[API] 头像上传API响应:', JSON.stringify(apiResponse));
      
      if (!apiResponse.success) {
        const errorMsg = `头像上传失败: ${apiResponse.message || '未知错误'}`;
        throw new Error(errorMsg);
      }
      
      return apiResponse;

    } catch (error) {
      console.error('[API] 头像上传失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        const errorMsg = '头像上传失败';
        throw new Error(errorMsg);
      }
    }
  }

  /**
   * 更新个人资料
   */
  async updateProfile(request: UpdateProfileRequest): Promise<ApiResponse<User>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/profile`;
    console.info('[API] 更新个人资料');

    try {
      return await this.httpRequest<User>(
        url,
        http.RequestMethod.PUT,
        request
      );
    } catch (error) {
      console.error('[API] 更新个人资料失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('更新个人资料失败');
      }
    }
  }

  /**
   * 修改密码
   */
  async changePassword(request: ChangePasswordRequest): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/user/password`;
    console.info('[API] 修改密码');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.PUT,
        request
      );
    } catch (error) {
      console.error('[API] 修改密码失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('修改密码失败');
      }
    }
  }

  // ===================
  // AI诊断相关API
  // ===================

  /**
   * AI病虫害诊断和防治方案（同步版本，增加超时时间）
   */
  async getDiagnosisAndTreatment(diseases: string[], detectionId: string): Promise<ApiResponse<string>> {
    const baseUrl = `${ApiConfig.getInstance().getBaseUrl()}/ai/chat`;
    console.info('[API] 发起AI诊断请求（同步版本），疾病:', diseases);

    try {
      // 构建诊断请求消息
      const diseaseList = diseases.join('、');
      const message = `检测到水稻病虫害：${diseaseList}。请提供详细的诊断分析和防治方案。检测ID：${detectionId}`;

      // 构建带查询参数的URL
      const encodedMessage = encodeURIComponent(message);
      const url = `${baseUrl}?message=${encodedMessage}`;

      const response = await this.httpRequest<string>(
        url,
        http.RequestMethod.GET,
        undefined,
        undefined,
        { timeout: 60000, maxRetries: 1 } // 60秒超时，减少重试
      );

      console.info('[API] AI诊断完成（同步）');
      return response;
    } catch (error) {
      console.error('[API] AI诊断失败（同步）:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('AI诊断服务暂不可用');
      }
    }
  }

  /**
   * AI自由聊天（用户后续提问，支持会话记忆）
   */
  async sendChatMessage(
    message: string,
    conversationId: string,
    onProgress?: (message: string) => void,
    onResult?: (result: string) => void
  ): Promise<void> {
    const baseUrl = `${ApiConfig.getInstance().getBaseUrl()}/ai/chat-flux`;
    console.info('[API] 发起AI聊天请求，消息:', message, '会话ID:', conversationId);

    try {
      // 🔥 构建统一接口的URL参数（移除isInitialDiagnosis）
      const encodedMessage = encodeURIComponent(message);
      const encodedConversationId = encodeURIComponent(conversationId);
      let url = `${baseUrl}?message=${encodedMessage}&conversationId=${encodedConversationId}`;

      console.info('[API] 开始AI聊天流式请求（记忆模式）');

      // 使用分块接收的方式模拟SSE
      await this.receiveStreamingResponse(url, onProgress, onResult);

    } catch (error) {
      console.error('[API] AI聊天流式请求异常:', error);
      
      // 提取友好的错误信息
      if (error instanceof Error) {
        // 检查是否是超时错误
        if (error.message.includes('Timeout') || error.message.includes('超时')) {
          throw new Error('网络连接超时');
        }
        throw error;
      } else {
        // 检查错误对象中的超时信息
        const errorStr = JSON.stringify(error);
        if (errorStr.includes('Timeout') || errorStr.includes('weakNetRecvTimeout')) {
          throw new Error('网络连接超时');
        }
        throw new Error('AI聊天流式请求异常');
      }
    }
  }

  /**
   * AI病虫害诊断和防治方案（WebFlux真实流式版本，支持会话管理）
   */
  async getDiagnosisAndTreatmentStream(
    diseases: string[],
    detectionId: string,
    conversationId?: string,
    onProgress?: (message: string) => void,
    onResult?: (result: string) => void
  ): Promise<void> {
    const baseUrl = `${ApiConfig.getInstance().getBaseUrl()}/ai/chat-flux`;
    console.info('[API] 发起AI诊断请求（WebFlux流式版本），疾病:', diseases, '会话ID:', conversationId);

    try {
      // 构建诊断请求消息
      const diseaseList = diseases.join('、');
      const message = `检测到水稻病虫害：${diseaseList}。请提供详细的诊断分析和防治方案。检测ID：${detectionId}`;

      // 🔥 构建统一接口的URL参数（移除isInitialDiagnosis）
      const encodedMessage = encodeURIComponent(message);
      let url = `${baseUrl}?message=${encodedMessage}`;

      // 如果提供了会话ID，添加到URL中
      if (conversationId && conversationId.trim() !== '') {
        const encodedConversationId = encodeURIComponent(conversationId);
        url += `&conversationId=${encodedConversationId}`;
      }

      console.info('[API] 开始WebFlux流式AI诊断请求（诊断模式）');

      // 使用分块接收的方式模拟SSE
      await this.receiveStreamingResponse(url, onProgress, onResult);

    } catch (error) {
      console.error('[API] WebFlux流式AI诊断异常:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('WebFlux流式AI诊断服务异常');
      }
    }
  }

  /**
   * 接收流式响应（使用rcp实现真正的流式接收）
   */
  private async receiveStreamingResponse(
    url: string,
    onProgress?: (message: string) => void,
    onResult?: (result: string) => void
  ): Promise<void> {
    try {
      const headers = this.buildHeaders();
      headers['Accept'] = 'text/event-stream';
      headers['Cache-Control'] = 'no-cache';

      console.info('[API] 🚀 使用rcp发起真正的流式请求');

      // 用于累积流式内容
      let accumulatedResult = '';
      let buffer = ''; // 存储未处理完的数据
      
      // 重置取消标志
      this.isStreamCancelled = false;

      // 创建流式接收回调
      const customHttpEventsHandler: rcp.HttpEventsHandler = {
        onDataReceive: (incomingData: ArrayBuffer) => {
          // 🔥 检查是否已被取消，如果已取消则直接返回，不再处理数据
          if (this.isStreamCancelled) {
            console.info('[API] 流式请求已取消，忽略后续数据块');
            return incomingData.byteLength;
          }
          
          const textDecoder = util.TextDecoder.create('utf-8');
          const chunk = textDecoder.decodeToString(new Uint8Array(incomingData));

          // 将新数据追加到buffer
          buffer += chunk;

          // 按行处理数据
          const lines = buffer.split('\n');
          // 保留最后一个可能不完整的行
          buffer = lines[lines.length - 1];

          // 处理完整的行
          for (let i = 0; i < lines.length - 1; i++) {
            const line = lines[i].trim();
            if (!line || !line.startsWith('data:')) {
              continue;
            }

            try {
              const jsonData = line.substring(5).trim();
              if (!jsonData) continue;

              const data: StreamResponseData = JSON.parse(jsonData) as StreamResponseData;

              switch (data.type) {
                case 'start':
                case 'progress':
                  // 实时触发进度回调
                  console.info('[API] 🔔 实时进度:', data.content);
                  if (onProgress) {
                    onProgress(data.content);
                  }
                  break;

                case 'delta':
                  // 🔥 关键：每收到delta块就立即累积并显示
                  const decodedContent = data.content
                    .replace(/\\n/g, '\n')
                    .replace(/\\r/g, '\r')
                    .replace(/\\t/g, '\t')
                    .replace(/\\"/g, '"')
                    .replace(/\\\\/g, '\\');

                  accumulatedResult += decodedContent;
                  
                  // 立即触发回调，实现真正的打字机效果
                  if (onResult) {
                    onResult(accumulatedResult);
                  }
                  
                  console.info('[API] ✨ 实时delta块，当前总长度:', accumulatedResult.length);
                  break;

                case 'complete':
                  console.info('[API] ✅ 流式响应完成:', data.content);
                  break;

                case 'error':
                  console.error('[API] ❌ 流式响应错误:', data.content);
                  if (onResult) {
                    onResult('❌ AI诊断失败: ' + data.content);
                  }
                  break;
              }

            } catch (parseError) {
              console.warn('[API] 解析SSE行失败:', line.substring(0, 50));
            }
          }

          return incomingData.byteLength;
        },

        onDataEnd: () => {
          // 检查是否已被取消
          if (this.isStreamCancelled) {
            console.info('[API] 🏁 流式数据接收结束（已被用户取消）');
          } else {
            console.info('[API] 🏁 流式数据接收完成，最终长度:', accumulatedResult.length);
          }
        }
      };

      // 配置rcp会话
      const tracingConfig: rcp.TracingConfiguration = {
        httpEventsHandler: customHttpEventsHandler
      };

      const request = new rcp.Request(url, 'GET', headers);
      const session = rcp.createSession({ 
        requestConfiguration: { tracing: tracingConfig } 
      });
      
      // 保存session以便取消
      this.streamingSession = session;
      this.currentStreamRequestId = this.generateRequestId();
      console.info('[API] 流式请求已创建，RequestID:', this.currentStreamRequestId);

      // 发起流式请求
      const response = await session.fetch(request);
      console.info('[API] rcp请求完成，状态:', response.statusCode);

      if (response.statusCode !== 200) {
        throw new Error(`WebFlux流式请求失败: ${response.statusCode}`);
      }

    } catch (error) {
      // 🔥 关键：如果是用户主动取消，不抛出错误
      if (this.isStreamCancelled) {
        console.info('[API] 流式请求被用户取消，正常退出');
        return; // 正常退出，不抛出异常
      }
      
      console.error('[API] rcp流式请求异常:', error);
      
      // 提取友好的错误信息
      if (error instanceof Error) {
        // 检查是否是超时错误
        if (error.message.includes('Timeout') || JSON.stringify(error).includes('Timeout')) {
          throw new Error('网络连接超时');
        }
        throw error;
      } else {
        // 检查错误对象中的超时信息
        const errorStr = JSON.stringify(error);
        if (errorStr.includes('Timeout') || errorStr.includes('weakNetRecvTimeout')) {
          throw new Error('网络连接超时');
        }
        throw new Error('rcp流式请求异常');
      }
    } finally {
      // 🔥 确保session被关闭
      if (this.streamingSession) {
        try {
          this.streamingSession.close();
          console.info('[API] 🧹 Finally块：Session已关闭');
        } catch (e) {
          console.warn('[API] 🧹 Finally块：Session关闭异常', e);
        }
      }
      
      // 清理session引用和取消标志
      this.streamingSession = null;
      this.currentStreamRequestId = null;
      this.isStreamCancelled = false;
    }
  }
  
  /**
   * 取消当前流式请求
   */
  cancelStreamingRequest(): boolean {
    try {
      if (this.streamingSession && this.currentStreamRequestId) {
        console.info('[API] 正在取消流式请求，RequestID:', this.currentStreamRequestId);
        // 🔥 关键：先设置取消标志
        this.isStreamCancelled = true;
        
        // 🔥 关键：调用 session.close() 真正关闭连接，触发后端onCancel
        try {
          this.streamingSession.close();
          console.info('[API] ✅ Session已关闭，连接已断开');
        } catch (closeError) {
          console.warn('[API] Session关闭异常:', closeError);
        }
        
        // 清理引用
        this.streamingSession = null;
        this.currentStreamRequestId = null;
        console.info('[API] 流式请求已取消');
        return true;
      } else {
        console.warn('[API] 没有活跃的流式请求可取消');
        return false;
      }
    } catch (error) {
      console.error('[API] 取消流式请求失败:', JSON.stringify(error));
      return false;
    }
  }

  /**
   * 解析WebFlux流式响应（支持模拟打字机效果）
   */
  private parseWebFluxStreamResponseSimulated(
    responseText: string,
    onProgress?: (message: string) => void,
    onResult?: (result: string) => void
  ): void {
    try {
      console.info('[API] 开始解析WebFlux真流式响应，数据长度:', responseText.length);

      let accumulatedResult = ''; // 累积结果
      let deltaChunks: string[] = [];
      let foundDelta = false;

      // 按行分割响应数据
      const lines = responseText.split('\n');
      console.info('[API] 分割得到行数:', lines.length);

      for (let i = 0; i < lines.length; i++) {
        const line = lines[i];

        // Spring WebFlux的SSE格式：data:{"type":"..."}（没有空格）
        if (line.startsWith('data:')) {
          const jsonData = line.substring(5).trim(); // 从第5个字符开始（跳过'data:'）
          
          // 调试日志：查看前几行数据
          if (i < 5) {
            console.info(`[API] 第${i+1}行原始: ${line.substring(0, 50)}`);
            console.info(`[API] 第${i+1}行JSON: ${jsonData.substring(0, 50)}`);
          }

          if (jsonData) {
            try {
              const data: StreamResponseData = JSON.parse(jsonData) as StreamResponseData;

              switch (data.type) {
                case 'start':
                case 'progress':
                  // 触发进度回调
                  console.info('[API] 进度消息:', data.content);
                  if (onProgress) {
                    onProgress(data.content);
                  }
                  break;

                case 'delta':
                  // 收集delta块并立即触发回调（模拟流式效果）
                  foundDelta = true;
                  // 反转义内容
                  const decodedContent = data.content
                    .replace(/\\n/g, '\n')
                    .replace(/\\r/g, '\r')
                    .replace(/\\t/g, '\t')
                    .replace(/\\"/g, '"')
                    .replace(/\\\\/g, '\\');
                  
                  deltaChunks.push(decodedContent);
                  accumulatedResult += decodedContent;
                  
                  // 🔥 关键：每收到一个delta块就立即更新显示（模拟打字机效果）
                  if (onResult && accumulatedResult.length > 0) {
                    onResult(accumulatedResult);
                  }
                  
                  if (deltaChunks.length <= 5) {
                    console.info('[API] ✅ 收到delta块', deltaChunks.length, '累积长度:', accumulatedResult.length, '内容预览:', decodedContent.substring(0, 20));
                  }
                  break;

                case 'complete':
                  console.info('[API] 流式响应完成:', data.content);
                  // 最后再触发一次确保完整显示
                  if (onResult && accumulatedResult.length > 0) {
                    onResult(accumulatedResult);
                  }
                  break;

                case 'error':
                  console.error('[API] 流式响应错误:', data.content);
                  if (onResult) {
                    onResult('❌ AI诊断失败: ' + data.content);
                  }
                  return;
              }

            } catch (parseError) {
              console.warn('[API] 解析JSON失败:', jsonData.substring(0, 100));
            }
          }
        }
      }

      // 向后兼容：如果没有delta，尝试查找result类型
      if (!foundDelta) {
        console.warn('[API] ⚠️ 未找到delta数据，尝试查找result类型');
        
        for (let i = 0; i < lines.length; i++) {
          const line = lines[i];
          if (line.startsWith('data:')) {
            const jsonData = line.substring(5).trim();
            if (jsonData) {
              try {
                const data: StreamResponseData = JSON.parse(jsonData) as StreamResponseData;
                if (data.type === 'result') {
                  accumulatedResult = data.content;
                  console.info('[API] 找到result类型数据（向后兼容模式），长度:', accumulatedResult.length);
                  if (onResult) {
                    onResult(accumulatedResult);
                  }
                  break;
                }
              } catch (parseError) {
                // 忽略解析错误
              }
            }
          }
        }
        
        if (!accumulatedResult && onResult) {
          console.error('[API] ❌ 没有找到有效结果');
          onResult('AI诊断完成，但未能获取到有效内容。');
        }
      } else {
        console.info('[API] ✅ 流式解析完成，总共', deltaChunks.length, '个delta块，最终长度:', accumulatedResult.length);
      }

    } catch (error) {
      console.error('[API] 解析WebFlux响应异常:', error);
      // 出错时也尝试触发回调
      if (onResult) {
        onResult('AI诊断服务返回了数据，但解析时出现问题。请稍后重试。');
      }
    }
  }

  /**
   * 解析WebFlux流式响应（原版本 - 调试用）
   */
  private parseWebFluxStreamResponse(
    responseText: string,
    onProgress?: (message: string) => void,
    onResult?: (result: string) => void
  ): void {
    try {
      console.info('[API] 开始解析WebFlux流式响应，原始数据长度:', responseText.length);
      console.info('[API] 原始响应数据前500字符:', responseText.substring(0, 500));

      // 按行分割响应数据
      const lines = responseText.split('\n');
      console.info('[API] 分割得到行数:', lines.length);

      let foundDataLines = 0;

      for (let i = 0; i < lines.length; i++) {
        const line = lines[i];
        console.info(`[API] 处理第${i+1}行:`, line);

        if (line.startsWith('data: ')) {
          foundDataLines++;
          const jsonData = line.substring(6).trim(); // 去掉 'data: ' 前缀
          console.info('[API] 找到data行，JSON数据:', jsonData);

          if (jsonData) {
            try {
              const data: StreamResponseData = JSON.parse(jsonData) as StreamResponseData;
              console.info('[API] 解析JSON成功:', data);

              switch (data.type) {
                case 'start':
                case 'progress':
                  console.info('[API] 触发进度回调:', data.content);
                  if (onProgress) {
                    onProgress(data.content);
                  }
                  break;
                case 'result':
                  console.info('[API] 触发结果回调，内容长度:', data.content.length);
                  if (onResult) {
                    onResult(data.content);
                  }
                  break;
                case 'complete':
                  console.info('[API] WebFlux流式诊断完成:', data.content);
                  break;
                case 'error':
                  console.error('[API] WebFlux流式诊断错误:', data.content);
                  throw new Error(data.content);
              }
            } catch (parseError) {
              console.error('[API] 解析JSON数据失败:', jsonData, parseError);
            }
          } else {
            console.warn('[API] data行为空:', line);
          }
        }
      }

      console.info('[API] 解析完成，找到', foundDataLines, '个data行');

      if (foundDataLines === 0) {
        console.warn('[API] 没有找到任何data行，可能响应格式不正确');
      }

    } catch (error) {
      console.error('[API] 解析WebFlux流式响应失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('解析WebFlux流式响应失败');
      }
    }
  }

  /**
   * 解析Server-Sent Events响应
   */
  private parseSSEResponse(
    responseText: string,
    onProgress?: (message: string) => void,
    onResult?: (result: string) => void
  ): void {
    try {
      const lines = responseText.split('\n');
      let eventType = '';
      let eventData = '';

      for (const line of lines) {
        if (line.startsWith('event:')) {
          eventType = line.substring(6).trim();
        } else if (line.startsWith('data:')) {
          eventData = line.substring(5).trim();

          // 处理不同类型的事件
          switch (eventType) {
            case 'start':
            case 'progress':
              if (onProgress) {
                onProgress(eventData);
              }
              break;
            case 'result':
              if (onResult) {
                onResult(eventData);
              }
              break;
            case 'complete':
              console.info('[API] 流式AI诊断完成:', eventData);
              break;
            case 'error':
              console.error('[API] 流式AI诊断错误:', eventData);
              throw new Error(eventData);
          }

          console.info('[API] 处理事件类型:', eventType, '事件数据:', eventData);

          // 重置
          eventType = '';
          eventData = '';
        }
      }
    } catch (error) {
      console.error('[API] 解析SSE响应失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('解析SSE响应失败');
      }
    }
  }

  // ===================
  // 农事管理相关API
  // ===================


  /**
   * 获取农事活动列表（分页）
   */
  async getFarmActivities(page: number = 1, size: number = 20): Promise<ApiResponse<FarmActivityPageResult>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities?page=${page}&size=${size}`;
    console.info('[API] 获取农事活动列表');

    try {
      return await this.httpRequest<FarmActivityPageResult>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 获取农事活动列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取农事活动列表失败');
      }
    }
  }

  /**
   * 根据日期范围获取农事活动
   */
  async getFarmActivitiesByDateRange(startDate: string, endDate: string): Promise<ApiResponse<FarmActivityInfo[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities/range?startDate=${startDate}&endDate=${endDate}`;
    console.info('[API] 根据日期范围获取农事活动');

    try {
      return await this.httpRequest<FarmActivityInfo[]>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 根据日期范围获取农事活动失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('根据日期范围获取农事活动失败');
      }
    }
  }

  /**
   * 获取即将到来的活动提醒
   * @param minutesAhead 提前多少分钟（默认5分钟）
   */
  async getUpcomingActivityReminders(minutesAhead: number = 5): Promise<ApiResponse<FarmActivityInfo[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities/upcoming-reminders?minutesAhead=${minutesAhead}`;
    console.info('[API] 获取即将到来的提醒，提前时间:', minutesAhead, '分钟');

    try {
      return await this.httpRequest<FarmActivityInfo[]>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取即将到来的提醒失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取即将到来的提醒失败');
      }
    }
  }

  /**
   * 创建农事活动
   */
  async createFarmActivity(activityInfo: FarmActivityCreateRequest): Promise<ApiResponse<FarmActivityInfo>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities`;
    console.info('[API] 创建农事活动');

    try {
      return await this.httpRequest<FarmActivityInfo>(
        url,
        http.RequestMethod.POST,
        activityInfo,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 创建农事活动失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('创建农事活动失败');
      }
    }
  }

  /**
   * 更新农事活动
   */
  async updateFarmActivity(activityId: string, activityInfo: FarmActivityUpdateRequest): Promise<ApiResponse<FarmActivityInfo>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities/${activityId}`;
    console.info('[API] 更新农事活动');

    try {
      return await this.httpRequest<FarmActivityInfo>(
        url,
        http.RequestMethod.PUT,
        activityInfo,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 更新农事活动失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('更新农事活动失败');
      }
    }
  }

  /**
   * 标记农事活动完成状态
   */
  async markFarmActivityCompleted(activityId: string, completed: boolean): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities/${activityId}/completed?completed=${completed}`;
    console.info('[API] 标记农事活动完成状态');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.PUT,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 标记农事活动完成状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('标记农事活动完成状态失败');
      }
    }
  }

  /**
   * 删除农事活动
   */
  async deleteFarmActivity(activityId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/activities/${activityId}`;
    console.info('[API] 删除农事活动');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.DELETE,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 删除农事活动失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('删除农事活动失败');
      }
    }
  }

  /**
   * 获取农事提醒列表
   */
  async getFarmReminders(): Promise<ApiResponse<FarmReminderInfo[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/reminders`;
    console.info('[API] 获取农事提醒列表');

    try {
      return await this.httpRequest<FarmReminderInfo[]>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 获取农事提醒列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取农事提醒列表失败');
      }
    }
  }

  /**
   * 获取今日农事提醒
   */
  async getTodayFarmReminders(): Promise<ApiResponse<FarmReminderInfo[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/reminders/today`;
    console.info('[API] 获取今日农事提醒');

    try {
      return await this.httpRequest<FarmReminderInfo[]>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 获取今日农事提醒失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取今日农事提醒失败');
      }
    }
  }

  /**
   * 创建农事提醒
   */
  async createFarmReminder(reminderInfo: FarmReminderCreateRequest): Promise<ApiResponse<FarmReminderInfo>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/reminders`;
    console.info('[API] 创建农事提醒');

    try {
      return await this.httpRequest<FarmReminderInfo>(
        url,
        http.RequestMethod.POST,
        reminderInfo,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 创建农事提醒失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('创建农事提醒失败');
      }
    }
  }

  /**
   * 更新农事提醒
   */
  async updateReminder(reminderId: string, reminderData: FarmReminderCreateRequest): Promise<ApiResponse<FarmReminderInfo>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/reminders/${reminderId}`;
    console.info('[API] 更新农事提醒');

    try {
      return await this.httpRequest<FarmReminderInfo>(
        url,
        http.RequestMethod.PUT,
        reminderData,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 更新农事提醒失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('更新农事提醒失败');
      }
    }
  }

  /**
   * 删除农事提醒
   */
  async deleteReminder(reminderId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/reminders/${reminderId}`;
    console.info('[API] 删除农事提醒');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.DELETE,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 删除农事提醒失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('删除农事提醒失败');
      }
    }
  }

  /**
   * 切换农事提醒启用状态
   */
  async toggleFarmReminderEnabled(reminderId: string, enabled: boolean): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/farm/reminders/${reminderId}/toggle?enabled=${enabled}`;
    console.info('[API] 切换农事提醒状态');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.PUT,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 切换农事提醒状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('切换农事提醒状态失败');
      }
    }
  }


  // ===================
  // 网络诊断
  // ===================

  /**
   * 健康检查
   */
  async checkNetworkStatus(): Promise<ApiResponse<HealthCheckResponse>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/health`;
    console.info('[API] 网络健康检查');

    try {
      return await this.httpRequest<HealthCheckResponse>(
        url,
        http.RequestMethod.GET,
        undefined,
        undefined,
        { timeout: 5000, maxRetries: 1 } // 快速检查
      );
    } catch (error) {
      console.error('[API] 网络健康检查失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('网络健康检查失败');
      }
    }
  }

  // ===================
  // 社区功能相关API
  // ===================

  /**
   * 分页查询帖子列表
   */
  async getCommunityPosts(
    page: number = 1, 
    size: number = 20, 
    type?: string, 
    keyword?: string, 
    location?: string,
    orderBy: string = 'latest'
  ): Promise<ApiResponse<PostPageResult>> {
    let url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts?page=${page}&size=${size}&orderBy=${orderBy}`;
    if (type) url += `&type=${type}`;
    if (keyword) url += `&keyword=${encodeURIComponent(keyword)}`;
    if (location) url += `&location=${encodeURIComponent(location)}`;
    
    console.info('[API] 获取社区帖子列表');

    try {
      return await this.httpRequest<PostPageResult>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 获取社区帖子列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取社区帖子列表失败');
      }
    }
  }

  /**
   * 获取用户发布的帖子列表
   */
  async getUserPosts(
    authorId: string,
    page: number = 1,
    size: number = 20
  ): Promise<ApiResponse<PostPageResult>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/users/${authorId}/posts?page=${page}&size=${size}`;
    console.info('[API] 获取用户发布的帖子列表，作者ID:', authorId);

    try {
      return await this.httpRequest<PostPageResult>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取用户帖子列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取用户帖子列表失败');
      }
    }
  }

  /**
   * 根据ID查询帖子详情
   */
  async getCommunityPostById(postId: string): Promise<ApiResponse<Post>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}`;
    console.info('[API] 获取帖子详情');

    try {
      return await this.httpRequest<Post>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 获取帖子详情失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取帖子详情失败');
      }
    }
  }

  /**
   * 逆地理编码（GPS坐标转地址）
   */
  async reverseGeocode(latitude: number, longitude: number): Promise<ApiResponse<string>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/gps/reverse-geocode?lat=${latitude}&lng=${longitude}`;
    console.info('[API] 调用逆地理编码 API');

    try {
      return await this.httpRequest<string>(
        url,
        http.RequestMethod.GET,
        undefined
      );
    } catch (error) {
      console.error('[API] 逆地理编码失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('逆地理编码失败');
      }
    }
  }

  /**
   * 🔥 将MinIO图片URL转换为后端代理URL（社区帖子图片显示）
   * 解决HarmonyOS模拟器无法直接访问MinIO签名URL的问题
   * 
   * MinIO URL格式: http://localhost:9000/rice-disease-images/xxx.jpg?签名参数
   * 代理URL格式: http://10.0.2.2:8084/api/detection/image-proxy/xxx.jpg
   */
  convertToProxyImageUrl(minioUrl: string | undefined): string | undefined {
    if (!minioUrl) return undefined;
    
    try {
      // 提取对象名（bucket后面的部分，去除签名参数）
      // 例如: http://localhost:9000/rice-disease-images/xxx.jpg?X-Amz-Algorithm=...
      // 提取: xxx.jpg
      const match = minioUrl.match(/rice-disease-images\/([^?]+)/);
      if (match && match[1]) {
        const objectName = match[1];
        // 使用后端代理接口
        const proxyUrl = `http://10.0.2.2:8084/api/detection/image-proxy/${objectName}`;
        console.info('[API] 🔄 图片URL转换 - 原始:', minioUrl);
        console.info('[API] 🔄 图片URL转换 - 代理:', proxyUrl);
        return proxyUrl;
      }
    } catch (e) {
      console.error('[API] ❌ 图片URL转换失败:', e);
    }
    
    return minioUrl; // 转换失败，返回原URL
  }

  /**
   * 🔥 将完整代理URL转换为相对路径（用于数据库存储）
   * 确保数据库存储的是相对路径格式
   * 
   * 输入格式: http://10.0.2.2:8084/api/detection/image-proxy/xxx.jpg
   * 输出格式: /api/detection/image-proxy/xxx.jpg
   */
  convertToOriginalImageUrl(proxyUrl: string | undefined): string | undefined {
    if (!proxyUrl) return undefined;
    
    try {
      // 检查是否包含代理路径
      const proxyMatch = proxyUrl.match(/\/api\/detection\/image-proxy\/(.+)$/);
      if (proxyMatch) {
        // 提取相对路径部分
        const relativePath = proxyUrl.substring(proxyUrl.indexOf('/api/detection/image-proxy/'));
        console.info('[API] 🔄 完整URL转相对路径 - 原始:', proxyUrl);
        console.info('[API] 🔄 完整URL转相对路径 - 结果:', relativePath);
        return relativePath;
      }
      
      // 检查是否已经是相对路径
      if (proxyUrl.startsWith('/api/detection/image-proxy/')) {
        console.info('[API] ✅ 已是相对路径:', proxyUrl);
        return proxyUrl;
      }
    } catch (e) {
      console.error('[API] ❌ URL转换失败:', e);
    }
    
    return proxyUrl; // 不是代理URL或转换失败，返回原URL
  }

  /**
   * AI生成帖子内容
   */
  async generatePost(diseases: string[], detectionResult: string, preferredType?: string): Promise<ApiResponse<PostGenerateResponse>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/ai/generate-post`;
    console.info('[API] 调用AI生成帖子');

    try {
      const requestData: Record<string, Object> = {
        'diseases': diseases,
        'detectionResult': detectionResult
      };
      
      if (preferredType) {
        requestData['preferredType'] = preferredType;
      }
      
      return await this.httpRequest<PostGenerateResponse>(
        url,
        http.RequestMethod.POST,
        requestData
      );
    } catch (error) {
      console.error('[API] AI生成帖子失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('AI生成帖子失败');
      }
    }
  }

  /**
   * 创建帖子
   */
  async createCommunityPost(postData: PostCreateRequest): Promise<ApiResponse<Post>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts`;
    console.info('[API] 创建社区帖子');

    try {
      return await this.httpRequest<Post>(
        url,
        http.RequestMethod.POST,
        postData,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 创建社区帖子失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('创建社区帖子失败');
      }
    }
  }

  /**
   * 更新帖子
   */
  async updateCommunityPost(postId: string, postData: PostUpdateRequest): Promise<ApiResponse<Post>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}`;
    console.info('[API] 更新社区帖子');

    try {
      return await this.httpRequest<Post>(
        url,
        http.RequestMethod.PUT,
        postData,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 更新社区帖子失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('更新社区帖子失败');
      }
    }
  }

  /**
   * 删除帖子
   */
  async deleteCommunityPost(postId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}`;
    console.info('[API] 删除社区帖子');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.DELETE
      );
    } catch (error) {
      console.error('[API] 删除社区帖子失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('删除社区帖子失败');
      }
    }
  }

  /**
   * 点赞/取消点赞帖子
   */
  async togglePostLike(postId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}/like`;
    console.info('[API] 切换帖子点赞状态');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.POST,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 切换帖子点赞状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('切换帖子点赞状态失败');
      }
    }
  }

  /**
   * 收藏/取消收藏帖子
   */
  async togglePostBookmark(postId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}/bookmark`;
    console.info('[API] 切换帖子收藏状态');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.POST,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 切换帖子收藏状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('切换帖子收藏状态失败');
      }
    }
  }

  /**
   * 获取热门帖子
   */
  async getHotPosts(days: number = 7, limit: number = 10): Promise<ApiResponse<Post[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/hot?days=${days}&limit=${limit}`;
    console.info('[API] 获取热门帖子');

    try {
      return await this.httpRequest<Post[]>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
    } catch (error) {
      console.error('[API] 获取热门帖子失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取热门帖子失败');
      }
    }
  }

  /**
   * 获取话题列表
   */
  async getCommunityTopics(): Promise<ApiResponse<Topic[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/topics`;
    console.info('[API] 获取社区话题列表');

    try {
      return await this.httpRequest<Topic[]>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取社区话题列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取社区话题列表失败');
      }
    }
  }

  /**
   * 获取热门话题
   */
  async getHotTopics(limit: number = 10): Promise<ApiResponse<Topic[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/topics/hot?limit=${limit}`;
    console.info('[API] 获取热门话题');

    try {
      return await this.httpRequest<Topic[]>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取热门话题失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取热门话题失败');
      }
    }
  }

  /**
   * 获取用户社区统计信息
   */
  async getUserCommunityStats(userId: string): Promise<ApiResponse<UserInteractionStats>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/users/${userId}/stats`;
    console.info('[API] 获取用户社区统计信息');

    try {
      return await this.httpRequest<UserInteractionStats>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取用户社区统计信息失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取用户社区统计信息失败');
      }
    }
  }

  /**
   * 更新帖子评论数
   */
  async updatePostCommentsCount(postId: string, delta: number): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}/comments?delta=${delta}`;
    console.info('[API] 更新帖子评论数');

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.PUT
      );
    } catch (error) {
      console.error('[API] 更新帖子评论数失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('更新帖子评论数失败');
      }
    }
  }

  // ===================
  // 评论相关API
  // ===================

  /**
   * 获取帖子的评论列表
   */
  async getPostComments(postId: string): Promise<ApiResponse<Comment[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}/comments`;
    console.info('[API] 获取帖子评论列表');

    try {
      return await this.httpRequest<Comment[]>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取评论列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取评论列表失败');
      }
    }
  }

  /**
   * 创建评论
   */
  async createComment(postId: number, content: string, parentId?: number): Promise<ApiResponse<Comment>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/comments`;
    console.info('[API] 创建评论');

    const data: CommentCreateRequest = {
      postId: postId,
      content: content,
      parentId: parentId
    };

    try {
      return await this.httpRequest<Comment>(url, http.RequestMethod.POST, data);
    } catch (error) {
      console.error('[API] 创建评论失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('创建评论失败');
      }
    }
  }

  /**
   * 删除评论
   */
  async deleteComment(commentId: number): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/comments/${commentId}`;
    console.info('[API] 删除评论');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.DELETE);
    } catch (error) {
      console.error('[API] 删除评论失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('删除评论失败');
      }
    }
  }

  /**
   * 点赞/取消点赞评论
   */
  async toggleCommentLike(commentId: number): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/comments/${commentId}/like`;
    console.info('[API] 切换评论点赞状态');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.POST);
    } catch (error) {
      console.error('[API] 切换评论点赞状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('切换评论点赞状态失败');
      }
    }
  }

  /**
   * 获取当前位置信息
   */
  async getCurrentLocation(gpsLocation?: string): Promise<ApiResponse<string>> {
    let url = `${ApiConfig.getInstance().getBaseUrl()}/community/location`;
    if (gpsLocation) {
      url += `?gpsLocation=${encodeURIComponent(gpsLocation)}`;
    }
    console.info('[API] 获取当前位置信息');

    try {
      return await this.httpRequest<string>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取位置信息失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取位置信息失败');
      }
    }
  }

  // ===================
  // 检测历史相关API
  // ===================

  /**
   * 获取检测历史列表
   */
  async getDetectionHistory(page: number = 1, size: number = 20): Promise<ApiResponse<DetectionHistoryResponse>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection/history?page=${page}&size=${size}`;
    console.info('[API] 获取检测历史列表');

    try {
      return await this.httpRequest<DetectionHistoryResponse>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取检测历史失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取检测历史失败');
      }
    }
  }

  /**
   * 获取检测统计信息
   */
  async getDetectionStats(): Promise<ApiResponse<DetectionStats>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection/stats`;
    console.info('[API] 获取检测统计');

    try {
      return await this.httpRequest<DetectionStats>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取检测统计失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取检测统计失败');
      }
    }
  }

  /**
   * 获取检测记录详情
   */
  async getDetectionRecordById(recordId: string): Promise<ApiResponse<DetectionRecord>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection/${recordId}`;
    console.info('[API] 获取检测记录详情:', recordId);

    try {
      return await this.httpRequest<DetectionRecord>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取检测记录详情失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取检测记录详情失败');
      }
    }
  }

  /**
   * 删除检测记录（软删除）
   */
  async deleteDetectionRecord(recordId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection-records/${recordId}`;
    console.info('[API] 删除检测记录（软删除）');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.DELETE);
    } catch (error) {
      console.error('[API] 删除检测记录失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('删除检测记录失败');
      }
    }
  }

  /**
   * 批量删除检测记录（软删除）
   */
  async batchDeleteDetectionRecords(recordIds: number[]): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection-records/batch`;
    console.info('[API] 批量删除检测记录', recordIds.length);

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.DELETE, recordIds);
    } catch (error) {
      console.error('[API] 批量删除检测记录失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('批量删除检测记录失败');
      }
    }
  }

  /**
   * 清空检测历史（软删除）
   */
  async clearDetectionHistory(): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection-records/clear`;
    console.info('[API] 清空检测历史（软删除）');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.DELETE);
    } catch (error) {
      console.error('[API] 清空检测历史失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('清空检测历史失败');
      }
    }
  }

  // ===================
  // 收藏相关API
  // ===================

  /**
   * 获取用户收藏的帖子列表
   */
  async getUserBookmarks(page: number = 1, size: number = 20): Promise<ApiResponse<PostPageResult>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/bookmarks?page=${page}&size=${size}`;
    console.info('[API] 获取用户收藏列表');

    try {
      return await this.httpRequest<PostPageResult>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取收藏列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取收藏列表失败');
      }
    }
  }

  /**
   * 收藏/取消收藏帖子
   */
  async toggleBookmark(postId: number): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/community/posts/${postId}/bookmark`;
    console.info('[API] 切换收藏状态');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.POST);
    } catch (error) {
      console.error('[API] 切换收藏状态失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('切换收藏状态失败');
      }
    }
  }

  // ===================
  // 请求管理
  // ===================

  /**
   * 取消特定请求
   */
  cancelRequest(requestId: string): void {
    const request = this.activeRequests.get(requestId);
    if (request) {
      request.destroy();
      this.activeRequests.delete(requestId);
      console.info(`[API] 已取消请求: ${requestId}`);
    }
  }

  /**
   * 取消所有活跃请求
   */
  cancelAllRequests(): void {
    this.activeRequests.forEach((request, requestId) => {
      request.destroy();
      console.info(`[API] 已取消请求: ${requestId}`);
    });
    this.activeRequests.clear();
    console.info('[API] 已取消所有活跃请求');
  }

  // ===================
  // 推理服务相关API（带降级策略）
  // ===================

  /**
   * 智能推理：优先本地，失败降级到云端
   * @param imageUri 图片URI
   * @returns 检测结果
   */
  async detectDiseaseWithFallback(imageUri: string): Promise<import('../models/DetectionModel').DetectionResult | null> {
    console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.info('🎯 智能推理（带降级策略）');
    console.info('📷 图片URI:', imageUri);

    try {
      // 1. 尝试本地推理
      console.info('🔄 步骤 1/2: 尝试本地推理...');
      try {
        // TODO: 当本地推理实现后，取消注释
        /*
        const LocalInferenceService = (await import('./LocalInferenceService')).LocalInferenceService;
        const localService = LocalInferenceService.getInstance();
        
        if (localService.isAvailable()) {
          console.info('✅ 本地模型可用，执行本地推理');
          const result = await this.detectDiseaseLocally(imageUri);
          if (result) {
            console.info('✅ 本地推理成功！');
            return result;
          }
        } else {
          console.warn('⚠️  本地模型不可用:', localService.getLoadError());
        }
        */
        
        console.info('⚠️  本地推理功能未启用（实验性功能）');
        throw new Error('本地推理未实现');
        
      } catch (localError) {
        console.warn('⚠️  本地推理失败:', localError);
        console.info('🔄 降级到云端推理...');
      }

      // 2. 降级到云端推理
      console.info('🔄 步骤 2/2: 使用云端推理');
      const result = await this.detectDiseaseWithPython(imageUri);
      
      if (result) {
        console.info('✅ 云端推理成功！');
      }
      
      return result;

    } catch (error) {
      console.error('❌ 智能推理失败（本地和云端都失败）');
      const errorMessage = error instanceof Error ? error.message : String(error);
      throw new Error(errorMessage);
    }
  }

  /**
   * 调用 Python 推理服务检测病虫害（云端推理）
   * @param imageUri 图片URI
   * @returns 检测结果
   */
  private async detectDiseaseWithPython(imageUri: string): Promise<import('../models/DetectionModel').DetectionResult | null> {
    console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.info('🌐 调用 Python 推理服务');
    console.info('📷 图片URI:', imageUri);

    try {
      // Python 推理服务地址（从 ApiConfig 获取，端口8888）
      const pythonInferenceUrl = ApiConfig.getInstance().getPythonInferenceUrl();
      
      // 处理相册 URI：需要复制到应用目录才能读取
      console.info('📂 原始 URI:', imageUri);
      
      // 1. 打开相册文件（获取 fd）
      console.info('🔓 打开相册文件...');
      const sourceFile = fs.openSync(imageUri, fs.OpenMode.READ_ONLY);
      console.info('✅ 文件打开成功，fd:', sourceFile.fd);
      
      // 2. 获取应用上下文和文件目录
      const context = getContext(this) as common.UIAbilityContext;
      const dateStr = Date.now().toString();
      const tempPath = context.filesDir + '/' + dateStr + '_temp.jpg';
      console.info('📋 临时文件路径:', tempPath);
      
      // 3. 复制文件到应用目录
      console.info('📋 开始复制文件...');
      fs.copyFileSync(sourceFile.fd, tempPath);
      fs.closeSync(sourceFile);
      console.info('✅ 文件复制完成');
      
      // 4. 读取复制后的文件
      const tempFile = fs.openSync(tempPath, fs.OpenMode.READ_ONLY);
      const fileSize = fs.statSync(tempPath).size;
      console.info('📏 文件大小:', fileSize, 'bytes');
      
      const buffer = new ArrayBuffer(fileSize);
      fs.readSync(tempFile.fd, buffer);
      fs.closeSync(tempFile);
      
      // 5. 删除临时文件
      try {
        fs.unlinkSync(tempPath);
        console.info('🗑️ 临时文件已删除');
      } catch (e) {
        console.warn('⚠️ 删除临时文件失败');
      }
      
      console.info('✅ 文件读取完成');
      
      // 转换为 base64
      const uint8Array = new Uint8Array(buffer);
      const helper = new util.Base64Helper();
      const base64: string = helper.encodeToStringSync(uint8Array);
      
      console.info('✅ 已转为 base64，长度:', base64.length);
      console.info('📤 准备发送到:', pythonInferenceUrl);
      
      // 发送 JSON 请求
      interface ImageBase64Request {
        imageBase64: string;
      }
      
      const requestBody: ImageBase64Request = {
        imageBase64: base64
      };
      
      const httpRequest = http.createHttp();
      const response = await httpRequest.request(
        pythonInferenceUrl,
        {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'application/json'
          },
          extraData: JSON.stringify(requestBody),
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 30000,
          readTimeout: 30000
        }
      );
      httpRequest.destroy();
      
      console.info('📡 HTTP 响应状态:', response.responseCode);
      
      if (response.responseCode !== 200) {
        console.error('❌ 推理服务返回错误:', response.responseCode);
        return null;
      }
      
      // 解析响应
      interface PythonDetection {
        class_id: number;
        class_name: string;
        confidence: number;
        bbox: number[];
        area: number;
        severity: string;
      }
      
      interface PythonResponse {
        success: boolean;
        detections: PythonDetection[];
        total_count: number;
        image_width: number;
        image_height: number;
        inference_time_ms: number;
        message: string;
      }
      
      const result: PythonResponse = JSON.parse(response.result as string) as PythonResponse;
      console.info('✅ 推理完成');
      
      if (result.success) {
        // 转换为 DetectionResult 格式
        const detectionResult: import('../models/DetectionModel').DetectionResult = {
          detectionId: `det_${Date.now()}`,
          timestamp: Date.now(),
          detectedDiseases: result.detections.map((det: PythonDetection): import('../models/DetectionModel').DetectedDisease => {
            return {
              name: det.class_name,
              confidence: det.confidence,
              boundingBox: {
                x: det.bbox[0],
                y: det.bbox[1],
                width: det.bbox[2] - det.bbox[0],
                height: det.bbox[3] - det.bbox[1]
              },
              severity: this.mapSeverity(det.severity)
            };
          }),
          confidence: result.detections.length > 0 ? result.detections[0].confidence : 0
        };
        
        console.info('🎉 检测到', detectionResult.detectedDiseases.length, '个病虫害');
        console.info('📤 推理结果将由前端上传到后端');
        
        return detectionResult;
      }
      
      return null;
      
    } catch (error) {
      const err = error as BusinessError;
      console.error('❌ 云端推理失败');
      console.error('错误码:', err.code);
      console.error('错误信息:', err.message);
      console.error('完整错误:', JSON.stringify(error));
      return null;
    }
  }


  /**
   * 映射严重程度
   */
  private mapSeverity(severity: string): 'low' | 'medium' | 'high' {
    if (severity === '轻度') {
      return 'low';
    } else if (severity === '中度') {
      return 'medium';
    } else {
      return 'high';
    }
  }

  // =================== 农药推荐相关API ===================

  /**
   * AI智能推荐农药
   * @param diseaseOrPest 病虫害名称
   * @param fieldArea 田地面积（亩）
   * @param budget 预算（元），可选
   */
  /**
   * 取消AI推荐请求
   */
  cancelAIRecommend(): void {
    if (this.aiRecommendRequestId) {
      const httpRequest = this.activeRequests.get(this.aiRecommendRequestId);
      if (httpRequest) {
        try {
          httpRequest.destroy();
          this.activeRequests.delete(this.aiRecommendRequestId);
          console.info('✅ AI推荐请求已取消');
        } catch (error) {
          console.error('❌ 取消AI推荐请求失败:', error);
        }
      }
      this.aiRecommendRequestId = null;
    }
  }

  async aiRecommendPesticides(diseaseOrPest: string, fieldArea: number, budget?: number): Promise<AIRecommendResponse> {
    let url = `${ApiConfig.getInstance().getBaseUrl()}/pesticides/ai-recommend?diseaseOrPest=${encodeURIComponent(diseaseOrPest)}&fieldArea=${fieldArea}`;
    if (budget !== undefined && budget > 0) {
      url += `&budget=${budget}`;
    }
    
    // 生成并保存请求ID用于取消
    this.aiRecommendRequestId = this.generateRequestId();
    
    try {
      console.info(`🤖 调用AI推荐农药 - 病虫害: ${diseaseOrPest}, 面积: ${fieldArea}亩, 预算: ${budget || '无限制'}`);
      
      // AI推荐需要更长的超时时间（60秒）
      const result = await this.httpRequestWithId<AIRecommendResponse>(
        this.aiRecommendRequestId,
        url,
        http.RequestMethod.POST,
        undefined,
        { 'userId': '1' },
        { timeout: 60000, maxRetries: 1 }  // 60秒超时，只重试1次
      );
      
      if (result.success && result.data) {
        console.info('✅ AI推荐成功');
        this.aiRecommendRequestId = null;
        return result.data;
      }
      
      this.aiRecommendRequestId = null;
      const errorResponse: AIRecommendResponse = { success: false, message: result.message || 'AI推荐失败' };
      return errorResponse;
      
    } catch (error) {
      console.error('❌ AI推荐农药失败:', JSON.stringify(error));
      this.aiRecommendRequestId = null;
      
      // 判断是否是用户取消
      const errorMsg = error instanceof Error ? error.message : String(error);
      if (errorMsg.includes('destroy') || errorMsg.includes('cancel')) {
        const cancelResponse: AIRecommendResponse = { success: false, message: '已取消AI分析' };
        return cancelResponse;
      }
      
      const errorResponse: AIRecommendResponse = { success: false, message: '网络错误，请重试' };
      return errorResponse;
    }
  }

  /**
   * 查询农药列表
   * @param current 当前页
   * @param size 每页大小
   * @param keyword 搜索关键词，可选
   * @param type 农药类型（分类），可选
   */
  async getPesticideList(current: number = 1, size: number = 20, keyword?: string, type?: string): Promise<ApiResponse<PesticideListResponse>> {
    let url = `${ApiConfig.getInstance().getBaseUrl()}/pesticides?current=${current}&size=${size}`;
    if (keyword) {
      url += `&keyword=${encodeURIComponent(keyword)}`;
    }
    if (type && type !== 'all') {
      url += `&type=${encodeURIComponent(type)}`;
    }
    
    try {
      console.info(`📋 查询农药列表 - 第${current}页, 关键词: ${keyword || '无'}, 类型: ${type || '全部'}`);
      
      const result = await this.httpRequest<PesticideListResponse>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
      
      return result;
      
    } catch (error) {
      console.error('❌ 查询农药列表失败:', JSON.stringify(error));
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }

  /**
   * 根据病虫害查找农药
   * @param pestName 病虫害名称
   */
  async findPesticidesByPest(pestName: string): Promise<ApiResponse<PesticideItem[]>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/pesticides/find-by-pest?pestName=${encodeURIComponent(pestName)}`;
    
    try {
      console.info(`🔍 根据病虫害查找农药: ${pestName}`);
      
      const result = await this.httpRequest<PesticideItem[]>(
        url,
        http.RequestMethod.GET,
        undefined,
        { 'userId': '1' }
      );
      
      return result;
      
    } catch (error) {
      console.error('❌ 查找农药失败:', JSON.stringify(error));
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }

  /**
   * 计算农药使用成本
   * @param pesticideId 农药ID
   * @param fieldArea 田地面积（亩）
   */
  async calculatePesticideCost(pesticideId: number, fieldArea: number): Promise<ApiResponse<CostCalculation>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/pesticides/calculate-cost?pesticideId=${pesticideId}&fieldArea=${fieldArea}`;
    
    try {
      console.info(`💰 计算农药成本 - ID: ${pesticideId}, 面积: ${fieldArea}亩`);
      
      const result = await this.httpRequest<CostCalculation>(
        url,
        http.RequestMethod.POST,
        undefined,
        { 'userId': '1' }
      );
      
      return result;
      
    } catch (error) {
      console.error('❌ 计算成本失败:', JSON.stringify(error));
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }

  // ===================
  // 会话管理API
  // ===================

  /**
   * 创建新会话
   */
  async createConversation(title: string, type: string = 'chat'): Promise<ApiResponse<Object>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/conversation/create`;
    console.info('[API] 创建会话:', title, '类型:', type);

    try {
      const requestData: CreateConversationRequest = {
        title: title,
        type: type
      };
      
      return await this.httpRequest<Object>(
        url,
        http.RequestMethod.POST,
        requestData
      );
    } catch (error) {
      console.error('[API] 创建会话失败:', error);
      throw new Error(error instanceof Error ? error.message : '创建会话失败');
    }
  }

  /**
   * 获取会话列表
   */
  async getConversationList(): Promise<ApiResponse<Array<Object>>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/conversation/list`;
    console.info('[API] 获取会话列表');

    try {
      return await this.httpRequest<Array<Object>>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取会话列表失败:', error);
      throw new Error(error instanceof Error ? error.message : '获取会话列表失败');
    }
  }

  /**
   * 获取会话详情
   */
  async getConversationDetail(conversationId: string): Promise<ApiResponse<Object>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/conversation/detail/${conversationId}`;
    console.info('[API] 获取会话详情:', conversationId);

    try {
      return await this.httpRequest<Object>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取会话详情失败:', error);
      throw new Error(error instanceof Error ? error.message : '获取会话详情失败');
    }
  }

  /**
   * 删除会话
   */
  async deleteConversation(conversationId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/conversation/delete/${conversationId}`;
    console.info('[API] 删除会话:', conversationId);

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.DELETE
      );
    } catch (error) {
      console.error('[API] 删除会话失败:', error);
      throw new Error(error instanceof Error ? error.message : '删除会话失败');
    }
  }

  /**
   * 更新会话标题
   */
  async updateConversationTitle(conversationId: string, title: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/conversation/title/${conversationId}?title=${encodeURIComponent(title)}`;
    console.info('[API] 更新会话标题:', conversationId, '->', title);

    try {
      return await this.httpRequest<void>(
        url,
        http.RequestMethod.PUT
      );
    } catch (error) {
      console.error('[API] 更新会话标题失败:', error);
      throw new Error(error instanceof Error ? error.message : '更新会话标题失败');
    }
  }

  /**
   * 保存消息到会话历史
   */
  async saveMessageToConversation(conversationId: string, messageType: string, content: string, imageUrl?: string): Promise<ApiResponse<Object>> {
    interface SaveMessageRequest {
      messageType: string;
      content: string;
      imageUrl?: string;  // 🔥 新增：图片URL（可选）
    }
    const url = `${ApiConfig.getInstance().getBaseUrl()}/conversation/message/${conversationId}`;
    console.info('[API] 保存消息到会话:', conversationId, '类型:', messageType, '图片URL:', imageUrl ? '有' : '无');

    try {
      const requestBody: SaveMessageRequest = {
        messageType: messageType,
        content: content
      };
      
      // 🔥 如果有图片URL，则添加到请求体
      if (imageUrl) {
        requestBody.imageUrl = imageUrl;
      }
      
      const response = await this.httpRequest<Object>(
        url,
        http.RequestMethod.POST,
        requestBody
      );

      console.info('[API] 保存消息成功');
      return response;
    } catch (error) {
      console.error('[API] 保存消息失败:', error);
      throw new Error(error instanceof Error ? error.message : '保存消息失败');
    }
  }

  /**
   * 🔥 保存检测记录（图片+检测结果）
   * @param imageUri 本地图片URI
   * @param detectionId 检测ID
   * @param diseaseName 检测到的病害名称
   * @param confidence 检测置信度
   * @param severity 严重程度
   * @returns 保存结果
   */
  async saveDetectionRecord(
    imageUri: string,
    detectionId: string,
    diseaseName: string,
    confidence: number,
    severity: string = '中度'
  ): Promise<SaveDetectionResult> {
    const baseUrl = `${ApiConfig.getInstance().getBaseUrl()}/detection-records/save`;
    console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.info('[API] 🔥 saveDetectionRecord 方法被调用');
    console.info('[API] 🔍 病害名称:', diseaseName);
    console.info('[API] 🔍 置信度:', confidence);
    console.info('[API] 🔍 严重程度:', severity);
    console.info('[API] 🔍 检测ID:', detectionId);
    console.info('[API] 🔍 图片URI:', imageUri);

    try {
      // 1. 参考检测接口的方式：先复制文件到临时目录，再读取
      console.info('[API] 🔍 开始处理图片文件:', imageUri);
      
      // 打开相册文件（获取fd）
      const sourceFile = fs.openSync(imageUri, fs.OpenMode.READ_ONLY);
      console.info('[API] ✅ 文件打开成功，fd:', sourceFile.fd);
      
      // 获取应用上下文和临时目录
      const context = getContext(this) as common.UIAbilityContext;
      const tempPath = context.filesDir + '/detection_' + Date.now() + '.jpg';
      console.info('[API] 📋 临时文件路径:', tempPath);
      
      // 复制文件到应用临时目录
      fs.copyFileSync(sourceFile.fd, tempPath);
      fs.closeSync(sourceFile);
      console.info('[API] ✅ 文件复制完成');
      
      // 读取临时文件
      const tempFile = fs.openSync(tempPath, fs.OpenMode.READ_ONLY);
      const fileSize = fs.statSync(tempPath).size;
      console.info('[API] 📊 文件大小:', fileSize, 'bytes');
      
      // 创建ArrayBuffer并读取完整文件
      const arrayBuffer = new ArrayBuffer(fileSize);
      const readBytes = fs.readSync(tempFile.fd, arrayBuffer);
      fs.closeSync(tempFile);
      console.info('[API] ✅ 文件读取完成，读取字节数:', readBytes);
      
      // 验证文件头
      const testBytes = new Uint8Array(arrayBuffer, 0, Math.min(10, fileSize));
      const fileHeaderHex = Array.from(testBytes).map(b => b.toString(16).padStart(2, '0').toUpperCase()).join(' ');
      console.info('[API] 🔍 文件头(前10字节):', fileHeaderHex);
      
      // 检查图片类型（仅用于日志输出，不影响上传）
      const firstByte = testBytes[0];
      const secondByte = testBytes[1];
      let imageType = 'unknown';
      if (firstByte === 0xFF && secondByte === 0xD8) {
        imageType = 'JPEG';
      } else if (firstByte === 0x89 && secondByte === 0x50) {
        imageType = 'PNG';
      } else if (firstByte === 0x47 && secondByte === 0x49) {
        imageType = 'GIF';
      }
      console.info('[API] 🔍 检测到图片类型:', imageType);
      
      // 注意：不再强制检查格式，因为：
      // 1. Python推理服务已经成功处理了图片（检测结果已出）
      // 2. 用户从相册选择的必定是有效图片
      // 3. MinIO可以接受任何格式的文件
      if (imageType === 'unknown') {
        console.warn('[API] ⚠️ 未识别的标准图片格式，但继续上传（可能是特殊编码的图片）');
      }
      
      // 转换为Base64
      const uint8Array = new Uint8Array(arrayBuffer);
      const base64Helper = new util.Base64Helper();
      const base64Content = base64Helper.encodeToStringSync(uint8Array);
      
      console.info('[API] ✅ Base64编码完成');
      console.info('   - Base64长度:', base64Content.length);
      console.info('   - Base64前20字符:', base64Content.substring(0, 20));
      
      // 删除临时文件
      try {
        fs.unlinkSync(tempPath);
        console.info('[API] 🗑️ 临时文件已删除');
      } catch (e) {
        console.warn('[API] ⚠️ 删除临时文件失败');
      }

      // 2. 使用上传接口上传图片
      console.info('[API] 开始上传图片到MinIO...');
      const uploadResult = await this.uploadDetectionImageBase64(base64Content);
      console.info('[API] 图片上传完成，结果:', uploadResult);
      
      // 3. 调用保存检测记录接口
      console.info('[API] 开始保存检测记录到数据库...');
      const httpRequest = http.createHttp();
      const requestData: SaveDetectionRequest = {
        detectionId: detectionId,
        diseaseName: diseaseName,
        confidence: confidence,
        severity: severity,
        imageUrl: uploadResult.imageUrl
      };
      console.info('[API] 保存检测记录请求数据:', requestData);
      
      const token = UserManager.getInstance().getToken();
      console.info('[API] 用户Token:', token ? `已获取(${token.substring(0, 10)}...)` : '未获取');
      console.info('[API] 请求URL:', baseUrl);
      console.info('[API] Authorization头:', token);

      const response = await httpRequest.request(baseUrl, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': token  // 直接使用token，不加Bearer前缀
        },
        extraData: JSON.stringify(requestData)
      });

      httpRequest.destroy();

      console.info('[API] 🔍 HTTP请求完成');
      console.info('[API] 保存检测记录HTTP响应码:', response.responseCode);
      console.info('[API] 保存检测记录HTTP响应体类型:', typeof response.result);
      console.info('[API] 保存检测记录HTTP响应体长度:', response.result ? response.result.toString().length : 0);
      console.info('[API] 保存检测记录HTTP响应体内容:', response.result);

      if (response.responseCode === 401) {
        console.error('[API] Token无效或已过期，尝试刷新Token...');
        
        // 尝试刷新Token（如果有刷新机制）
        try {
          // 这里可以添加Token刷新逻辑
          // await UserManager.getInstance().refreshToken();
          console.error('[API] Token刷新失败或未实现，需要重新登录');
        } catch (refreshError) {
          console.error('[API] Token刷新失败:', refreshError);
        }
        
        throw new Error('用户认证失败，Token已过期，请重新登录');
      }
      
      if (response.responseCode !== 200) {
        console.error('[API] ❌ HTTP状态码异常:', response.responseCode);
        console.error('[API] ❌ 响应内容:', response.result);
        throw new Error(`HTTP ${response.responseCode}: 保存检测记录失败 - ${response.result}`);
      }

      console.info('[API] 🔍 开始解析JSON响应...');
      try {
        const result = JSON.parse(response.result as string) as SaveDetectionResult;
        console.info('[API] ✅ JSON解析成功');
        console.info('[API] ✅ 检测记录保存结果:', result);
        console.info('[API] ✅ 结果success字段:', result.success);
        console.info('[API] ✅ 结果message字段:', result.message);
        console.info('[API] ✅ 结果data字段:', result.data);
        return result;
      } catch (parseError) {
        console.error('[API] ❌ JSON解析失败:', parseError);
        console.error('[API] ❌ 原始响应内容:', response.result);
        throw new Error(`JSON解析失败: ${parseError}`);
      }

    } catch (error) {
      console.error('[API] 保存检测记录失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('保存检测记录失败');
      }
    }
  }

  /**
   * 上传检测图片Base64到MinIO
   * @param base64Content Base64图片内容
   * @returns MinIO图片URL和对象名
   */
  async uploadDetectionImageBase64(base64Content: string): Promise<UploadImageResult> {
    const baseUrl = `${ApiConfig.getInstance().getBaseUrl()}/detection/upload-image-base64`;
    console.info('[API] 上传Base64图片到MinIO');

    try {
      const token = UserManager.getInstance().getToken();
      console.info('[API] 图片上传Token:', token ? `已获取(${token.substring(0, 10)}...)` : '未获取');
      
      const httpRequest = http.createHttp();
      const response = await httpRequest.request(baseUrl, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': token  // 直接使用token，不加Bearer前缀
        },
        extraData: JSON.stringify({ imageBase64: base64Content } as UploadImageBase64Request)
      });

      httpRequest.destroy();

      if (response.responseCode !== 200) {
        throw new Error(`HTTP ${response.responseCode}: 图片上传失败`);
      }

      const apiResponse = JSON.parse(response.result as string) as ApiResponse<Record<string, string>>;
      console.info('[API] 图片上传API响应:', apiResponse);
      
      if (!apiResponse.success || !apiResponse.data) {
        throw new Error(`图片上传失败: ${apiResponse.message || '未知错误'}`);
      }
      
      const result: UploadImageResult = {
        imageUrl: apiResponse.data['imageUrl'] || '',
        objectName: apiResponse.data['objectName'] || ''
      };
      console.info('[API] 图片上传成功，提取结果:', result);
      return result;

    } catch (error) {
      console.error('[API] 上传图片失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('上传图片失败');
      }
    }
  }

  /**
   * 上传检测图片到MinIO
   * @param imageUri 本地图片URI
   * @returns MinIO图片URL和对象名
   */
  async uploadDetectionImage(imageUri: string): Promise<UploadImageResult> {
    console.info('[API] =====开始上传检测图片=====');
    console.info('[API] 图片URI:', imageUri);

    try {
      // 1. 打开相册文件（获取fd）
      console.info('[API] 步骤1: 打开相册文件...');
      const sourceFile = fs.openSync(imageUri, fs.OpenMode.READ_ONLY);
      console.info('[API] 文件打开成功，fd:', sourceFile.fd);
      
      // 2. 复制到应用目录
      console.info('[API] 步骤2: 复制文件到应用目录...');
      const context = getContext(this) as common.UIAbilityContext;
      const tempPath = context.filesDir + '/upload_' + Date.now() + '.jpg';
      console.info('[API] 临时文件路径:', tempPath);
      
      fs.copyFileSync(sourceFile.fd, tempPath);
      fs.closeSync(sourceFile);
      console.info('[API] 文件复制完成');
      
      // 3. 读取复制后的文件
      console.info('[API] 步骤3: 读取文件为字节数组...');
      const tempFile = fs.openSync(tempPath, fs.OpenMode.READ_ONLY);
      const fileSize = fs.statSync(tempPath).size;
      console.info('[API] 图片大小:', fileSize, 'bytes');
      
      const buffer = new ArrayBuffer(fileSize);
      fs.readSync(tempFile.fd, buffer);
      fs.closeSync(tempFile);
      
      // 4. 删除临时文件
      try {
        fs.unlinkSync(tempPath);
        console.info('[API] 临时文件已删除');
      } catch (e) {
        console.warn('[API] 删除临时文件失败');
      }
      
      // 5. 转换为base64
      console.info('[API] 步骤4: 开始Base64编码...');
      const uint8Array = new Uint8Array(buffer);
      const helper = new util.Base64Helper();
      const base64: string = helper.encodeToStringSync(uint8Array);
      console.info('[API] Base64编码完成，长度:', base64.length);
      
      // 6. 发送到后端
      interface UploadRequest {
        imageBase64: string;
        fileName: string;
      }
      
      const url = `${ApiConfig.getInstance().getBaseUrl()}/detection/upload-image-base64`;
      console.info('[API] 步骤5: 发送HTTP请求...');
      console.info('[API] URL:', url);
      
      const requestBody: UploadRequest = {
        imageBase64: base64,
        fileName: 'detection_image.jpg'
      };
      
      console.info('[API] 开始上传到MinIO...');
      const response = await this.httpRequest<UploadImageResult>(
        url,
        http.RequestMethod.POST,
        requestBody
      );
      
      console.info('[API] HTTP响应:', JSON.stringify(response));
      
      if (response.success && response.data) {
        console.info('[API] 图片上传成功:', response.data);
        return response.data;
      } else {
        throw new Error(response.message || '上传失败');
      }
      
    } catch (error) {
      console.error('[API] =====上传图片异常=====');
      console.error('[API] 错误类型:', typeof error);
      console.error('[API] 错误内容:', JSON.stringify(error));
      console.error('[API] 错误消息:', error instanceof Error ? error.message : String(error));
      console.error('[API] 错误堆栈:', error instanceof Error ? error.stack : 'N/A');
      throw new Error(error instanceof Error ? error.message : '上传图片失败');
    }
  }

  /**
   * 获取最近的检测记录
   * @param limit 获取数量，默认3条
   */
  async getRecentDetections(limit: number = 3): Promise<ApiResponse<Array<Object>>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/detection-records/recent?limit=${limit}`;
    console.info('[API] 获取最近检测记录，数量:', limit);

    try {
      return await this.httpRequest<Array<Object>>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取最近检测记录失败:', error);
      throw new Error(error instanceof Error ? error.message : '获取检测记录失败');
    }
  }

  // ===================
  // 应用管理相关API
  // ===================

  /**
   * 检查应用更新
   * @param currentVersion 当前版本号
   * @param currentVersionCode 当前版本代码
   */
  async checkUpdate(currentVersion?: string, currentVersionCode?: number): Promise<ApiResponse<AppVersionInfo>> {
    let url = `${ApiConfig.getInstance().getBaseUrl()}/app/check-update`;
    
    // 添加查询参数
    const params: string[] = [];
    if (currentVersion) {
      params.push(`currentVersion=${encodeURIComponent(currentVersion)}`);
    }
    if (currentVersionCode !== undefined) {
      params.push(`currentVersionCode=${currentVersionCode}`);
    }
    if (params.length > 0) {
      url += '?' + params.join('&');
    }
    
    console.info('[API] 检查应用更新，当前版本:', currentVersion, '版本代码:', currentVersionCode);

    try {
      return await this.httpRequest<AppVersionInfo>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 检查更新失败:', error);
      throw new Error(error instanceof Error ? error.message : '检查更新失败');
    }
  }

  /**
   * 获取版本更新日志
   * @param version 版本号
   */
  async getChangeLog(version?: string): Promise<ApiResponse<string>> {
    let url = `${ApiConfig.getInstance().getBaseUrl()}/app/changelog`;
    if (version) {
      url += `?version=${encodeURIComponent(version)}`;
    }
    
    console.info('[API] 获取更新日志，版本:', version);

    try {
      return await this.httpRequest<string>(
        url,
        http.RequestMethod.GET
      );
    } catch (error) {
      console.error('[API] 获取更新日志失败:', error);
      throw new Error(error instanceof Error ? error.message : '获取更新日志失败');
    }
  }

  // =================== 治疗措施收藏相关接口 ===================

  /**
   * 添加治疗措施收藏
   */
  async addTreatmentFavorite(request: TreatmentFavoriteRequest): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/treatment-favorites`;
    console.info('[API] 添加治疗措施收藏');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.POST, request);
    } catch (error) {
      console.error('[API] 添加治疗措施收藏失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('添加治疗措施收藏失败');
      }
    }
  }

  /**
   * 删除治疗措施收藏
   */
  async deleteTreatmentFavorite(favoriteId: string): Promise<ApiResponse<void>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/treatment-favorites/${favoriteId}`;
    console.info('[API] 删除治疗措施收藏');

    try {
      return await this.httpRequest<void>(url, http.RequestMethod.DELETE);
    } catch (error) {
      console.error('[API] 删除治疗措施收藏失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('删除治疗措施收藏失败');
      }
    }
  }

  /**
   * 获取用户的治疗措施收藏列表
   */
  async getTreatmentFavorites(page: number = 1, size: number = 20): Promise<ApiResponse<TreatmentFavoritePageResult>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/treatment-favorites?page=${page}&size=${size}`;
    console.info('[API] 获取治疗措施收藏列表');

    try {
      return await this.httpRequest<TreatmentFavoritePageResult>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取治疗措施收藏列表失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取治疗措施收藏列表失败');
      }
    }
  }

  /**
   * 获取治疗措施收藏详情
   */
  async getTreatmentFavoriteDetail(favoriteId: string): Promise<ApiResponse<TreatmentFavoriteInfo>> {
    const url = `${ApiConfig.getInstance().getBaseUrl()}/treatment-favorites/${favoriteId}`;
    console.info('[API] 获取治疗措施收藏详情');

    try {
      return await this.httpRequest<TreatmentFavoriteInfo>(url, http.RequestMethod.GET);
    } catch (error) {
      console.error('[API] 获取治疗措施收藏详情失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('获取治疗措施收藏详情失败');
      }
    }
  }
}

// 应用版本信息接口
export interface AppVersionInfo {
  versionName: string;
  versionCode: number;
  needUpdate: boolean;
  forceUpdate: boolean;
  updateTitle: string;
  updateDescription: string;
  downloadUrl?: string;
  appGalleryUrl?: string;
  updateTime?: string;
  fileSize?: number;
  changeLog?: string;
}

// =================== 治疗措施收藏相关接口 ===================

// 治疗措施收藏请求接口
export interface TreatmentFavoriteRequest {
  diseaseName: string;
  fieldArea: number;
  budget?: number | null;
  pesticides: RecommendedPesticideRequest[];
  combinationAdvice?: string;
  recommendSummary?: string;
  totalCost: number;
}

// 推荐农药请求接口
export interface RecommendedPesticideRequest {
  name: string;
  type: string;
  dosage: string;
  price: number;
  totalPrice: number;
  usage: string;
  precautions: string;
  effectiveness: string;
}

// 治疗措施收藏信息接口
export interface TreatmentFavoriteInfo {
  id: string;
  diseaseName: string;
  fieldArea: number;
  budget?: number;
  pesticides: RecommendedPesticideInfo[];
  combinationAdvice?: string;
  recommendSummary?: string;
  totalCost: number;
  createTime: string;
}

// 推荐农药信息接口
export interface RecommendedPesticideInfo {
  name: string;
  type: string;
  dosage: string;
  price: number;
  totalPrice: number;
  usage: string;
  precautions: string;
  effectiveness: string;
}

// 治疗措施收藏分页结果接口
export interface TreatmentFavoritePageResult {
  favorites: TreatmentFavoriteInfo[];
  total: number;
  pages: number;
  current: number;
  size: number;
}
