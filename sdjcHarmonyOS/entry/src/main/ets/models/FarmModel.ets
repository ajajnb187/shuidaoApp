// 农事管理相关模型

// 农事活动类型
export enum FarmActivityType {
  SEEDING = 'seeding',        // 播种
  FERTILIZING = 'fertilizing', // 施肥
  WATERING = 'watering',      // 浇水
  SPRAYING = 'spraying',      // 喷药
  HARVESTING = 'harvesting',  // 收获
  WEEDING = 'weeding',        // 除草
  OTHER = 'other'             // 其他
}

// 农事活动
export interface FarmActivity {
  id: string;
  type: FarmActivityType;
  title: string;
  description: string;
  date: string;
  location?: string;
  weather?: string;
  cost?: number;
  materials?: string[];
  photos?: string[];
  notes?: string;
  completed: boolean;
}

// 农事提醒
export interface FarmReminder {
  id: string;
  title: string;
  description: string;
  scheduledDate: string;
  activityType: FarmActivityType;
  isRepeating: boolean;
  repeatInterval?: 'daily' | 'weekly' | 'monthly';
  enabled: boolean;
}

// 农田信息
export interface FarmField {
  id: string;
  name: string;
  area: number; // 面积（亩）
  location: string;
  cropType: string;
  plantingDate?: string;
  expectedHarvestDate?: string;
  notes?: string;
}

// 月度活动统计
export interface MonthlyActivity {
  month: string;
  count: number;
}

// 农事统计
export interface FarmStatistics {
  totalActivities: number;
  completedActivities: number;
  totalCost: number;
  activitiesByType: Record<string, number>;
  monthlyActivities: MonthlyActivity[];
}

// 农药信息
export interface Pesticide {
  id: string;
  name: string; // 农药名称
  type: string; // 农药类型
  ingredient?: string; // 主要成分
  targetPests: string; // 适用病虫害
  unitPrice: number; // 单价
  specification: string; // 规格
  dosage: string; // 用法用量
  usageMethod?: string; // 使用方法
  safetyInterval?: number; // 安全间隔期
  manufacturer?: string; // 厂家
  description?: string; // 描述
  precautions?: string; // 注意事项
  recommended: boolean; // 是否推荐
  inStock: boolean; // 是否有货
  createTime: string;
}

// 成本计算结果
export interface CostCalculation {
  pesticideId: string;
  pesticideName: string;
  unitPrice: number;
  specification: string;
  dosagePerMu: number; // 每亩用量
  fieldArea: number; // 农田面积
  totalDosage: number; // 总用量
  quantity: number; // 需购买数量
  totalCost: number; // 总成本
  costPerMu: number; // 每亩成本
}

// AI推荐结果
export interface AIRecommendation {
  pesticide: Pesticide;
  costInfo: CostCalculation;
}

// AI推荐请求
export interface AIRecommendRequest {
  diseaseOrPest: string; // 病虫害名称
  fieldArea: number; // 农田面积（亩）
  budget?: number; // 预算（可选）
}

// AI推荐的单个农药信息
export interface AIRecommendedPesticide {
  pesticideId: number;
  name: string;
  reason: string;  // 推荐理由
  usage: string;  // 使用方法
  costPerMu: number;  // 每亩成本
  totalCost: number;  // 总成本
  safetyNote: string;  // 安全注意事项
  // 完整农药信息（从数据库查询）
  type?: string;
  ingredient?: string;
  targetPests?: string;
  unitPrice?: number;
  specification?: string;
  dosage?: string;
  usageMethod?: string;
  safetyInterval?: number;
  manufacturer?: string;
  description?: string;
  precautions?: string;
}

// AI推荐响应
export interface AIRecommendResponse {
  success: boolean;
  pesticides?: AIRecommendedPesticide[];  // 推荐的农药列表
  combination?: string;  // 配合使用说明
  summary?: string;  // 推荐总结
  diseaseOrPest?: string;
  fieldArea?: number;
  budget?: number;
  message?: string;
}

// 农药列表项
export interface PesticideItem {
  id: number;
  name: string;
  type: string;
  ingredient: string;
  targetPests: string;
  unitPrice: number;
  specification: string;
  dosage: string;
  usageMethod: string;
  safetyInterval: number;
  manufacturer: string;
  description: string;
  precautions: string;
  recommended: number;
  inStock: number;
}

// 农药列表响应
export interface PesticideListResponse {
  records: PesticideItem[];
  total: number;
  size: number;
  current: number;
}
// ==================== API相关接口定义 ====================


// 农事活动API接口
export interface FarmActivityInfo {
  id: string;
  type: string;
  title: string;
  description: string;
  activityDate: string;
  reminderTime?: string;  // 提醒时间，格式：yyyy-MM-dd HH:mm
  location?: string;
  cost?: number;
  notes?: string;
  completed: boolean;
  createTime: string;
}

// 创建农事活动请求
export interface FarmActivityCreateRequest {
  type: string;
  title: string;
  description: string;
  activityDate: string;
  reminderTime?: string;  // 提醒时间，格式：yyyy-MM-dd HH:mm
  location?: string;
  cost?: number;
  notes?: string;
  completed?: boolean;
}

// 更新农事活动请求
export interface FarmActivityUpdateRequest extends FarmActivityCreateRequest {
  id: string;
}

// 农事活动分页结果
export interface FarmActivityPageResult {
  records: FarmActivityInfo[];
  total: number;
  size: number;
  current: number;
  pages: number;
}

// 农事提醒API接口
export interface FarmReminderInfo {
  id: string;
  activityType: string;
  title: string;
  description: string;
  scheduledDate: string;
  isRepeating: boolean;
  repeatInterval?: string;
  enabled: boolean;
  isCompleted: boolean;
  createTime: string;
}

// 创建农事提醒请求
export interface FarmReminderCreateRequest {
  activityType: string;
  title: string;
  description: string;
  scheduledDate: string;
  isRepeating?: boolean;
  repeatInterval?: string;
  enabled?: boolean;
}


