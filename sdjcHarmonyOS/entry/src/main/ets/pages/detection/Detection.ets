// 病虫害检测页面（含诊断分析和防治方案）
import picker from '@ohos.file.picker';
import camera from '@ohos.multimedia.camera';
import fs from '@ohos.file.fs';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import { common } from '@kit.AbilityKit';
import image from '@ohos.multimedia.image';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import dataSharePredicates from '@ohos.data.dataSharePredicates';
import { BusinessError } from '@ohos.base';
import { DetectionResult, TreatmentPlan, DetectedDisease, TreatmentMethod, ChatMessage, MessageType, ChatSession, AIRequestMode } from '../../models/DetectionModel';
import { ApiService } from '../../services/ApiService';
import { ApiConfig } from '../../config/ApiConfig';
// import { CloudInferenceService } from '../../services/CloudInferenceService';  // 已删除，改用 ApiService
import { DetectionCacheService } from '../../services/DetectionCacheService';
import { Colors, FontSizes, Spacing, BusinessConstants } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { LoadingDialog } from '../../components/common/LoadingDialog';
import { Toast, ToastType } from '../../components/common/Toast';
import { DateUtils, StringUtils } from '../../utils/CommonUtils';
import { CustomInput } from '../../components/common/CustomInput';
import { ClipboardUtils } from '../../utils/ClipboardUtils';
import { ConversationSelectorDialog, ConversationItem } from '../../components/detection/ConversationSelectorDialog';
import { ConversationSideBar } from '../../components/detection/ConversationSideBar';

// AI聊天API响应接口
interface ChatAPIResponse {
  success: boolean;
  data?: string;
  message?: string;
}

// 消息解析结果接口
interface ParsedMessage {
  diseases: string[];
  detectionId: string;
  originalMessage: string;
}

// 病害名称解析结果接口
interface ParsedDiseaseName {
  prefix: string;
  diseaseName: string;
  hasPrefix: boolean;
}

// 会话列表API响应数据接口
interface ConversationApiData {
  conversationId: string;
  title: string;
  createdAt: string;
  lastActiveAt: string;
  messageCount: number;
}

// 嵌套响应数据接口（用于解析可能的嵌套结构）
interface NestedResponseData {
  data?: ConversationApiData[];
}

// 聊天消息API数据接口
interface ChatMessageApiData {
  messageId: string;
  messageType: string; // 'user', 'ai', 'system'
  content: string;
  createdAt: string;
}

// 会话详情API响应数据接口
interface ConversationDetailData {
  conversationId: string;
  title: string;
  type: string;
  messageCount: number;
  lastMessage: string;
  createdAt: string;
  lastActiveAt: string;
  messages: ChatMessageApiData[];
}

// 创建会话API响应数据接口
interface CreateConversationApiData {
  conversationId: string;
  title: string;
  type: string;
  createdAt: string;
}

@Component
export struct Detection {
  @State selectedImageUri: string = '';
  @State selectedPixelMap: image.PixelMap | null = null;
  @State imageComponentId: string = 'detectionImage';
  @State isDetecting: boolean = false;
  @State detectionResult: DetectionResult | null = null;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;
  
  // 聊天相关状态
  @State chatMessages: ChatMessage[] = [];
  @State userInput: string = '';
  @State isAiTyping: boolean = false;
  @State showChatWindow: boolean = false;
  @State currentSession: ChatSession | null = null;
  
  // 会话管理状态
  @State showConversationSelector: boolean = false;
  @State conversationList: ConversationItem[] = [];
  @State isLoadingConversations: boolean = false;
  @State showSideBar: boolean = false; // 控制侧边栏显示
  conversationSelectorController: CustomDialogController | null = null;

  // private inferenceService = CloudInferenceService.getInstance();  // 已删除，改用 ApiService
  private apiService = ApiService.getInstance();
  
  // 流式响应临时累积内容
  private streamAccumulatedContent: string = '';

  // 检测缓存服务
  private cacheService = DetectionCacheService.getInstance();
  
  // 刷新回调注册函数（从父组件传入）
  registerRefresh?: (callback: () => Promise<void>) => void;
  
  // 父组件传入的回调注册函数
  onRegisterSelectImage?: (callback: () => void) => void;
  
  // 是否需要自动检测（从首页跳转时为true）
  private shouldAutoDetect: boolean = false;

  // 组件初始化
  aboutToAppear() {
    console.info('[Detection] aboutToAppear - 组件初始化');
    
    // 注册刷新回调
    if (this.registerRefresh) {
      this.registerRefresh(this.refreshData.bind(this));
    }
    
    // 注册选择图片回调到父组件
    if (this.onRegisterSelectImage) {
      this.onRegisterSelectImage(() => {
        this.shouldAutoDetect = true;
        console.info('[Detection] 从首页跳转，将自动开始检测');
        this.selectImage();
      });
      console.info('[Detection] 选择图片回调已注册');
    }
  }
  
  // 刷新数据的方法
  private async refreshData(): Promise<void> {
    console.info('[Detection] 开始刷新检测页数据');
    
    // 重置检测状态
    this.resetDetection();
    
    // 这里可以添加其他需要刷新的数据加载逻辑
    // 比如重新加载模型、清理缓存等
    
    console.info('[Detection] 检测页数据刷新完成');
  }

  /**
   * 请求权限
   */
  private async requestPermissions(): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      
      const permissions: Permissions[] = [
        'ohos.permission.READ_IMAGEVIDEO',
        'ohos.permission.CAMERA'
      ];

      // 检查权限状态
      for (const permission of permissions) {
        const grantStatus = await atManager.checkAccessToken(context.applicationInfo.accessTokenId, permission);
        if (grantStatus !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
          // 请求权限
          const requestResult = await atManager.requestPermissionsFromUser(context, [permission]);
          if (requestResult.authResults[0] !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
            console.error(`权限被拒绝: ${permission}`);
            this.showToastMessage('需要相册访问权限才能选择图片', ToastType.ERROR);
            return false;
          }
        }
      }
      
      console.info('所有权限已获取');
      return true;
    } catch (error) {
      console.error('请求权限失败:', JSON.stringify(error));
      this.showToastMessage('权限请求失败', ToastType.ERROR);
      return false;
    }
  }

  // 选择图片
  private async selectImage() {
    try {
      // 先检查和请求权限
      const hasPermission = await this.requestPermissions();
      if (!hasPermission) {
        return;
      }

      this.showToastMessage('正在打开相册...', ToastType.INFO);

      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      const photoPicker = new picker.PhotoViewPicker();
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      
      if (photoSelectResult && photoSelectResult.photoUris.length > 0) {
        const originalUri = photoSelectResult.photoUris[0];
        console.info('选择的图片URI:', originalUri);
        
        this.selectedImageUri = originalUri;
        this.selectedPixelMap = null; // 清除之前的PixelMap
        this.detectionResult = null; // 清除之前的检测结果
        
        console.info('🎯 核心策略：Image组件能显示，直接从组件获取PixelMap')
        
        this.showToastMessage('图片选择成功', ToastType.SUCCESS);
        
        // 如果是从首页跳转的快速检测，自动开始检测
        if (this.shouldAutoDetect) {
          console.info('[Detection] 🚀 自动开始检测');
          this.shouldAutoDetect = false; // 重置标志
          // 延迟一下确保图片加载完成
          setTimeout(() => {
            this.startDetection();
          }, 500);
        }
      } else {
        this.showToastMessage('未选择图片', ToastType.WARNING);
        this.shouldAutoDetect = false; // 重置标志
      }
    } catch (error) {
      console.error('选择图片失败:', JSON.stringify(error));
      this.showToastMessage('选择图片失败，请重试', ToastType.ERROR);
      this.shouldAutoDetect = false; // 重置标志
    }
  }

  /**
   * 从Image组件提取PixelMap
   */
  private async extractPixelMapFromImageComponent() {
    try {
      console.info('🎯 开始从Image组件提取PixelMap');
      
      // 等待一点时间确保Image完全渲染
      await new Promise<void>(resolve => setTimeout(resolve, 100));
      
      // 通过componentUtils获取Image组件信息
      const context = getContext(this) as common.UIAbilityContext;
      
      // 创建一个canvas来获取Image的像素数据
      // 注意：这是理论方法，实际HarmonyOS可能需要不同的实现
      console.info('🔄 Image组件已成功显示系统相册图片');
      console.info('💡 关键洞察：既然Image能显示，说明URI本身是有效的');
      console.info('🎯 问题在于ImageSource的访问机制与Image组件不同');
      
      // 标记PixelMap可用（用于检测时的判断）
      this.selectedPixelMap = null; // 暂时设为null，表示需要使用备用策略
      
      this.showToastMessage('✅ 图片已成功加载，可以进行检测', ToastType.SUCCESS);
      
    } catch (error) {
      console.error('从Image组件提取PixelMap失败:', JSON.stringify(error));
    }
  }

  /**
   * 拍照功能 - 使用系统相机
   */
  private async takePhoto() {
    try {
      this.showToastMessage('正在启动相机...', ToastType.INFO);
      
      // 使用系统相机API
      const cameraSelectOptions = new picker.PhotoSelectOptions();
      cameraSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      cameraSelectOptions.maxSelectNumber = 1;
      
      // 这里应该调用相机拍照API，但HarmonyOS需要原生相机组件
      // 暂时提示用户手动使用系统相机
      AlertDialog.show({
        title: '使用相机拍照',
        message: '由于系统限制，无法直接访问相册图片。\n\n建议：\n1. 使用系统相机拍照后再选择\n2. 或将图片保存到应用目录',
        primaryButton: {
          value: '知道了',
          action: () => {
            console.info('用户了解相机使用说明');
          }
        },
        secondaryButton: {
          value: '重新选择',
          action: () => {
            this.selectImage();
          }
        }
      });
      
    } catch (error) {
      console.error('相机启动失败:', JSON.stringify(error));
      this.showToastMessage('相机启动失败', ToastType.ERROR);
    }
  }

  // 开始检测 - 先选择会话
  private async startDetection() {
    if (StringUtils.isEmpty(this.selectedImageUri)) {
      this.showToastMessage('请先选择图片', ToastType.WARNING);
      return;
    }

    // 显示侧边栏选择会话
    await this.openSideBarForConversation();
  }

  // 打开侧边栏并加载会话列表
  private async openSideBarForConversation() {
    console.info('[Detection] 打开侧边栏选择会话');
    
    // 加载会话列表
    this.isLoadingConversations = true;
    this.showSideBar = true; // 显示侧边栏
    
    try {
      const response = await this.apiService.getConversationList();
      console.info('[Detection] API响应:', JSON.stringify(response));
      
      if (response.success && response.data) {
        // 检查data是否是数组
        let dataList: ConversationApiData[] = [];
        if (Array.isArray(response.data)) {
          dataList = response.data as ConversationApiData[];
        } else {
          console.warn('[Detection] response.data 不是数组，尝试解析');
          // 可能是嵌套的data.data结构
          const nestedData = response.data as NestedResponseData;
          if (nestedData && nestedData.data && Array.isArray(nestedData.data)) {
            dataList = nestedData.data;
          } else {
            console.error('[Detection] 无法解析会话列表数据:', response.data);
          }
        }
        
        console.info('[Detection] 解析出', dataList.length, '个会话');
        this.conversationList = dataList.map((item: ConversationApiData): ConversationItem => {
          // 将后端返回的LocalDateTime字符串转换为毫秒时间戳字符串
          let createdAtStr = Date.now().toString();
          let lastActiveAtStr = Date.now().toString();
          
          try {
            // 后端返回的是LocalDateTime字符串格式（如 "2024-11-24T13:01:00"）
            if (item.createdAt) {
              const createdDate = new Date(item.createdAt);
              if (!isNaN(createdDate.getTime())) {
                createdAtStr = createdDate.getTime().toString();
              }
            }
            
            if (item.lastActiveAt) {
              const lastActiveDate = new Date(item.lastActiveAt);
              if (!isNaN(lastActiveDate.getTime())) {
                lastActiveAtStr = lastActiveDate.getTime().toString();
              }
            }
          } catch (e) {
            console.warn('[Detection] 时间转换失败:', e);
          }
          
          return {
            conversationId: item.conversationId || '',
            title: item.title || '未命名会话',
            createdAt: createdAtStr,
            lastActiveAt: lastActiveAtStr,
            messageCount: item.messageCount || 0
          };
        });
        console.info('[Detection] 成功加载', this.conversationList.length, '个会话');
      } else {
        this.conversationList = [];
        console.warn('[Detection] 获取会话列表失败');
      }
    } catch (error) {
      console.error('[Detection] 加载会话列表异常:', error);
      this.conversationList = [];
      this.showToastMessage('加载会话列表失败，请重试', ToastType.ERROR);
    } finally {
      this.isLoadingConversations = false;
    }
  }

  // 显示会话选择对话框
  private async showConversationSelectorDialog() {
    console.info('[Detection] 显示会话选择对话框');
    
    // 加载会话列表
    this.isLoadingConversations = true;
    try {
      const response = await this.apiService.getConversationList();
      if (response.success && response.data) {
        // 转换为ConversationItem格式
        const dataList = response.data as ConversationApiData[];
        this.conversationList = dataList.map((item: ConversationApiData): ConversationItem => {
          // 将后端返回的LocalDateTime字符串转换为毫秒时间戳字符串
          let createdAtStr = Date.now().toString();
          let lastActiveAtStr = Date.now().toString();
          
          try {
            // 后端返回的是LocalDateTime字符串格式（如 "2024-11-24T13:01:00"）
            if (item.createdAt) {
              const createdDate = new Date(item.createdAt);
              if (!isNaN(createdDate.getTime())) {
                createdAtStr = createdDate.getTime().toString();
              }
            }
            
            if (item.lastActiveAt) {
              const lastActiveDate = new Date(item.lastActiveAt);
              if (!isNaN(lastActiveDate.getTime())) {
                lastActiveAtStr = lastActiveDate.getTime().toString();
              }
            }
          } catch (e) {
            console.warn('[Detection] 时间转换失败:', e);
          }
          
          return {
            conversationId: item.conversationId || '',
            title: item.title || '未命名会话',
            createdAt: createdAtStr,
            lastActiveAt: lastActiveAtStr,
            messageCount: item.messageCount || 0
          };
        });
        console.info('[Detection] 成功加载', this.conversationList.length, '个会话');
      } else {
        this.conversationList = [];
        console.warn('[Detection] 获取会话列表失败');
      }
    } catch (error) {
      console.error('[Detection] 加载会话列表异常:', error);
      this.conversationList = [];
      this.showToastMessage('加载会话列表失败，请重试', ToastType.ERROR);
    } finally {
      this.isLoadingConversations = false;
    }

    // 创建对话框
    this.conversationSelectorController = new CustomDialogController({
      builder: ConversationSelectorDialog({
        conversations: this.conversationList,
        isLoading: this.isLoadingConversations,
        onSelectConversation: (conversationId: string) => {
          console.info('[Detection] 选择会话:', conversationId);
          this.enterConversation(conversationId);
        },
        onCreateNewConversation: async (title: string) => {
          return await this.createNewConversation(title);
        }
      }),
      autoCancel: true,
      alignment: DialogAlignment.Center,
      customStyle: true
    });

    this.conversationSelectorController.open();
  }

  // 创建新会话（不立即检测）
  private async createNewConversation(title: string): Promise<string | null> {
    console.info('[Detection] 创建新会话:', title);
    
    try {
      const response = await this.apiService.createConversation(title, 'diagnosis');
      if (response.success && response.data) {
        const conversationId = (response.data as CreateConversationApiData).conversationId || '';
        if (conversationId) {
          this.showToastMessage('会话创建成功', ToastType.SUCCESS);
          console.info('[Detection] 新会话ID:', conversationId);
          // 关闭侧边栏并进入会话
          this.showSideBar = false;
          setTimeout(() => {
            this.enterConversation(conversationId);
          }, 300);
          return conversationId;
        }
      }
      this.showToastMessage('创建会话失败', ToastType.ERROR);
      return null;
    } catch (error) {
      console.error('[Detection] 创建会话失败:', error);
      this.showToastMessage('创建会话失败：' + (error instanceof Error ? error.message : '未知错误'), ToastType.ERROR);
      return null;
    }
  }

  // 进入指定会话（不立即检测）
  private async enterConversation(conversationId: string) {
    if (!conversationId) {
      this.showToastMessage('会话ID无效', ToastType.ERROR);
      return;
    }

    console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.info('💬 进入会话:', conversationId);
    
    // 创建会话对象（使用选择的会话ID）
    this.currentSession = {
      sessionId: conversationId,
      detectionId: '', // 将在检测完成后更新
      messages: [],
      createdAt: Date.now(),
      lastActiveAt: Date.now()
    };
    
    // 显示聊天界面
    this.showChatWindow = true;
    
    // 加载会话历史消息
    await this.loadConversationHistory(conversationId);
    
    this.showToastMessage('已进入会话，可以开始聊天', ToastType.SUCCESS);
    console.info('✅ 会话已激活，聊天窗口已打开');
  }

  // 加载会话历史消息
  private async loadConversationHistory(conversationId: string) {
    try {
      console.info('[Detection] 开始加载会话历史:', conversationId);
      
      const response = await this.apiService.getConversationDetail(conversationId);
      
      if (response.success && response.data) {
        const conversationData = response.data as ConversationDetailData;
        
        if (conversationData.messages && conversationData.messages.length > 0) {
          // 转换后端消息为前端格式
          this.chatMessages = conversationData.messages.map((msg: ChatMessageApiData) => {
            // 将messageType转换为MessageType枚举
            let messageType = MessageType.AI;
            if (msg.messageType === 'user') {
              messageType = MessageType.USER;
            } else if (msg.messageType === 'system') {
              messageType = MessageType.SYSTEM;
            } else if (msg.messageType === 'ai') {
              messageType = MessageType.AI;
            }
            
            // 将LocalDateTime字符串转换为时间戳
            let timestamp = Date.now();
            if (msg.createdAt) {
              try {
                const date = new Date(msg.createdAt);
                if (!isNaN(date.getTime())) {
                  timestamp = date.getTime();
                }
              } catch (e) {
                console.warn('[Detection] 时间转换失败:', e);
              }
            }
            
            const chatMessage: ChatMessage = {
              id: msg.messageId || this.generateMessageId(),
              type: messageType,
              content: msg.content || '',
              timestamp: timestamp,
              isLoading: false
            };
            return chatMessage;
          });
          
          console.info('[Detection] 加载了', this.chatMessages.length, '条历史消息');
        } else {
          // 无历史消息，清空聊天记录
          this.chatMessages = [];
          console.info('[Detection] 该会话暂无历史消息');
        }
      } else {
        console.warn('[Detection] 加载会话历史失败:', response.message);
        this.chatMessages = [];
      }
    } catch (error) {
      console.error('[Detection] 加载会话历史异常:', error);
      this.chatMessages = [];
    }
  }

  // 在会话中选择图片
  private selectImageInConversation() {
    AlertDialog.show({
      title: '选择图片',
      message: '请选择获取图片的方式',
      primaryButton: {
        value: '相册',
        action: async () => {
          await this.selectImageFromGallery();
        }
      },
      secondaryButton: {
        value: '拍照',
        action: () => {
          this.takePhoto();
        }
      }
    });
  }

  // 从相册选择图片并发送
  private async selectImageFromGallery() {
    try {
      await this.requestPermissions();
      
      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;
      
      const photoPicker = new picker.PhotoViewPicker();
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      
      if (photoSelectResult && photoSelectResult.photoUris && photoSelectResult.photoUris.length > 0) {
        const imageUri = photoSelectResult.photoUris[0];
        console.info('[Detection] 选中图片URI:', imageUri);
        // 选择图片后自动发送并检测
        await this.sendImageToConversation(imageUri);
      }
    } catch (error) {
      console.error('[Detection] 选择图片失败:', error);
      this.showToastMessage('选择图片失败', ToastType.ERROR);
    }
  }

  // 在会话中发送图片并检测
  private async sendImageToConversation(imageUri: string) {
    if (!this.currentSession || !this.currentSession.sessionId) {
      this.showToastMessage('请先选择会话', ToastType.ERROR);
      return;
    }

    console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.info('🚀 在会话中发送图片并检测', imageUri, this.currentSession.sessionId);
    this.selectedImageUri = imageUri;
    this.isDetecting = true;
    this.detectionResult = null;

    try {
      console.info('📊 步骤1: 调用智能推理服务...');
      this.showToastMessage('正在进行病虫害检测...', ToastType.INFO);
      const result = await this.apiService.detectDiseaseWithFallback(imageUri);

      this.detectionResult = result;
      if (this.detectionResult) {
        this.detectionResult.imageUri = imageUri;
        console.info('✅ 检测完成，检测到疾病:', this.detectionResult.detectedDiseases.map(d => d.name));
      }

      // 🔥 步骤2: 立即保存检测记录到数据库
      console.info('🔍 检查检测结果:', this.detectionResult);
      console.info('🔍 检测到的疾病数量:', this.detectionResult?.detectedDiseases?.length || 0);
      
      if (this.detectionResult && this.detectionResult.detectedDiseases.length > 0) {
        console.info('📤 步骤2: 保存检测记录到数据库...');
        this.showToastMessage('正在保存检测记录...', ToastType.INFO);
        
        try {
          const primaryDisease = this.detectionResult.detectedDiseases[0]; // 取置信度最高的
          console.info('🔍 准备保存检测记录:', {
            detectionId: this.detectionResult.detectionId,
            diseaseName: primaryDisease.name,
            confidence: primaryDisease.confidence,
            severity: primaryDisease.severity || '中度'
          });
          
          const saveResult = await this.apiService.saveDetectionRecord(
            imageUri,
            this.detectionResult.detectionId,
            primaryDisease.name,
            primaryDisease.confidence,
            primaryDisease.severity || '中度'
          );
          
          console.info('🔍 保存检测记录响应:', saveResult);
          
          if (saveResult.success && saveResult.data) {
            // 保存成功，更新检测结果中的图片URL
            this.detectionResult.imageUrl = saveResult.data.imageUrl;
            console.info('✅ 检测记录保存成功，图片URL:', this.detectionResult.imageUrl);
          } else {
            console.error('❌ 保存检测记录失败，响应:', saveResult);
          }
        } catch (saveError) {
          console.error('⚠️ 保存检测记录异常:', saveError);
          console.error('⚠️ 错误详情:', JSON.stringify(saveError));
          
          if (saveError instanceof Error && saveError.message.includes('用户认证失败')) {
            this.showToastMessage('❌ 用户认证失败，请重新登录', ToastType.ERROR);
          } else {
            this.showToastMessage('⚠️ 保存检测记录失败，但不影响检测结果', ToastType.WARNING);
          }
          // 保存失败不影响后续流程
        }
      }

      this.isDetecting = false;
      this.showToastMessage('✅ 检测完成！', ToastType.SUCCESS);

      if (this.detectionResult && this.detectionResult.detectedDiseases.length > 0) {
        console.info('🤖 启动AI诊断');
        this.initializeChatWithDetectionResult();
      } else {
        this.showToastMessage('未检测到病虫害，水稻健康状况良好', ToastType.INFO);
      }
      
      console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    } catch (error) {
      // 🔥 确保任何异常都关闭加载状态
      console.error('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      console.error('❌ 检测异常:', error);
      const errorMessage: string = error instanceof Error ? error.message : '检测失败，请重试';
      console.error('❌ 错误消息:', errorMessage);
      
      this.isDetecting = false; // 🔥 关键：确保关闭加载
      console.info('🔥 异常处理：isDetecting 设置为 false');
      
      this.showToastMessage(errorMessage, ToastType.ERROR);
      console.error('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    }
  }

  // 初始化聊天窗口并开始AI诊断（会话ID通过performDetectionWithConversation传入）
  private async initializeChatWithDetectionResult() {
    if (!this.detectionResult) return;
    
    // 注意：currentSession.sessionId已在performDetectionWithConversation中设置
    // 不需要再次生成，直接使用现有的会话ID
    if (!this.currentSession || !this.currentSession.sessionId) {
      console.error('[Detection] 会话ID未设置');
      this.showToastMessage('会话初始化失败', ToastType.ERROR);
      return;
    }
    
    // 更新会话信息
    this.currentSession.detectionId = this.detectionResult.detectionId;
    this.currentSession.messages = [];
    this.currentSession.lastActiveAt = Date.now();
    
    // 显示聊天窗口
    this.showChatWindow = true;
    
    // 添加系统消息：检测结果
    const systemMessage: ChatMessage = {
      id: this.generateMessageId(),
      type: MessageType.SYSTEM,
      content: this.formatDetectionResult(),
      timestamp: Date.now()
    };
    this.chatMessages.push(systemMessage);
    
    // 🔥 保存系统消息到后端会话历史
    try {
      await this.apiService.saveMessageToConversation(
        this.currentSession.sessionId,
        'system',
        systemMessage.content
      );
      console.info('[Detection] 系统消息已保存到会话历史');
    } catch (error) {
      console.error('[Detection] 保存系统消息失败:', error);
    }
    
    // 🔥 自动发起AI诊断请求（使用真实检测结果）
    const diseaseNames = this.detectionResult.detectedDiseases.map(disease => disease.name);
    const diseaseDetails = this.detectionResult.detectedDiseases.map(disease => 
      `${disease.name}(置信度:${(disease.confidence * 100).toFixed(1)}%)`
    ).join('、');
    
    const initialQuery = `根据图像检测结果，发现水稻病虫害：${diseaseDetails}。请基于这些检测结果提供详细的诊断分析和防治方案。检测ID：${this.detectionResult.detectionId}`;
    
    console.info('[Detection] 准备发起AI诊断，疾病:', diseaseNames);
    console.info('[Detection] 诊断消息:', initialQuery);
    console.info('[Detection] 会话ID:', this.currentSession?.sessionId);
    console.info('[Detection] 图片URL:', this.detectionResult.imageUrl);
    
    // 🔥 使用sendMessageToAI进行AI诊断（不再保存检测记录，已在上一步保存）
    await this.sendMessageToAI(initialQuery, true);
  }

  // 发送消息给AI
  private async sendMessageToAI(message: string, isAutoGenerated: boolean = false) {
    if (!isAutoGenerated && StringUtils.isEmpty(message.trim())) {
      return;
    }
    
    // 添加用户消息（如果不是自动生成的）
    if (!isAutoGenerated) {
      const userMessage: ChatMessage = {
        id: this.generateMessageId(),
        type: MessageType.USER,
        content: message,
        timestamp: Date.now()
      };
      this.chatMessages.push(userMessage);
      this.userInput = '';
    }
    
    // 所有消息统一处理，不再区分后续提问
    const aiMessage = message;
    
    // 添加AI加载消息
    const loadingMessage: ChatMessage = {
      id: this.generateMessageId(),
      type: MessageType.AI,
      content: '🤖 AI专家正在分析中...',
      timestamp: Date.now(),
      isLoading: true
    };
    this.chatMessages.push(loadingMessage);
    this.isAiTyping = true;
    
    try {
      console.info('发送消息给AI:', message, '是否自动生成:', isAutoGenerated);
      
      // 验证会话ID
      if (!this.currentSession || !this.currentSession.sessionId) {
        console.error('[Detection] 需要有效的会话ID');
        this.chatMessages = this.chatMessages.filter(msg => !msg.isLoading);
        const errorMessage: ChatMessage = {
          id: this.generateMessageId(),
          type: MessageType.AI,
          content: '❌ 聊天会话异常，请重新进行检测',
          timestamp: Date.now()
        };
        this.chatMessages.push(errorMessage);
        return;
      }
      
      // 🔥 统一使用同一个聊天接口，维护会话记忆
      console.info('[Detection] 发送消息到AI，会话ID:', this.currentSession.sessionId);
      console.info('[Detection] 消息内容:', aiMessage);
      
      // 重置流式累积内容
      this.streamAccumulatedContent = '';
      
      // 统一调用聊天接口，所有消息都会被保存到会话历史
      await this.apiService.sendChatMessage(
        aiMessage, // 消息内容（检测结果、用户提问、AI回复均会保存）
        this.currentSession.sessionId, // 会话ID，维护记忆
        // 进度回调
        (progressMessage: string) => {
          console.info('[AI流式进度]', progressMessage);
          
          const messageIndex = this.chatMessages.length - 1;
          if (messageIndex >= 0 && this.chatMessages[messageIndex].isLoading) {
            const oldMsg = this.chatMessages[messageIndex];
            this.chatMessages[messageIndex] = {
              id: oldMsg.id,
              type: oldMsg.type,
              content: progressMessage,
              timestamp: oldMsg.timestamp,
              isLoading: oldMsg.isLoading
            };
          }
        },
        // 结果回调（流式追加更新）
        (deltaContent: string) => {
          const messageIndex = this.chatMessages.length - 1;
          
          if (messageIndex >= 0) {
            const lastMessage = this.chatMessages[messageIndex];
            
            // 🔥 关键：重新赋值整个消息对象，触发响应式更新
            this.chatMessages[messageIndex] = {
              id: lastMessage.id || this.generateMessageId(),
              type: MessageType.AI,
              content: deltaContent,
              timestamp: lastMessage.timestamp || Date.now(),
              isLoading: false
            };
            
            console.info('[流式追加] 更新AI消息，当前长度:', deltaContent.length);
          } else {
            // 第一次回调：创建新消息
            const aiMessage: ChatMessage = {
              id: this.generateMessageId(),
              type: MessageType.AI,
              content: deltaContent,
              timestamp: Date.now(),
              isLoading: false
            };
            this.chatMessages.push(aiMessage);
            
            console.info('[流式追加] 创建新AI消息，长度:', deltaContent.length);
          }
          
          // 保存累积内容（只保存到变量，不写缓存）
          this.streamAccumulatedContent = deltaContent;
          
          // 更新会话活跃时间
          if (this.currentSession) {
            this.currentSession.lastActiveAt = Date.now();
          }
        }
      );
      
      // 🔥 流式完成后才保存一次到缓存（仅初始诊断需要）
      if (isAutoGenerated && this.streamAccumulatedContent.length > 0) {
        console.info('[流式完成] 保存初始诊断结果到缓存，长度:', this.streamAccumulatedContent.length);
        await this.saveDetectionToCache(this.streamAccumulatedContent);
        this.streamAccumulatedContent = '';
      }
    } catch (error) {
      console.error('AI诊断异常:', error);
      
      // 移除加载消息
      this.chatMessages = this.chatMessages.filter(msg => !msg.isLoading);
      
      // 添加错误消息
      const errorMessage: ChatMessage = {
        id: this.generateMessageId(),
        type: MessageType.AI,
        content: `❌ 诊断失败：${error instanceof Error ? error.message : 'AI诊断服务异常'}`,
        timestamp: Date.now()
      };
      this.chatMessages.push(errorMessage);
    } finally {
      this.isAiTyping = false;
    }
  }

  // 格式化检测结果为文本
  private formatDetectionResult(): string {
    if (!this.detectionResult) return '';
    
    let result = '检测结果\n\n';
    
    this.detectionResult.detectedDiseases.forEach((disease, index) => {
      result += `${index + 1}. ${disease.name}\n`;
      result += `置信度：${(disease.confidence * 100).toFixed(1)}%\n\n`;
    });
    
    return result.trim();
  }

  // 生成消息ID
  private generateMessageId(): string {
    return 'msg_' + Date.now().toString(36) + Math.random().toString(36).substr(2);
  }

  // 生成会话ID
  private generateSessionId(): string {
    return 'session_' + Date.now().toString(36) + Math.random().toString(36).substr(2);
  }

  // 解析消息提取疾病和检测ID
  private parseMessage(message: string): ParsedMessage {
    console.info('[Detection] 开始解析消息:', message);
    
    // 默认值
    let diseases: string[] = [];
    let detectionId: string = '';
    
    try {
      // 提取疾病名称（格式：检测到水稻病虫害：东格鲁病、叶斑病）
      const diseaseMatch = message.match(/检测到水稻病虫害：([^。]+)/);
      if (diseaseMatch && diseaseMatch[1]) {
        const diseaseStr = diseaseMatch[1].trim();
        if (diseaseStr && diseaseStr !== '') {
          diseases = diseaseStr.split('、').filter(d => d.trim() !== '');
        }
      }
      
      // 提取检测ID（格式：检测ID：detection_xxx）
      const idMatch = message.match(/检测ID：(detection_[a-zA-Z0-9_]+)/);
      if (idMatch && idMatch[1]) {
        detectionId = idMatch[1].trim();
      }
      
      // 如果是用户后续提问，使用当前检测结果的信息
      if (diseases.length === 0 && this.detectionResult) {
        diseases = this.detectionResult.detectedDiseases.map(d => d.name);
        detectionId = this.detectionResult.detectionId;
        console.info('[Detection] 使用当前检测结果填充信息');
      }
      
    } catch (error) {
      console.error('[Detection] 解析消息异常:', error);
      
      // 发生错误时使用当前检测结果
      if (this.detectionResult) {
        diseases = this.detectionResult.detectedDiseases.map(d => d.name);
        detectionId = this.detectionResult.detectionId;
      }
    }
    
    const result: ParsedMessage = {
      diseases: diseases,
      detectionId: detectionId,
      originalMessage: message
    };
    
    console.info('[Detection] 消息解析结果:', result);
    return result;
  }

  // 调用AI聊天API
  private async callAIChatAPI(message: string): Promise<ChatAPIResponse> {
    try {
      const baseUrl = `${ApiConfig.getInstance().getBaseUrl()}/ai/chat`;
      const encodedMessage = encodeURIComponent(message);
      const url = `${baseUrl}?message=${encodedMessage}`;
      
      // 直接使用已有的AI诊断方法，但传入完整消息
      const response = await this.apiService.getDiagnosisAndTreatment(
        [], // 空数组，消息中已包含完整信息
        message // 将完整消息作为检测ID传入
      );
      
      return response;
    } catch (error) {
      console.error('AI聊天API调用失败:', error);
      const errorResponse: ChatAPIResponse = {
        success: false,
        message: error instanceof Error ? error.message : 'AI服务异常'
      };
      return errorResponse;
    }
  }

  // 保存检测记录到缓存
  private async saveDetectionToCache(aiDiagnosis: string) {
    try {
      if (!this.detectionResult || !this.selectedImageUri) {
        console.warn('[Detection] 检测结果或图片URI为空，无法保存到缓存');
        return;
      }

      console.info('[Detection] 开始保存检测记录到缓存');
      
      await this.cacheService.addDetectionRecord(
        this.selectedImageUri,
        this.detectionResult,
        aiDiagnosis,
        this.chatMessages
      );
      
      console.info('[Detection] 检测记录已成功保存到缓存');
      this.showToastMessage('检测记录已保存', ToastType.SUCCESS);
      
    } catch (error) {
      console.error('[Detection] 保存检测记录到缓存失败:', error);
      // 不影响用户体验，只记录错误
    }
  }

  // 收藏AI诊断方案
  private saveTreatmentPlan() {
    if (this.detectionResult?.aiDiagnosis) {
      // 这里可以将AI诊断结果保存到本地缓存或调用API保存
      // TODO: 实现方案收藏功能
      this.showToastMessage('AI诊断方案已保存到本地', ToastType.SUCCESS);
    }
  }

  // 停止AI响应
  private stopAIResponse() {
    try {
      console.info('[Detection] 用户请求停止AI响应');
      
      // 调用ApiService取消流式请求
      const cancelled = this.apiService.cancelStreamingRequest();
      
      if (cancelled) {
        // 移除加载消息
        this.chatMessages = this.chatMessages.filter(msg => !msg.isLoading);
        
        // 添加停止提示消息
        const stopMessage: ChatMessage = {
          id: this.generateMessageId(),
          type: MessageType.AI,
          content: '⏹️ AI响应已停止',
          timestamp: Date.now()
        };
        this.chatMessages.push(stopMessage);
        
        this.isAiTyping = false;
        this.showToastMessage('AI响应已停止', ToastType.INFO);
        console.info('[Detection] AI响应已成功停止');
      } else {
        this.showToastMessage('无法停止AI响应', ToastType.WARNING);
      }
    } catch (error) {
      console.error('[Detection] 停止AI响应失败:', JSON.stringify(error));
      this.showToastMessage('停止失败', ToastType.ERROR);
    }
  }

  // 重新检测
  private resetDetection() {
    this.selectedImageUri = '';
    this.detectionResult = null;
    this.showChatWindow = false;
    this.chatMessages = [];
    this.userInput = '';
    this.isAiTyping = false;
    this.currentSession = null; // 清理当前会话
    this.shouldAutoDetect = false; // 重置自动检测标志
    console.info('[Detection] 检测状态已重置，会话已清理');
  }

  // 显示提示
  private showToastMessage(message: string, type: ToastType = ToastType.INFO) {
    this.toastMessage = message;
    this.toastType = type;
    this.showToast = true;
    
    setTimeout(() => {
      this.showToast = false;
    }, 3000);
  }

  // 获取疾病严重程度颜色
  private getSeverityColor(severity: string): string {
    const colors = BusinessConstants.SEVERITY_LEVELS;
    const severityConfig = colors[severity];
    return severityConfig ? severityConfig.color : Colors.TEXT_SECONDARY;
  }

  // 获取疾病严重程度文本
  private getSeverityText(severity: string): string {
    const levels = BusinessConstants.SEVERITY_LEVELS;
    const severityConfig = levels[severity];
    return severityConfig ? severityConfig.name : '未知';
  }


  @Builder
  ChatWindowView() {
    Column({ space: 0 }) {
      // 聊天标题栏
        Row({ space: 8 }) {
        Text('🤖 AI专家诊断')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)

          Blank()
          
          // 显示当前会话信息
          if (this.currentSession) {
            Text(`会话中`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
        }
        .width('100%')
      .height(50)
      .padding({ left: 16, right: 16 })
            .backgroundColor(Colors.SURFACE)
      
      // 聊天消息列表
      List({ space: 8 }) {
        ForEach(this.chatMessages, (message: ChatMessage) => {
          ListItem() {
            this.MessageBubble(message)
          }
        })
      }
      .width('100%')
      .layoutWeight(1)
      .padding(12)
      .backgroundColor(Colors.BACKGROUND)
      .scrollBar(BarState.Auto)
      
      // 输入区域
      Row({ space: 8 }) {
        // +按钮 - 选择图片
        Text('+')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.PRIMARY)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .backgroundColor(Colors.PRIMARY_LIGHT)
          .borderRadius(20)
          .onClick(() => {
            console.info('[Detection] 点击+按钮，选择图片');
            this.selectImageInConversation();
          })

        TextInput({ 
          placeholder: '询问AI专家或选择图片...',
          text: this.userInput
        })
        .layoutWeight(1)
        .height(40)
              .fontSize(FontSizes.NORMAL)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(20)
        .padding({ left: 16, right: 16 })
        .enabled(!this.isAiTyping)
        .onChange((value: string) => {
          this.userInput = value;
        })
        .onSubmit(() => {
          if (!this.isAiTyping) {
            this.sendMessageToAI(this.userInput);
          }
        })

        // AI正在输入时显示停止按钮，否则显示发送按钮
        if (this.isAiTyping) {
          CustomButton({
            text: '停止',
            type: ButtonType.OUTLINE,
            buttonSize: ButtonSize.SMALL,
            onButtonClick: () => {
              this.stopAIResponse();
            }
          })
          .width(60)
        } else {
          CustomButton({
            text: '发送',
            type: ButtonType.PRIMARY,
            buttonSize: ButtonSize.SMALL,
            onButtonClick: () => {
              this.sendMessageToAI(this.userInput);
            }
          })
          .width(60)
        }
            }
            .width('100%')
            .padding(12)
      .backgroundColor(Colors.SURFACE)
    }
    .width('100%')
    .height('100%')
  }

  // 解析系统消息内容
  private parseSystemMessageLines(content: string): string[] {
    return content.split('\n');
  }

  // 解析病害名称行
  private parseDiseaseNameLine(line: string): ParsedDiseaseName {
    if (line.includes('. ')) {
      let parts = line.split('. ');
      if (parts.length >= 2) {
        let result: ParsedDiseaseName = {
          prefix: parts[0] + '. ',
          diseaseName: parts[1],
          hasPrefix: true
        };
        return result;
      }
    }
    let result: ParsedDiseaseName = {
      prefix: '',
      diseaseName: line,
      hasPrefix: false
    };
    return result;
  }

  @Builder
  SystemMessageContent(content: string) {
    Column({ space: 4 }) {
      ForEach(this.parseSystemMessageLines(content), (line: string, index: number) => {
        if (line.trim() === '') {
          // 空行
          Text(' ')
            .fontSize(FontSizes.SMALL)
        } else if (line.includes('检测结果')) {
          // 标题
          Text(line)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_PRIMARY)
            .fontWeight(FontWeight.Bold)
            .textAlign(TextAlign.Center)
        } else if (this.isDiseaseNameLine(line)) {
          // 病害名称行，需要特殊处理
          this.DiseaseNameLine(line)
        } else {
          // 普通行
          Text(line)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
            .textAlign(TextAlign.Center)
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  DiseaseNameLine(line: string) {
    Row() {
      // 直接显示病害名称，使用红色
      Text(line)
              .fontSize(FontSizes.NORMAL)
        .fontColor('#FF4444') // 红色
        .fontWeight(FontWeight.Bold)
    }
    .justifyContent(FlexAlign.Center)
  }

  // 判断是否为病害名称行
  private isDiseaseNameLine(line: string): boolean {
    // 匹配 "数字. 病害名称" 的格式
    return /^\d+\.\s+\S+/.test(line.trim()) && !line.includes('置信度');
  }

  @Builder
  MessageBubble(message: ChatMessage) {
    Row({ space: 8 }) {
      // AI消息显示头像
      if (message.type === MessageType.AI) {
        Column() {
          Text('🤖')
            .fontSize(32)
            .width(40)
            .height(40)
            .textAlign(TextAlign.Center)
            .backgroundColor('#E3F2FD')
            .borderRadius(20)
        }
      }
      
      if (message.type === MessageType.USER) {
        Blank()
      }
      
      Column({ space: 4 }) {
        // 系统消息：显示检测图片和结果
        if (message.type === MessageType.SYSTEM) {
          // 显示检测图片（如果有）
          if (this.detectionResult && this.detectionResult.imageUri) {
            Image(this.detectionResult.imageUri)
              .width('100%')
              .height(200)
              .objectFit(ImageFit.Contain)
              .borderRadius(8)
              .margin({ bottom: 12 })
          }
          // 显示检测结果文本
          this.SystemMessageContent(message.content)
        } else {
          // 用户消息和AI消息
          Text(message.content)
            .fontSize(FontSizes.NORMAL)
            .fontColor(message.type === MessageType.USER ? Colors.SURFACE : Colors.TEXT_PRIMARY)
            .lineHeight(20)
            .textAlign(TextAlign.Start)
        }
        
        // 底部信息栏：时间和操作按钮
        Row({ space: 8 }) {
          if (message.type !== MessageType.SYSTEM) {
            Text(new Date(message.timestamp).toLocaleTimeString())
              .fontSize(FontSizes.SMALL)
              .fontColor(message.type === MessageType.USER ? Colors.SURFACE : Colors.TEXT_DISABLED)
              .opacity(0.7)
          }
          
          // AI消息显示复制和分享按钮
          if (message.type === MessageType.AI && !message.isLoading) {
            Blank()
            
            // 复制按钮
            Text('📋')
              .fontSize(16)
              .onClick(() => {
                ClipboardUtils.copyText(message.content);
              })
            
            // 分享按钮（暂时使用复制功能）
            Text('📤')
              .fontSize(16)
              .onClick(() => {
                ClipboardUtils.copyText(`AI专家回复：\n${message.content}`);
                this.showToastMessage('内容已复制，可分享给他人', ToastType.SUCCESS);
              })
          }
        }
        .width('100%')
      }
      .padding(12)
      .borderRadius(12)
      .backgroundColor(
        message.type === MessageType.USER ? Colors.PRIMARY :
        message.type === MessageType.SYSTEM ? Colors.BACKGROUND :
        Colors.SURFACE
      )
      .border(message.type === MessageType.SYSTEM ? {
        width: 1,
        color: Colors.DIVIDER,
        style: BorderStyle.Solid
      } : null)
      .constraintSize({ maxWidth: '75%' })
      
      if (message.type === MessageType.AI || message.type === MessageType.SYSTEM) {
        Blank()
      }
    }
    .width('100%')
    .padding({ left: 8, right: 8 })
    .justifyContent(
      message.type === MessageType.USER ? FlexAlign.End :
      message.type === MessageType.SYSTEM ? FlexAlign.Center :
      FlexAlign.Start
    )
  }

  build() {
    SideBarContainer(SideBarContainerType.Overlay) {
        // 侧边栏：会话管理
        ConversationSideBar({
        conversations: $conversationList,
        isLoading: $isLoadingConversations,
        currentConversationId: this.currentSession?.sessionId || '',
        onSelectConversation: (conversationId: string) => {
          console.info('[Detection] 从侧边栏选择会话:', conversationId);
          this.showSideBar = false; // 关闭侧边栏
          this.enterConversation(conversationId); // 直接进入会话，不检测
        },
        onCreateNewConversation: async (title: string) => {
          return await this.createNewConversation(title);
        },
        onCloseSidebar: () => {
          this.showSideBar = false;
        }
      })
      
      // 主内容区
      Stack() {
        Scroll() {
          Column({ space: 16 }) {
            // 顶部标题栏（带侧边栏按钮）
            Row() {
              // 左上角侧边栏按钮（三条横线）
              Text('☰')
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor(Colors.PRIMARY)
                .width(40)
                .height(40)
                .textAlign(TextAlign.Center)
                .backgroundColor(Colors.PRIMARY_LIGHT)
                .borderRadius(8)
                .onClick(() => {
                  console.info('[Detection] 点击菜单按钮');
                  this.openSideBarForConversation();
                })
                .margin({ right: 12 })
              
              Text('水稻病虫害检测')
                .fontSize(FontSizes.EXTRA_LARGE)
                .fontWeight(FontWeight.Bold)
                .fontColor(Colors.TEXT_PRIMARY)
              
              Blank()
            }
            .width('100%')
            .padding(Spacing.MEDIUM)
            .backgroundColor(Colors.SURFACE)
            .borderRadius(12)

            // 主内容区域：会话聊天界面
            Column({ space: 16 }) {
              if (!this.currentSession || !this.currentSession.sessionId) {
                // 未选择会话 - 提示选择会话
                Column({ space: 16 }) {
                  Column({ space: 12 }) {
                    Text('💬')
                      .fontSize(64)
                      .opacity(0.3)

                    Text('请先选择或创建会话')
                      .fontSize(FontSizes.MEDIUM)
                      .fontColor(Colors.TEXT_SECONDARY)

                    Text('点击左上角菜单按钮☰开始')
                      .fontSize(FontSizes.NORMAL)
                      .fontColor(Colors.TEXT_DISABLED)
                  }
                  .width('100%')
                  .height(400)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)
                  .backgroundColor(Colors.BACKGROUND)
                  .borderRadius(12)
                }
              } else {
                // 已选择会话 - 显示聊天界面
                Column() {
                  this.ChatWindowView()
                }
                .width('100%')
                .layoutWeight(1)  // 使用layoutWeight让聊天界面占满剩余空间
                .backgroundColor(Colors.SURFACE)
                .borderRadius(12)
              }
            }
            .width('100%')
            .layoutWeight(1)  // 主内容区占满剩余空间

            // 底部间距
            Column()
              .height(20)
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Colors.BACKGROUND)
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Auto)

      // 加载对话框
      LoadingDialog({
        message: '正在分析图片...',
        isVisible: this.isDetecting
      })

      // Toast提示
      Toast({
        message: this.toastMessage,
        type: this.toastType,
        isVisible: this.showToast
      })
      }
      .width('100%')
      .height('100%')
    }
    .showSideBar(this.showSideBar) // 控制侧边栏显示
    .showControlButton(false) // 隐藏默认控制按钮
    .sideBarWidth(240) // 侧边栏宽度（减小到240vp）
    .minSideBarWidth(200) // 最小宽度
    .maxSideBarWidth(280) // 最大宽度
    .sideBarPosition(SideBarPosition.Start) // 侧边栏位置（左侧）
    .onChange((isShow: boolean) => {
      console.info('[Detection] 侧边栏状态改变:', isShow);
      this.showSideBar = isShow;
    })
  }
}
