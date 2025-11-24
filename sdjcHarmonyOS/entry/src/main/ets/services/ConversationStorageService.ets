// 对话存储服务 - 使用Preferences实现本地持久化
import dataPreferences from '@ohos.data.preferences';
import { common } from '@kit.AbilityKit';

// 对话接口
export interface Conversation {
  conversationId: string;
  title: string;
  type: string; // 'diagnosis' | 'chat'
  messageCount: number;
  lastMessage: string;
  createdAt: number;
  lastActiveAt: number;
}

// 消息接口
export interface Message {
  messageId: string;
  messageType: string; // 'user' | 'ai' | 'system'
  content: string;
  createdAt: number;
}

// 对话详情接口（包含消息）
export interface ConversationDetail extends Conversation {
  messages: Message[];
}

/**
 * 对话存储服务
 * 使用Preferences实现对话的本地持久化
 */
export class ConversationStorageService {
  private static instance: ConversationStorageService;
  private preferences: dataPreferences.Preferences | null = null;
  private readonly PREF_NAME = 'conversation_storage';
  private readonly KEY_CONVERSATIONS = 'conversations';
  private readonly KEY_MESSAGES_PREFIX = 'messages_';

  private constructor() {}

  static getInstance(): ConversationStorageService {
    if (!ConversationStorageService.instance) {
      ConversationStorageService.instance = new ConversationStorageService();
    }
    return ConversationStorageService.instance;
  }

  /**
   * 初始化Preferences
   */
  async init(context: common.Context): Promise<void> {
    try {
      console.info('[ConversationStorage] 开始初始化Preferences');
      this.preferences = await dataPreferences.getPreferences(context, this.PREF_NAME);
      console.info('[ConversationStorage] Preferences初始化成功');
    } catch (error) {
      console.error('[ConversationStorage] Preferences初始化失败:', JSON.stringify(error));
      throw error;
    }
  }

  /**
   * 获取所有对话列表
   */
  async getAllConversations(): Promise<Conversation[]> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      const conversationsJson = await this.preferences.get(this.KEY_CONVERSATIONS, '[]') as string;
      const conversations = JSON.parse(conversationsJson) as Conversation[];
      
      // 按最后活跃时间倒序排序
      conversations.sort((a, b) => b.lastActiveAt - a.lastActiveAt);
      
      console.info('[ConversationStorage] 获取对话列表成功，数量:', conversations.length);
      return conversations;
    } catch (error) {
      console.error('[ConversationStorage] 获取对话列表失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 创建新对话
   */
  async createConversation(title: string, type: string = 'chat'): Promise<Conversation> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      const conversationId = this.generateConversationId();
      const now = Date.now();
      
      const newConversation: Conversation = {
        conversationId: conversationId,
        title: title || '新对话',
        type: type,
        messageCount: 0,
        lastMessage: '',
        createdAt: now,
        lastActiveAt: now
      };

      // 获取现有对话列表
      const conversations = await this.getAllConversations();
      conversations.push(newConversation);
      
      // 保存更新后的列表
      await this.preferences.put(this.KEY_CONVERSATIONS, JSON.stringify(conversations));
      await this.preferences.flush();
      
      console.info('[ConversationStorage] 创建对话成功 - ID:', conversationId, '标题:', title);
      return newConversation;
    } catch (error) {
      console.error('[ConversationStorage] 创建对话失败:', JSON.stringify(error));
      throw error;
    }
  }

  /**
   * 删除对话
   */
  async deleteConversation(conversationId: string): Promise<void> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      // 删除对话记录
      let conversations = await this.getAllConversations();
      conversations = conversations.filter(c => c.conversationId !== conversationId);
      await this.preferences.put(this.KEY_CONVERSATIONS, JSON.stringify(conversations));
      
      // 删除对话消息
      await this.preferences.delete(this.KEY_MESSAGES_PREFIX + conversationId);
      await this.preferences.flush();
      
      console.info('[ConversationStorage] 删除对话成功 - ID:', conversationId);
    } catch (error) {
      console.error('[ConversationStorage] 删除对话失败:', JSON.stringify(error));
      throw error;
    }
  }

  /**
   * 添加消息到对话
   */
  async addMessage(conversationId: string, messageType: string, content: string): Promise<void> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      // 获取对话的消息列表
      const messagesKey = this.KEY_MESSAGES_PREFIX + conversationId;
      const messagesJson = await this.preferences.get(messagesKey, '[]') as string;
      const messages = JSON.parse(messagesJson) as Message[];
      
      // 添加新消息
      const newMessage: Message = {
        messageId: this.generateMessageId(),
        messageType: messageType,
        content: content,
        createdAt: Date.now()
      };
      messages.push(newMessage);
      
      // 保存消息列表
      await this.preferences.put(messagesKey, JSON.stringify(messages));
      
      // 更新对话信息
      await this.updateConversationLastMessage(conversationId, content, messages.length);
      
      await this.preferences.flush();
      
      console.info('[ConversationStorage] 添加消息成功 - 对话ID:', conversationId, '类型:', messageType);
    } catch (error) {
      console.error('[ConversationStorage] 添加消息失败:', JSON.stringify(error));
      throw error;
    }
  }

  /**
   * 获取对话详情（包含消息）
   */
  async getConversationDetail(conversationId: string): Promise<ConversationDetail | null> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      // 获取对话基本信息
      const conversations = await this.getAllConversations();
      const conversation = conversations.find(c => c.conversationId === conversationId);
      
      if (!conversation) {
        console.warn('[ConversationStorage] 对话不存在 - ID:', conversationId);
        return null;
      }

      // 获取对话消息
      const messagesKey = this.KEY_MESSAGES_PREFIX + conversationId;
      const messagesJson = await this.preferences.get(messagesKey, '[]') as string;
      const messages = JSON.parse(messagesJson) as Message[];
      
      const detail: ConversationDetail = {
        ...conversation,
        messages: messages
      };
      
      console.info('[ConversationStorage] 获取对话详情成功 - ID:', conversationId, '消息数:', messages.length);
      return detail;
    } catch (error) {
      console.error('[ConversationStorage] 获取对话详情失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 更新对话标题
   */
  async updateConversationTitle(conversationId: string, title: string): Promise<void> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      const conversations = await this.getAllConversations();
      const conversation = conversations.find(c => c.conversationId === conversationId);
      
      if (conversation) {
        conversation.title = title;
        await this.preferences.put(this.KEY_CONVERSATIONS, JSON.stringify(conversations));
        await this.preferences.flush();
        console.info('[ConversationStorage] 更新对话标题成功 - ID:', conversationId, '新标题:', title);
      }
    } catch (error) {
      console.error('[ConversationStorage] 更新对话标题失败:', JSON.stringify(error));
      throw error;
    }
  }

  /**
   * 更新对话的最后消息和消息数量
   */
  private async updateConversationLastMessage(conversationId: string, lastMessage: string, messageCount: number): Promise<void> {
    try {
      const conversations = await this.getAllConversations();
      const conversation = conversations.find(c => c.conversationId === conversationId);
      
      if (conversation) {
        conversation.lastMessage = lastMessage.length > 50 ? lastMessage.substring(0, 50) + '...' : lastMessage;
        conversation.messageCount = messageCount;
        conversation.lastActiveAt = Date.now();
        
        await this.preferences!.put(this.KEY_CONVERSATIONS, JSON.stringify(conversations));
      }
    } catch (error) {
      console.error('[ConversationStorage] 更新对话最后消息失败:', JSON.stringify(error));
    }
  }

  /**
   * 清空所有对话
   */
  async clearAll(): Promise<void> {
    try {
      if (!this.preferences) {
        throw new Error('Preferences未初始化');
      }

      await this.preferences.clear();
      await this.preferences.flush();
      console.info('[ConversationStorage] 清空所有对话成功');
    } catch (error) {
      console.error('[ConversationStorage] 清空所有对话失败:', JSON.stringify(error));
      throw error;
    }
  }

  /**
   * 生成对话ID
   */
  private generateConversationId(): string {
    return 'conv_' + Date.now().toString(36) + Math.random().toString(36).substr(2, 9);
  }

  /**
   * 生成消息ID
   */
  private generateMessageId(): string {
    return 'msg_' + Date.now().toString(36) + Math.random().toString(36).substr(2, 9);
  }
}
