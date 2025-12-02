import preferences from '@ohos.data.preferences';
import { common } from '@kit.AbilityKit';

// 用户模型定义（匹配后端UserVO - 简化版）
export interface User {
  id: number;
  username: string;
  nickname: string;
  avatar?: string;
  phone?: string;
  email?: string;
  address?: string; // 用户地址（城市）
  createTime: string; // 创建时间
  stats?: UserStats; // 用户统计信息
}

// 用户统计信息（匹配后端UserStatsVO - 简化版）
export interface UserStats {
  loginCount: number;          // 登录次数
  lastLoginTime?: string;      // 最后登录时间
}

// 登录请求模型
export interface LoginRequest {
  username: string;
  password: string;
}

// 注册请求模型（匹配后端RegisterRequest）
export interface RegisterRequest {
  username: string;      // 用户名（3-20位，只能包含字母、数字、下划线）
  password: string;      // 密码（6-20位）
  nickname: string;      // 昵称（最多20位）
  phone?: string;        // 手机号（可选，11位数字）
  email?: string;        // 邮箱（可选，有效邮箱格式）
  address?: string;      // 地址（可选，城市名称）
}

// 登录响应模型（匹配后端LoginResponse）
export interface LoginResponse {
  token: string;
  user: User;
}

// 更新资料请求模型
export interface UpdateProfileRequest {
  nickname?: string;
  phone?: string;
  email?: string;
  address?: string;
  avatar?: string;
}

// 修改密码请求模型
export interface ChangePasswordRequest {
  oldPassword: string;
  newPassword: string;
}

// 华为账号登录请求模型
export interface HuaweiAccountLoginRequest {
  authorizationCode: string;  // 华为账号授权码
  idToken?: string;           // ID Token (可选)
  openId: string;             // OpenID
  unionId: string;            // UnionID
  displayName: string;        // 用户显示名称
  avatarUrl?: string;         // 头像URL
  email?: string;             // 邮箱
}

// 用户状态管理 - 增强版
export class UserManager {
  private static instance: UserManager;
  private currentUser: User | null = null;
  private authToken: string | null = null;
  private isLoggedIn: boolean = false;
  private preferencesStore: preferences.Preferences | null = null;
  
  // 存储键名
  private static readonly PREF_NAME = 'user_prefs';
  private static readonly KEY_USER_DATA = 'user_data';
  private static readonly KEY_AUTH_TOKEN = 'satoken'; // 使用satoken作为key，与后端配置一致
  private static readonly KEY_IS_LOGGED_IN = 'is_logged_in';

  static getInstance(): UserManager {
    if (!UserManager.instance) {
      UserManager.instance = new UserManager();
    }
    return UserManager.instance;
  }

  // 设置登录状态（包含用户信息和token）
  async setLoginData(user: User, token: string): Promise<void> {
    console.info('[UserManager] 开始设置登录数据:', user.username, 'Token长度:', token.length);
    this.currentUser = user;
    this.authToken = token;
    this.isLoggedIn = true;
    
    try {
      await this.saveToStorage();
      console.info('[UserManager] 用户登录成功并已保存到本地存储:', user.username);
    } catch (error) {
      console.error('[UserManager] 保存登录数据失败:', error);
    }
  }

  // 设置当前用户
  async setCurrentUser(user: User): Promise<void> {
    console.info('[UserManager] 开始设置当前用户:', user.username);
    this.currentUser = user;
    this.isLoggedIn = true;
    
    try {
      await this.saveToStorage();
      console.info('[UserManager] 当前用户信息已更新并保存:', user.username);
    } catch (error) {
      console.error('[UserManager] 保存用户信息失败:', error);
    }
  }

  // 设置认证token
  async setToken(token: string): Promise<void> {
    console.info('[UserManager] 开始设置认证Token，长度:', token.length);
    this.authToken = token;
    
    try {
      await this.saveToStorage();
      console.info('[UserManager] Token已更新并保存');
    } catch (error) {
      console.error('[UserManager] 保存Token失败:', error);
    }
  }

  // 获取当前用户
  getCurrentUser(): User | null {
    return this.currentUser;
  }

  // 获取认证token
  getToken(): string | null {
    return this.authToken;
  }


  // 登出
  async logout(): Promise<void> {
    console.info('[UserManager] 开始用户登出流程');
    const currentUsername = this.currentUser?.username || '未知用户';
    
    this.currentUser = null;
    this.authToken = null;
    this.isLoggedIn = false;
    
    try {
      await this.clearStorage();
      console.info('[UserManager] ✅ 用户登出完成:', currentUsername, '(SaToken已清除)');
    } catch (error) {
      console.error('[UserManager] 清除存储数据失败:', error);
    }
  }

  // 检查是否已登录
  isUserLoggedIn(): boolean {
    const hasUser = this.currentUser !== null;
    const hasToken = this.authToken !== null;
    const isMarkedLoggedIn = this.isLoggedIn;
    
    const result = isMarkedLoggedIn && hasUser && hasToken;
    
    console.info('[UserManager] 登录状态检查:',
      `用户=${hasUser ? this.currentUser?.username : 'null'}`,
      `Token=${hasToken ? this.authToken?.substring(0, 8) + '...' : 'null'}`,
      `标记=${isMarkedLoggedIn}`,
      `结果=${result}`);
    
    return result;
  }

  // 更新用户信息
  async updateUserInfo(updates: Partial<User>): Promise<void> {
    if (this.currentUser) {
      console.info('[UserManager] 开始更新用户信息:', updates);
      
      // ArkTS 不支持对象展开运算符，使用手动合并
      const updatedUser: User = {
        id: updates.id !== undefined ? updates.id : this.currentUser.id,
        username: updates.username !== undefined ? updates.username : this.currentUser.username,
        nickname: updates.nickname !== undefined ? updates.nickname : this.currentUser.nickname,
        avatar: updates.avatar !== undefined ? updates.avatar : this.currentUser.avatar,
        phone: updates.phone !== undefined ? updates.phone : this.currentUser.phone,
        email: updates.email !== undefined ? updates.email : this.currentUser.email,
        address: updates.address !== undefined ? updates.address : this.currentUser.address,
        createTime: updates.createTime !== undefined ? updates.createTime : this.currentUser.createTime,
        stats: updates.stats !== undefined ? updates.stats : this.currentUser.stats
      };
      this.currentUser = updatedUser;
      
      try {
        await this.saveToStorage();
        console.info('[UserManager] 用户信息更新完成:', updates);
      } catch (error) {
        console.error('[UserManager] 保存更新的用户信息失败:', error);
      }
    } else {
      console.warn('[UserManager] 无法更新用户信息：当前用户为空');
    }
  }

  // 保存到本地存储
  private async saveToStorage(): Promise<void> {
    console.info('[UserManager] 开始保存用户数据到本地存储');
    console.info('[UserManager] 当前状态:', 
      `用户=${this.currentUser?.username || 'null'}`,
      `Token长度=${this.authToken?.length || 0}`,
      `登录标记=${this.isLoggedIn}`);
    
    try {
      await this.ensurePreferencesStore();
      
      if (this.preferencesStore) {
        // 保存用户数据
        if (this.currentUser) {
          const userDataStr = JSON.stringify(this.currentUser);
          await this.preferencesStore.put(UserManager.KEY_USER_DATA, userDataStr);
          console.info('[UserManager] 用户数据已保存，长度:', userDataStr.length);
        } else {
          // 清除用户数据
          await this.preferencesStore.delete(UserManager.KEY_USER_DATA);
          console.info('[UserManager] 用户数据已清除');
        }
        
        // 保存认证token
        if (this.authToken) {
          await this.preferencesStore.put(UserManager.KEY_AUTH_TOKEN, this.authToken);
          console.info('[UserManager] Token已保存，长度:', this.authToken.length);
        } else {
          // 清除token
          await this.preferencesStore.delete(UserManager.KEY_AUTH_TOKEN);
          console.info('[UserManager] Token已清除');
        }
        
        // 保存登录状态
        await this.preferencesStore.put(UserManager.KEY_IS_LOGGED_IN, this.isLoggedIn);
        console.info('[UserManager] 登录状态已保存:', this.isLoggedIn);
        
        // 刷新到磁盘
        await this.preferencesStore.flush();
        
        console.info('[UserManager] 所有用户数据已成功保存并刷新到磁盘');
      } else {
        console.warn('[UserManager] PreferencesStore未初始化，数据仅保存在内存中');
        // 不抛出错误，允许应用继续运行
      }
    } catch (error) {
      console.error('[UserManager] 保存用户数据失败:', error);
      console.warn('[UserManager] 数据保存失败，但应用将继续运行（内存模式）');
      // 不抛出错误，允许应用继续运行
    }
  }

  // 从本地存储加载
  private async loadFromStorage(): Promise<void> {
    console.info('[UserManager] 开始从本地存储加载用户数据');
    
    try {
      await this.ensurePreferencesStore();
      
      if (this.preferencesStore) {
        console.info('[UserManager] PreferencesStore已初始化，开始加载数据');
        
        // 加载用户数据
        const userDataStr = await this.preferencesStore.get(UserManager.KEY_USER_DATA, '') as string;
        console.info('[UserManager] 加载用户数据字符串，长度:', userDataStr.length);
        
        if (userDataStr) {
          try {
            this.currentUser = JSON.parse(userDataStr) as User;
            console.info('[UserManager] 成功解析用户数据:', this.currentUser.username, 'ID:', this.currentUser.id);
          } catch (parseError) {
            console.error('[UserManager] 解析用户数据失败:', parseError);
            this.currentUser = null;
          }
        } else {
          console.info('[UserManager] 没有找到保存的用户数据');
          this.currentUser = null;
        }
        
        // 加载认证token
        const tokenValue = await this.preferencesStore.get(UserManager.KEY_AUTH_TOKEN, '') as string;
        this.authToken = tokenValue || null;
        console.info('[UserManager] 加载Token，长度:', this.authToken?.length || 0);
        
        // 加载登录状态
        this.isLoggedIn = await this.preferencesStore.get(UserManager.KEY_IS_LOGGED_IN, false) as boolean;
        console.info('[UserManager] 加载登录状态:', this.isLoggedIn);
        
        // 验证数据完整性
        const hasUser = this.currentUser !== null;
        const hasToken = this.authToken !== null;
        const hasLoginFlag = this.isLoggedIn;
        
        console.info('[UserManager] 数据完整性检查:',
          `用户=${hasUser}`,
          `Token=${hasToken}`,
          `登录标记=${hasLoginFlag}`);
        
        if (hasUser && hasToken && hasLoginFlag) {
          console.info('[UserManager] ✅ 从本地存储成功恢复登录状态:', 
            this.currentUser!.username, 
            'SaToken:', this.authToken!.substring(0, 10) + '...');
        } else {
          console.info('[UserManager] ❌ 登录数据不完整，无法恢复登录状态');
          // 如果数据不完整，清理所有状态
          this.currentUser = null;
          this.authToken = null;
          this.isLoggedIn = false;
        }
      } else {
        console.error('[UserManager] PreferencesStore为空，无法加载数据');
      }
    } catch (error) {
      console.error('[UserManager] 加载用户数据失败:', error);
      // 加载失败时清理状态
      this.currentUser = null;
      this.authToken = null;
      this.isLoggedIn = false;
    }
  }

  // 清除本地存储
  private async clearStorage(): Promise<void> {
    try {
      await this.ensurePreferencesStore();
      
      if (this.preferencesStore) {
        await this.preferencesStore.delete(UserManager.KEY_USER_DATA);
        await this.preferencesStore.delete(UserManager.KEY_AUTH_TOKEN);
        await this.preferencesStore.delete(UserManager.KEY_IS_LOGGED_IN);
        await this.preferencesStore.flush();
        
        console.info('[UserManager] ✅ 已清除本地存储的用户数据和SaToken');
      }
    } catch (error) {
      console.error('[UserManager] 清除用户数据失败:', error);
    }
  }

  // 初始化时从存储加载数据
  async initialize(): Promise<void> {
    console.info('[UserManager] 开始初始化...');
    await this.loadFromStorage();
    console.info('[UserManager] 初始化完成');
  }
  
  // 确保preferences存储已初始化
  private async ensurePreferencesStore(): Promise<void> {
    if (!this.preferencesStore) {
      try {
        // 优先尝试从 globalThis 获取 context
        let context: common.UIAbilityContext | null = null;
        
        if (globalThis.abilityContext) {
          context = globalThis.abilityContext as common.UIAbilityContext;
          console.info('[UserManager] 从 globalThis.abilityContext 获取 context');
        } else if (globalThis.context) {
          context = globalThis.context as common.UIAbilityContext;
          console.info('[UserManager] 从 globalThis.context 获取 context');
        }
        
        if (!context) {
          console.warn('[UserManager] 无法获取有效的 context，跳过本地存储');
          // 不抛出错误，只是警告，允许继续运行（数据会保存在内存中）
          return;
        }
        
        this.preferencesStore = await preferences.getPreferences(context, UserManager.PREF_NAME);
        console.info('[UserManager] Preferences存储初始化成功');
      } catch (error) {
        console.error('[UserManager] 初始化Preferences存储失败:', error);
        // 不抛出错误，允许应用继续运行，只是数据不会持久化
        console.warn('[UserManager] 将使用内存模式，数据不会持久化');
      }
    }
  }
}






