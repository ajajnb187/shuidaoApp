// 应用常量定义

// 颜色常量
export class Colors {
  static readonly PRIMARY = '#2E7D32';           // 主色调（绿色）
  static readonly PRIMARY_LIGHT = '#4CAF50';     // 浅主色
  static readonly PRIMARY_DARK = '#1B5E20';      // 深主色
  static readonly SECONDARY = '#FF9800';         // 辅助色（橙色）
  static readonly ACCENT = '#FFC107';            // 强调色（黄色）
  
  static readonly SUCCESS = '#4CAF50';           // 成功色
  static readonly WARNING = '#FF9800';          // 警告色
  static readonly ERROR = '#F44336';            // 错误色
  static readonly INFO = '#2196F3';             // 信息色
  
  static readonly TEXT_PRIMARY = '#212121';     // 主要文本
  static readonly TEXT_SECONDARY = '#757575';   // 次要文本
  static readonly TEXT_DISABLED = '#BDBDBD';    // 禁用文本
  
  static readonly BACKGROUND = '#FAFAFA';       // 背景色
  static readonly SURFACE = '#FFFFFF';          // 表面色
  static readonly DIVIDER = '#E0E0E0';          // 分割线
  static readonly BORDER = '#E0E0E0';           // 边框色
}

// 字体大小常量
export class FontSizes {
  static readonly TINY = 10;
  static readonly EXTRA_SMALL = 10;
  static readonly SMALL = 12;
  static readonly NORMAL = 14;
  static readonly MEDIUM = 16;
  static readonly LARGE = 18;
  static readonly EXTRA_LARGE = 20;
  static readonly TITLE = 24;
  static readonly HEADING = 28;
}

// 间距常量
export class Spacing {
  static readonly EXTRA_SMALL = 4;
  static readonly SMALL = 8;
  static readonly NORMAL = 12;
  static readonly MEDIUM = 16;
  static readonly LARGE = 20;
  static readonly EXTRA_LARGE = 24;
  static readonly HUGE = 32;
}

// 圆角常量
export class BorderRadius {
  static readonly SMALL = 4;
  static readonly NORMAL = 8;
  static readonly MEDIUM = 12;
  static readonly LARGE = 16;
  static readonly EXTRA_LARGE = 20;
  static readonly CIRCLE = 50;
}

// 动画时长常量
export class AnimationDuration {
  static readonly FAST = 150;
  static readonly NORMAL = 300;
  static readonly SLOW = 500;
}

// 类型定义
export interface DiseaseTypeConfig {
  name: string;
  color: string;
}

export interface SeverityLevelConfig {
  name: string;
  color: string;
}

export interface ActivityTypeConfig {
  name: string;
  icon: string;
  color: string;
}

export interface PostTypeConfig {
  name: string;
  color: string;
}

// 业务常量
export class BusinessConstants {
  // 图片选择
  static readonly MAX_IMAGE_COUNT: number = 5;
  static readonly SUPPORTED_IMAGE_TYPES: string[] = ['jpg', 'jpeg', 'png', 'webp'];
  
  // 病虫害类型
  static readonly DISEASE_TYPES: Record<string, DiseaseTypeConfig> = {
    'BLAST': { name: '稻瘟病', color: '#F44336' },
    'WHITE_SPOT': { name: '白斑病', color: '#FF9800' },
    'DONGELU': { name: '东格鲁病', color: '#9C27B0' },
    'LEAF_ROLLER': { name: '稻纵卷叶螟', color: '#607D8B' }
  };
  
  // 严重程度
  static readonly SEVERITY_LEVELS: Record<string, SeverityLevelConfig> = {
    'light': { name: '轻度', color: '#4CAF50' },
    'moderate': { name: '中度', color: '#FF9800' },
    'severe': { name: '重度', color: '#F44336' }
  };
  
  // 农事活动类型
  static readonly FARM_ACTIVITY_TYPES: Record<string, ActivityTypeConfig> = {
    'seeding': { name: '播种', icon: '🌱', color: '#4CAF50' },
    'fertilizing': { name: '施肥', icon: '🌿', color: '#8BC34A' },
    'watering': { name: '浇水', icon: '💧', color: '#2196F3' },
    'spraying': { name: '喷药', icon: '💨', color: '#FF9800' },
    'harvesting': { name: '收获', icon: '🌾', color: '#FFC107' },
    'weeding': { name: '除草', icon: '🌱', color: '#795548' },
    'other': { name: '其他', icon: '📝', color: '#9E9E9E' }
  };
  
  // 帖子类型
  static readonly POST_TYPES: Record<string, PostTypeConfig> = {
    'experience': { name: '经验分享', color: '#4CAF50' },
    'question': { name: '问题求助', color: '#FF9800' },
    'discussion': { name: '讨论', color: '#2196F3' },
    'news': { name: '资讯', color: '#9C27B0' }
  };
}

// 路由常量
export class Routes {
  static readonly LOGIN = '/pages/auth/Login';
  static readonly REGISTER = '/pages/auth/Register';
  static readonly MAIN = '/pages/MainTabs';
  static readonly DETECTION = '/pages/detection/Detection';
  static readonly DETECTION_RESULT = '/pages/detection/DetectionResult';
  static readonly FARM_MANAGEMENT = '/pages/farm/FarmManagement';
  static readonly COMMUNITY = '/pages/community/Community';
  static readonly PROFILE = '/pages/profile/Profile';
  static readonly POST_DETAIL = '/pages/community/PostDetail';
  static readonly CREATE_POST = '/pages/community/CreatePost';
}

// 存储键常量
export class StorageKeys {
  static readonly USER_INFO = 'user_info';
  static readonly AUTH_TOKEN = 'auth_token';
  static readonly DETECTION_HISTORY = 'detection_history';
  static readonly SAVED_PLANS = 'saved_plans';
  static readonly FARM_ACTIVITIES = 'farm_activities';
  static readonly APP_SETTINGS = 'app_settings';
}

// API端点常量
export class ApiEndpoints {
  static readonly BASE_URL = 'http://localhost:8080/api';
  
  // 用户相关
  static readonly LOGIN = '/auth/login';
  static readonly REGISTER = '/auth/register';
  static readonly USER_PROFILE = '/user/profile';
  
  // 检测相关
  static readonly DETECT_DISEASE = '/detection/detect';
  static readonly DETECTION_HISTORY = '/detection/history';
  
  // 农事管理
  static readonly FARM_ACTIVITIES = '/farm/activities';
  static readonly FARM_REMINDERS = '/farm/reminders';
  
  // 社区相关
  static readonly POSTS = '/community/posts';
  static readonly COMMENTS = '/community/comments';
  static readonly LIKE_POST = '/community/like';
}
