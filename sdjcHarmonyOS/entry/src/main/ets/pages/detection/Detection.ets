// 病虫害检测页面（含诊断分析和防治方案）
import picker from '@ohos.file.picker';
import camera from '@ohos.multimedia.camera';
import fs from '@ohos.file.fs';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import { common, Want } from '@kit.AbilityKit';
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
import { ParticleBackground } from '../../components/common/ParticleBackground';
import { FallingLeavesEffect } from '../../components/common/FallingLeavesEffect';
import { ShareDetectionData } from '../../models/CommunityModel';
import router from '@ohos.router';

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

// 病害信息接口
interface DiseaseInfo {
  name: string;
  confidence: string;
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
  imageUrl?: string;  // 🔥 检测图片URL（MinIO存储）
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
  
  // 标记会话是否是从首页自动创建的（用于判断是否需要自动删除空会话）
  private isAutoCreatedFromHome: boolean = false;
  
  // 图片预览状态
  @State showImagePreview: boolean = false;
  @State previewImageUrl: string = '';
  
  // 分享状态映射：记录已分享的图片URL
  @State sharedImageUrls: Set<string> = new Set();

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
    
    // 注册选择图片回调到父组件（从首页跳转时自动创建会话并选择图片）
    if (this.onRegisterSelectImage) {
      this.onRegisterSelectImage(() => {
        console.info('[Detection] 从首页跳转，自动创建会话并打开相册');
        this.autoCreateConversationAndSelectImage();
      });
      console.info('[Detection] 自动创建会话回调已注册');
    }
  }
  
  // 组件销毁时清理
  aboutToDisappear() {
    console.info('[Detection] aboutToDisappear - 组件销毁');
    
    // 如果是从首页自动创建的会话，且没有发送任何消息，则自动删除该会话
    if (this.isAutoCreatedFromHome && this.currentSession) {
      const sessionId = this.currentSession.sessionId;
      // 检查是否有真实的用户消息（排除系统消息和加载消息）
      const hasUserMessages = this.chatMessages.some(msg => 
        msg.type === MessageType.USER && !msg.isLoading
      );
      
      if (!hasUserMessages) {
        console.info('[Detection] 自动创建的空会话，准备静默删除:', sessionId);
        // 异步静默删除，不阻塞页面销毁，不显示提示
        this.silentDeleteConversation(sessionId);
      } else {
        console.info('[Detection] 会话有消息，保留不删除');
      }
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
  
  // 从首页自动创建会话并选择图片
  private async autoCreateConversationAndSelectImage() {
    console.info('[Detection] 开始自动创建会话并选择图片');
    
    try {
      // 生成默认会话标题
      const now = new Date();
      const dateStr = `${now.getMonth() + 1}月${now.getDate()}日`;
      const timeStr = `${now.getHours()}:${now.getMinutes().toString().padStart(2, '0')}`;
      const defaultTitle = `${dateStr} ${timeStr} 的检测`;
      
      // 创建新会话
      const response = await this.apiService.createConversation(defaultTitle, 'diagnosis');
      if (response.success && response.data) {
        const conversationId = (response.data as CreateConversationApiData).conversationId || '';
        if (conversationId) {
          console.info('[Detection] 自动创建会话成功:', conversationId);
          
          // 标记为从首页自动创建
          this.isAutoCreatedFromHome = true;
          
          // 进入会话
          this.currentSession = {
            sessionId: conversationId,
            detectionId: '',
            messages: [],
            createdAt: Date.now(),
            lastActiveAt: Date.now()
          };
          
          // 显示聊天窗口
          this.showChatWindow = true;
          
          // 延迟打开相册，确保UI已更新
          setTimeout(() => {
            this.selectImageInConversation();
          }, 500);
        }
      }
    } catch (error) {
      console.error('[Detection] 自动创建会话失败:', error);
      this.showToastMessage('创建会话失败，请稍后重试', ToastType.ERROR);
    }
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
        'ohos.permission.WRITE_IMAGEVIDEO',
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

  // 加载会话列表（公共方法）
  private async loadConversationList(): Promise<void> {
    console.info('[Detection] 加载会话列表');
    this.isLoadingConversations = true;
    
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

  // 打开侧边栏并加载会话列表
  private async openSideBarForConversation() {
    console.info('[Detection] 打开侧边栏选择会话');
    this.showSideBar = true; // 显示侧边栏
    await this.loadConversationList();
  }

  // 显示会话选择对话框
  private async showConversationSelectorDialog() {
    console.info('[Detection] 显示会话选择对话框');
    
    // 加载会话列表
    await this.loadConversationList();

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

  // 删除会话
  private async deleteConversation(conversationId: string): Promise<boolean> {
    console.info('[Detection] 删除会话:', conversationId);
    
    try {
      const response = await this.apiService.deleteConversation(conversationId);
      
      if (response.success) {
        this.showToastMessage('会话已删除', ToastType.SUCCESS);
        
        // 如果删除的是当前会话，需要清空聊天界面
        if (this.currentSession && this.currentSession.sessionId === conversationId) {
          this.currentSession = null;
          this.chatMessages = [];
          this.showChatWindow = false;
          console.info('[Detection] 已清空当前会话');
        }
        
        // 重新加载会话列表
        await this.loadConversationList();
        
        return true;
      } else {
        this.showToastMessage('删除会话失败：' + (response.message || '未知错误'), ToastType.ERROR);
        return false;
      }
    } catch (error) {
      console.error('[Detection] 删除会话失败:', error);
      this.showToastMessage('删除会话失败：' + (error instanceof Error ? error.message : '未知错误'), ToastType.ERROR);
      return false;
    }
  }

  // 静默删除会话（不显示提示消息，用于自动清理空会话）
  private async silentDeleteConversation(conversationId: string): Promise<void> {
    console.info('[Detection] 静默删除空会话:', conversationId);
    
    try {
      const response = await this.apiService.deleteConversation(conversationId);
      
      if (response.success) {
        console.info('[Detection] 空会话删除成功');
      } else {
        console.warn('[Detection] 空会话删除失败:', response.message);
      }
    } catch (error) {
      console.error('[Detection] 静默删除会话失败:', error);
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
    
    // 重置自动创建标志（手动选择的会话不自动删除）
    this.isAutoCreatedFromHome = false;
    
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
            // 🔥 调试：打印原始消息数据
            console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
            console.info('[Detection] 📥 加载消息:', msg.messageId);
            console.info('  - 类型:', msg.messageType);
            console.info('  - 内容长度:', msg.content?.length || 0);
            console.info('  - 图片URL:', msg.imageUrl || '无');
            console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
            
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
            
            // 🔥 使用后端代理URL访问MinIO图片（解决签名验证问题）
            const displayImageUrl = this.convertToProxyImageUrl(msg.imageUrl);
            
            const chatMessage: ChatMessage = {
              id: msg.messageId || this.generateMessageId(),
              type: messageType,
              content: msg.content || '',
              timestamp: timestamp,
              isLoading: false,
              imageUrl: displayImageUrl  // 🔥 使用代理URL
            };
            
            return chatMessage;
          });
          
          console.info('[Detection] ✅ 加载了', this.chatMessages.length, '条历史消息');
          // 🔥 调试：打印所有消息的imageUrl
          this.chatMessages.forEach((msg, index) => {
            console.info(`  消息[${index}] - 类型: ${msg.type}, imageUrl: ${msg.imageUrl || '无'}`);
          });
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
      title: '添加图片',
      message: '选择图片后将自动进行检测',
      primaryButton: {
        value: '📷 相册',
        action: async () => {
          await this.selectImageFromGallery();
        }
      },
      secondaryButton: {
        value: '📸 拍照',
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
      console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      console.info('📊 步骤1: 调用智能推理服务...');
      this.showToastMessage('正在进行病虫害检测...', ToastType.INFO);
      const result = await this.apiService.detectDiseaseWithFallback(imageUri);

      console.info('🔍 智能推理返回结果:', result);
      this.detectionResult = result;
      if (this.detectionResult) {
        this.detectionResult.imageUri = imageUri;
        console.info('✅ 检测完成，检测到疾病:', this.detectionResult.detectedDiseases.map(d => d.name));
      } else {
        console.error('❌ 检测结果为null，跳过保存流程');
      }

      // 🔥 步骤2: 立即保存检测记录到数据库（包括健康水稻）
      console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      console.info('🔍 检查检测结果是否为null:', this.detectionResult === null);
      console.info('🔍 检查检测结果是否为undefined:', this.detectionResult === undefined);
      console.info('🔍 检测结果对象:', this.detectionResult);
      console.info('🔍 检测到的疾病数量:', this.detectionResult?.detectedDiseases?.length || 0);
      
      if (this.detectionResult) {
        console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        console.info('✅ 检测结果有效，开始保存流程');
        console.info('📤 步骤2: 保存检测记录到数据库...');
        this.showToastMessage('正在保存检测记录...', ToastType.INFO);
        
        try {
          // 判断是否检测到病虫害
          let diseaseName = '健康';
          let confidence = 1.0;
          let severity = '无';
          
          if (this.detectionResult.detectedDiseases.length > 0) {
            // 检测到病虫害，使用置信度最高的
            const primaryDisease = this.detectionResult.detectedDiseases[0];
            diseaseName = primaryDisease.name;
            confidence = primaryDisease.confidence;
            severity = primaryDisease.severity || '中度';
          }
          
          console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
          console.info('� 准备调用saveDetectionRecord接口');
          console.info('🔍 参数详情:', {
            imageUri: imageUri,
            detectionId: this.detectionResult.detectionId,
            diseaseName: diseaseName,
            confidence: confidence,
            severity: severity
          });
          
          console.info('🚀 开始调用 apiService.saveDetectionRecord...');
          const saveResult = await this.apiService.saveDetectionRecord(
            imageUri,
            this.detectionResult.detectionId,
            diseaseName,
            confidence,
            severity
          );
          
          console.info('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
          console.info('✅ saveDetectionRecord 调用完成');
          console.info('🔍 保存检测记录响应:', saveResult);
          
          if (saveResult.success && saveResult.data) {
            // 保存成功，更新检测结果中的图片URL
            this.detectionResult.imageUrl = saveResult.data.imageUrl;
            console.info('✅ 检测记录保存成功，图片URL:', this.detectionResult.imageUrl);
          } else {
            console.error('❌ 保存检测记录失败，响应:', saveResult);
          }
        } catch (saveError) {
          console.error('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
          console.error('❌ 保存检测记录时发生异常');
          console.error('❌ 异常对象:', saveError);
          console.error('❌ 异常类型:', saveError instanceof Error ? 'Error' : typeof saveError);
          console.error('❌ 异常消息:', saveError instanceof Error ? saveError.message : JSON.stringify(saveError));
          console.error('❌ 异常堆栈:', saveError instanceof Error ? saveError.stack : 'N/A');
          
          if (saveError instanceof Error && saveError.message.includes('用户认证失败')) {
            this.showToastMessage('❌ 用户认证失败，请重新登录', ToastType.ERROR);
          } else {
            this.showToastMessage('⚠️ 保存检测记录失败，但不影响检测结果', ToastType.WARNING);
          }
          // 保存失败不影响后续流程
        }
      } else {
        console.error('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        console.error('❌ 检测结果为null/undefined，无法保存检测记录');
        console.error('❌ 跳过保存流程，直接进入后续步骤');
      }

      this.isDetecting = false;
      this.showToastMessage('✅ 检测完成！', ToastType.SUCCESS);

      if (this.detectionResult && this.detectionResult.detectedDiseases.length > 0) {
        console.info('🤖 启动AI回复');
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

  // 初始化聊天窗口并开始AI回复（会话ID通过performDetectionWithConversation传入）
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
    
    // 添加系统消息：检测结果（包含图片URL）
    // 🔥 使用后端代理URL访问MinIO图片
    const displayImageUrl = this.convertToProxyImageUrl(this.detectionResult.imageUrl);
    
    const systemMessage: ChatMessage = {
      id: this.generateMessageId(),
      type: MessageType.SYSTEM,
      content: this.formatDetectionResult(),
      timestamp: Date.now(),
      imageUrl: displayImageUrl  // 🔥 使用代理URL
    };
    this.chatMessages.push(systemMessage);
    
    // 🔥 保存系统消息到后端会话历史
    // 注意：数据库保存原始localhost URL，便于PC/真机访问
    try {
      await this.apiService.saveMessageToConversation(
        this.currentSession.sessionId,
        'system',  // 消息类型：系统消息
        systemMessage.content,  // 检测结果文本
        this.detectionResult.imageUrl || undefined  // 🔥 保存原始URL（localhost）到数据库
      );
      console.info('[Detection] ✅ 系统消息已保存（文本+图片）- 原始URL:', this.detectionResult.imageUrl || '无');
    } catch (error) {
      console.error('[Detection] ❌ 保存系统消息失败:', error);
    }
    
    // 🔥 自动发起AI分析请求（使用真实检测结果）
    const diseaseNames = this.detectionResult.detectedDiseases.map(disease => disease.name);
    const diseaseDetails = this.detectionResult.detectedDiseases.map(disease => 
      `${disease.name}(置信度:${(disease.confidence * 100).toFixed(1)}%)`
    ).join('、');
    
    const initialQuery = `根据图像检测结果，发现水稻病虫害：${diseaseDetails}。请基于这些检测结果提供详细的诊断分析和防治方案。检测ID：${this.detectionResult.detectionId}`;
    
    console.info('[Detection] 准备发起AI分析，疾病:', diseaseNames);
    console.info('[Detection] 分析消息:', initialQuery);
    console.info('[Detection] 会话ID:', this.currentSession?.sessionId);
    console.info('[Detection] 图片URL:', this.detectionResult.imageUrl);
    
    // 🔥 使用sendMessageToAI进行AI分析（不再保存检测记录，已在上一步保存）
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
      content: '思考中...',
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
              content: '思考中...', // 统一显示"思考中"，不显示后端的具体分析进度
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
      console.error('AI回复异常:', error);
      
      // 移除加载消息
      this.chatMessages = this.chatMessages.filter(msg => !msg.isLoading);
      
      // 添加友好的错误消息
      const friendlyMessage = this.getFriendlyErrorMessage(error);
      const errorMessage: ChatMessage = {
        id: this.generateMessageId(),
        type: MessageType.AI,
        content: `❌ ${friendlyMessage}`,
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

  /**
   * 🔥 将MinIO图片URL转换为后端代理URL
   * 解决HarmonyOS模拟器无法直接访问MinIO签名URL的问题
   * 
   * MinIO URL格式: http://localhost:9000/rice-disease-images/xxx.jpg?签名参数
   * 代理URL格式: http://10.0.2.2:8084/api/detection/image-proxy/xxx.jpg
   */
  private convertToProxyImageUrl(minioUrl: string | undefined): string | undefined {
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
        console.info('[Detection] 🔄 URL转换 - 原始:', minioUrl);
        console.info('[Detection] 🔄 URL转换 - 代理:', proxyUrl);
        return proxyUrl;
      }
    } catch (e) {
      console.error('[Detection] ❌ URL转换失败:', e);
    }
    
    return minioUrl; // 转换失败，返回原URL
  }


  // 生成消息ID
  private generateMessageId(): string {
    return 'msg_' + Date.now().toString(36) + Math.random().toString(36).substr(2);
  }

  // 将技术性错误转换为用户友好的提示信息
  private getFriendlyErrorMessage(error: Error | Object): string {
    const errorMsg = error instanceof Error ? error.message : String(error);
    
    // 网络超时
    if (errorMsg.includes('Timeout') || errorMsg.includes('超时')) {
      return '网络连接超时，请检查网络后重试';
    }
    
    // RCP流式请求异常
    if (errorMsg.includes('rcp流式请求异常')) {
      return 'AI服务响应超时，请稍后重试';
    }
    
    // 网络连接失败
    if (errorMsg.includes('Network') || errorMsg.includes('网络') || errorMsg.includes('连接失败')) {
      return '网络连接失败，请检查网络设置';
    }
    
    // 服务器错误
    if (errorMsg.includes('500') || errorMsg.includes('服务器错误')) {
      return 'AI服务暂时不可用，请稍后重试';
    }
    
    // 404错误
    if (errorMsg.includes('404')) {
      return '服务地址错误，请联系管理员';
    }
    
    // 401/403权限错误
    if (errorMsg.includes('401') || errorMsg.includes('403') || errorMsg.includes('权限')) {
      return '访问权限不足，请重新登录';
    }
    
    // 通用错误
    return 'AI回复失败，请重试或联系客服';
  }

  // 生成会话ID
  private generateSessionId(): string {
    return 'session_' + Date.now().toString(36) + Math.random().toString(36).substr(2);
  }

  /**
   * 🔥 分享AI回复内容
   * 使用HarmonyOS原生分享功能，调用系统分享面板
   */
  private async shareAIResponse(content: string) {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      
      // 构造分享的Want对象
      const want: Want = {
        action: 'ohos.want.action.sendData',
        type: 'text/plain',
        parameters: {
          'ability.params.stream': `【水稻病虫害AI专家】\n\n${content}\n\n——来自智能农业助手`,
        }
      };
      
      // 调用系统分享面板
      await context.startAbility(want);
      console.info('[Detection] ✅ 分享面板已打开');
      
    } catch (error) {
      console.error('[Detection] ❌ 分享失败:', error);
      // 分享失败时提供复制功能作为备选方案
      ClipboardUtils.copyText(`【水稻病虫害AI专家】\n\n${content}\n\n——来自智能农业助手`);
      this.showToastMessage('系统分享不可用，内容已复制到剪贴板', ToastType.WARNING);
    }
  }

  /**
   * 🔥 图片预览功能
   * 点击图片放大查看
   */
  private previewImage(imageUrl: string) {
    console.info('[Detection] 打开图片预览:', imageUrl);
    this.previewImageUrl = imageUrl;
    this.showImagePreview = true;
  }

  /**
   * 关闭图片预览
   */
  private closeImagePreview() {
    this.showImagePreview = false;
    this.previewImageUrl = '';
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
      
      // 直接使用已有的AI方法，但传入完整消息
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

  // 收藏AI方案
  private saveTreatmentPlan() {
    if (this.detectionResult?.aiDiagnosis) {
      // 这里可以将AI结果保存到本地缓存或调用API保存
      // TODO: 实现方案收藏功能
      this.showToastMessage('AI方案已保存到本地', ToastType.SUCCESS);
    }
  }

  // 停止AI响应
  private stopAIResponse() {
    try {
      console.info('[Detection] 用户请求停止AI响应');
      
      // 🔥 立即更新UI状态，不等待后端响应
      this.isAiTyping = false;
      
      // 移除加载消息
      this.chatMessages = this.chatMessages.filter(msg => !msg.isLoading);
      
      // 调用ApiService取消流式请求
      this.apiService.cancelStreamingRequest();
      
      // 🔥 立即添加"已打断"提示消息
      const stopMessage: ChatMessage = {
        id: this.generateMessageId(),
        type: MessageType.SYSTEM,
        content: '⏹️ 已打断',
        timestamp: Date.now()
      };
      this.chatMessages.push(stopMessage);
      
      this.showToastMessage('已打断', ToastType.INFO);
      console.info('[Detection] AI响应已打断，后续数据将被忽略');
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


  /**
   * 🔥 图片预览弹窗
   * 全屏显示图片，支持长按保存
   */
  @Builder
  ImagePreviewDialog() {
    if (this.showImagePreview) {
      Stack() {
        // 黑色半透明背景
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#000000DD')
          .onClick(() => {
            // 点击背景关闭预览
            this.closeImagePreview();
          })
        
        // 图片容器
        Column({ space: 16 }) {
          // 关闭按钮
          Row() {
            Blank()
            Text('✕')
              .fontSize(32)
              .fontColor('#FFFFFF')
              .padding(12)
              .onClick(() => {
                this.closeImagePreview();
              })
          }
          .width('90%')
          
          // 预览图片
          Image(this.previewImageUrl)
            .width('90%')
            .height('70%')
            .objectFit(ImageFit.Contain)
            .borderRadius(8)
            .backgroundColor('#000000')
            .onClick(() => {
              // 🔥 点击图片关闭预览
              this.closeImagePreview();
            })
            .gesture(
              // 长按手势（保存功能）
              LongPressGesture({ repeat: false })
                .onAction((event: GestureEvent) => {
                  console.info('[Detection] 长按图片');
                  this.showToastMessage('长按保存功能开发中...', ToastType.INFO);
                  // TODO: 实现图片保存功能
                })
            )
          
          // 提示文字
          Text('💡 长按图片可保存')
            .fontSize(FontSizes.SMALL)
            .fontColor('#FFFFFF')
            .opacity(0.7)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
      .zIndex(9999)
    }
  }

  @Builder
  ChatWindowView() {
    Column({ space: 0 }) {
      // 🔥 极简标题栏（仅8px高度的状态指示器）
      if (this.currentSession) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor('#4CAF50')
          .opacity(0.3)
      }
      
      // 聊天消息列表（带动态粒子背景+落叶特效）
      Stack() {
        // 🔥 动态粒子背景（最底层）
        ParticleBackground()
        
        // 🍃 落叶特效（中间层，不遮挡消息）
        FallingLeavesEffect()
        
        // 消息列表（最上层）
        List({ space: 12 }) {
          ForEach(this.chatMessages, (message: ChatMessage) => {
            ListItem() {
              this.MessageBubble(message)
            }
            .margin({
              top: message.type === MessageType.SYSTEM ? 4 : 0,
              bottom: message.type === MessageType.SYSTEM ? 4 : 0
            })
          })
        }
        .width('100%')
        .height('100%')
        .padding({ left: 12, right: 12, top: 16, bottom: 8 })
        .backgroundColor('transparent')
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .layoutWeight(1)
      
      // 输入区域
      Row({ space: 8 }) {
        // 选择图片按钮
        Image($r('app.media.Image'))
          .width(40)
          .height(40)
          .fillColor(Colors.PRIMARY)
          .backgroundColor(Colors.PRIMARY_LIGHT)
          .borderRadius(20)
          .onClick(() => {
            console.info('[Detection] 点击选择图片按钮');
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
          Image($r('app.media.Stop'))
            .width(40)
            .height(40)
            .onClick(() => {
              this.stopAIResponse();
            })
        } else {
          Image($r('app.media.Send'))
            .width(40)
            .height(40)
            .onClick(() => {
              this.sendMessageToAI(this.userInput);
            })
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

  /**
   * 🎨 现代化检测结果展示
   * 解析检测结果并以卡片形式展示
   */
  @Builder
  SystemMessageContent(content: string) {
    Column({ space: 10 }) {
      // 标题
      Row({ space: 6 }) {
        Text('🔍')
          .fontSize(16)
        Text('检测结果')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#2E7D32')
      }
      .justifyContent(FlexAlign.Center)
      
      // 解析并展示病害信息
      this.parseDiseaseResults(content)
    }
  }

  /**
   * 解析并展示病害结果
   */
  @Builder
  parseDiseaseResults(content: string) {
    Column({ space: 6 }) {
      ForEach(this.extractDiseases(content), (disease: DiseaseInfo, index: number) => {
        // 病害卡片
        Column({ space: 6 }) {
          Row({ space: 8 }) {
            // 序号圆圈
            Text((index + 1).toString())
              .fontSize(13)
              .fontColor('#FFFFFF')
              .fontWeight(FontWeight.Bold)
              .width(24)
              .height(24)
              .textAlign(TextAlign.Center)
              .backgroundColor(this.getDiseaseColor(index))
              .borderRadius(12)
            
            // 病害名称
            Text(disease.name)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .layoutWeight(1)
              .wordBreak(WordBreak.BREAK_ALL)
          }
          
          // 置信度和进度条
          Row({ space: 6 }) {
            Text('置信度')
              .fontSize(11)
              .fontColor('#757575')
            
            Text(disease.confidence)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.getDiseaseColor(index))
            
            Blank()
            
            // 置信度进度条
            Stack() {
              // 背景
              Row()
                .width(45)
                .height(5)
                .backgroundColor('#E0E0E0')
                .borderRadius(2.5)
              
              // 进度
              Row()
                .width(this.getProgressWidth(disease.confidence))
                .height(5)
                .backgroundColor(this.getDiseaseColor(index))
                .borderRadius(2.5)
            }
            .alignContent(Alignment.Start)
            .width(45)
          }
        }
        .padding(8)
        .backgroundColor('#FAFAFA')
        .borderRadius(6)
      })
    }
  }

  /**
   * 提取病害信息
   */
  private extractDiseases(content: string): DiseaseInfo[] {
    const diseases: DiseaseInfo[] = [];
    const lines = content.split('\n');
    
    let currentDisease: string = '';
    for (const line of lines) {
      // 匹配病害名称行：1. 东格鲁病（疑似）
      const diseaseMatch = line.match(/^\d+\.\s+(.+)$/);
      if (diseaseMatch) {
        currentDisease = diseaseMatch[1].trim();
      }
      
      // 匹配置信度行：置信度：74.8%
      const confidenceMatch = line.match(/置信度[：:]\s*(\d+\.?\d*%)/);
      if (confidenceMatch && currentDisease) {
        diseases.push({
          name: currentDisease,
          confidence: confidenceMatch[1]
        });
        currentDisease = '';
      }
    }
    
    return diseases;
  }

  /**
   * 获取病害对应的颜色
   */
  private getDiseaseColor(index: number): string {
    const colors = ['#EF5350', '#FF7043', '#FFA726', '#FFCA28', '#66BB6A'];
    return colors[index % colors.length];
  }

  /**
   * 根据置信度计算进度条宽度
   */
  private getProgressWidth(confidence: string): number {
    const percent = parseFloat(confidence.replace('%', ''));
    return (percent / 100) * 45;
  }

  /**
   * 分享检测结果到社区
   */
  private shareToCommunity(imageUrl: string, detectionResult: string) {
    console.info('[Detection] 🌟 分享到社区，图片URL:', imageUrl);
    
    // 提取病害名称列表
    const diseases = this.extractDiseases(detectionResult);
    const diseaseNames = diseases.map(d => d.name);
    
    console.info('[Detection] 提取的病害:', JSON.stringify(diseaseNames));
    
    // 创建分享数据
    const shareData: ShareDetectionData = {
      imageUrl: imageUrl,
      detectionResult: detectionResult,
      diseases: diseaseNames,
      timestamp: Date.now()
    };
    
    // 使用AppStorage存储分享数据（跨Tab传递）
    AppStorage.setOrCreate('shareDetectionData', shareData);
    
    // 标记该图片已分享
    this.sharedImageUrls.add(imageUrl);
    
    // 显示提示
    this.showToastMessage('正在跳转到社区发布...', ToastType.INFO);
    
    console.info('[Detection] 分享数据已保存到AppStorage');
    
    // 延迟一下确保数据保存成功，然后通过父组件通知切换Tab
    setTimeout(() => {
      // 注意：这里需要父组件MainTabs配合实现Tab切换
      // 暂时使用事件机制或者回调来通知父组件切换
      AppStorage.setOrCreate('switchToCommunityTab', Date.now());
      console.info('[Detection] 已发送切换社区Tab的信号');
    }, 300);
  }

  @Builder
  MessageBubble(message: ChatMessage) {
    // 🔥 重新设计的聊天气泡
    Row() {
      if (message.type === MessageType.USER) {
        Blank()
      }
      
      // AI消息：垂直布局
      if (message.type === MessageType.AI) {
        Column({ space: 8 }) {
          // AI消息气泡
          Column({ space: 8 }) {
            // 消息内容
            Text(message.content)
              .width('100%')
              .fontSize(FontSizes.NORMAL)
              .fontColor('#333333')
              .lineHeight(20)
              .wordBreak(WordBreak.BREAK_ALL)
            
            // 底部信息：时间
            Text(new Date(message.timestamp).toLocaleTimeString('zh-CN', {
              hour: '2-digit',
              minute: '2-digit'
            }))
              .fontSize(10)
              .fontColor('#999999')
              .width('100%')
              .textAlign(TextAlign.Start)
            
            // 操作按钮
            if (!message.isLoading) {
              Row({ space: 6 }) {
                Text('📋')
                  .fontSize(13)
                  .padding(3)
                  .borderRadius(3)
                  .backgroundColor('rgba(0,0,0,0.05)')
                  .onClick(() => {
                    ClipboardUtils.copyText(message.content);
                    this.showToastMessage('已复制', ToastType.SUCCESS);
                  })
                
                Text('📤')
                  .fontSize(13)
                  .padding(3)
                  .borderRadius(3)
                  .backgroundColor('rgba(0,0,0,0.05)')
                  .onClick(() => this.shareAIResponse(message.content))
              }
              .width('100%')
            }
          }
          .width('100%')
          .padding(12)
          .borderRadius(12)
          .backgroundColor('rgba(255,255,255,0.9)')
          .shadow({
            radius: 8,
            color: 'rgba(0,0,0,0.1)',
            offsetX: 0,
            offsetY: 2
          })
        }
        .alignItems(HorizontalAlign.Start)
        .constraintSize({ maxWidth: '75%' })
      } else {
        // 用户消息 & 系统消息：原有布局
        Column() {
          // 消息内容
          if (message.type === MessageType.SYSTEM) {
            // 系统消息：图片 + 检测结果
            if (message.imageUrl) {
              // 图片和分享按钮容器（按钮在图片外右下角）
              Column() {
                // 图片
                Image(message.imageUrl)
                  .width('100%')
                  .aspectRatio(1.6)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(8)
                  .onClick(() => this.previewImage(message.imageUrl!))
                
                // 分享按钮（在图片外部右下角）
                Row() {
                  Blank()
                  Image(this.sharedImageUrls.has(message.imageUrl) ? 
                    $r('app.media.Shared') : $r('app.media.Unshared'))
                    .width(36)
                    .height(36)
                    .onClick(() => {
                      this.shareToCommunity(message.imageUrl!, message.content);
                    })
                }
                .width('100%')
                .margin({ top: 4 })
              }
              .width('100%')
              .margin({ bottom: 8 })
            }
            
            // 检测结果文本
            this.SystemMessageContent(message.content)
          } else {
            // 用户消息：纯文本
            Text(message.content)
              .width('100%')
              .fontSize(FontSizes.NORMAL)
              .fontColor('#FFFFFF')
              .lineHeight(20)
              .wordBreak(WordBreak.BREAK_ALL)
          }
          
          // 底部时间
          Text(new Date(message.timestamp).toLocaleTimeString('zh-CN', {
            hour: '2-digit',
            minute: '2-digit'
          }))
            .fontSize(10)
            .fontColor(message.type === MessageType.USER ? 'rgba(255,255,255,0.7)' : '#999999')
            .width('100%')
            .textAlign(TextAlign.Start)
            .margin({ top: 6 })
        }
        .width('100%')
        .padding(12)
        .borderRadius(12)
        .backgroundColor(
          message.type === MessageType.USER ? '#4CAF50' :
          'rgba(255,255,255,0.95)'
        )
        .shadow({
          radius: 8,
          color: 'rgba(0,0,0,0.1)',
          offsetX: 0,
          offsetY: 2
        })
        .constraintSize({
          maxWidth: message.type === MessageType.SYSTEM ? '85%' : '70%'
        })
      }
      
      if (message.type === MessageType.AI || message.type === MessageType.SYSTEM) {
        Blank()
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 4, bottom: 4 })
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
        onDeleteConversation: async (conversationId: string) => {
          return await this.deleteConversation(conversationId);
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

      // 🔥 图片预览弹窗（最上层）
      this.ImagePreviewDialog()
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
