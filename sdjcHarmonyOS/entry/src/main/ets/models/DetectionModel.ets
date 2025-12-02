// 病虫害检测相关模型

// 病虫害类型
export enum DiseaseType {
  BLAST = 'blast',                    // 稻瘟病
  WHITE_SPOT = 'white_spot',          // 白斑病
  DONGELU = 'dongelu',                // 东格鲁病
  LEAF_ROLLER = 'leaf_roller'         // 稻纵卷叶螟
}

// 检测结果
export interface DetectionResult {
  detectionId: string;
  timestamp: number;
  detectedDiseases: DetectedDisease[];
  confidence: number;
  // AI诊断和防治方案通过聊天获取
  aiDiagnosis?: string;
  aiTreatmentPlan?: string;
  // 检测图片
  imageUri?: string;      // 本地图片URI
  imageUrl?: string;      // MinIO图片URL
}

// 检测到的病虫害
export interface DetectedDisease {
  name: string;
  confidence: number;
  boundingBox: BoundingBox;
  severity: 'low' | 'medium' | 'high';
}

// 边界框
export interface BoundingBox {
  x: number;
  y: number;
  width: number;
  height: number;
}

// 分析报告
export interface AnalysisReport {
  diseaseDescription: string;
  causes: string[];
  symptoms: string[];
  riskLevel: 'low' | 'medium' | 'high';
  affectedArea: number; // 受影响面积百分比
}

// 防治方案
export interface TreatmentPlan {
  title: string;
  methods: TreatmentMethod[];
  timeline: string;
  notes: string[];
  estimatedCost?: string;
}

// 防治方法
export interface TreatmentMethod {
  type: 'chemical' | 'biological' | 'physical';
  name: string;
  description: string;
  dosage?: string;
  timing: string;
  precautions: string[];
}

// 收藏的方案
export interface SavedTreatmentPlan {
  id: string;
  treatmentPlan: TreatmentPlan;
  saveTime: string;
  notes?: string;
}

// 聊天消息类型
export enum MessageType {
  USER = 'user',
  AI = 'ai',
  SYSTEM = 'system'
}

// 聊天消息
export interface ChatMessage {
  id: string;
  type: MessageType;
  content: string;
  timestamp: number;
  isLoading?: boolean;
  imageUrl?: string;  // 🔥 检测图片URL（MinIO存储）
}

// 聊天会话
export interface ChatSession {
  sessionId: string;
  detectionId: string;
  messages: ChatMessage[];
  createdAt: number;
  lastActiveAt: number;
}

// AI请求模式
export enum AIRequestMode {
  DIAGNOSIS = 'diagnosis',  // 初始诊断模式
  CHAT = 'chat'            // 聊天对话模式
}


