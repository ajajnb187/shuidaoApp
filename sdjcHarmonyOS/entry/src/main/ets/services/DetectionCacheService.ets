// 检测结果缓存服务 - 基于HarmonyOS本地存储
import { BusinessError } from '@ohos.base';
import { DetectionResult, ChatMessage, MessageType } from '../models/DetectionModel';
import { DateUtils } from '../utils/CommonUtils';
import preferences from '@ohos.data.preferences';
import { common } from '@kit.AbilityKit';

// 缓存的检测记录接口
export interface CachedDetectionRecord {
  id: string;
  detectionId: string;
  imageUri: string;
  detectionResult: DetectionResult;
  aiDiagnosis: string; // AI完整诊断内容
  chatMessages: ChatMessage[]; // 完整聊天记录
  timestamp: number;
  createdAt: string; // 格式化的创建时间
}

// 缓存统计信息接口
export interface CacheStatsInfo {
  count: number;
  oldestDate: string;
  newestDate: string;
}

// 首页显示格式接口
export interface HomeDetectionFormat {
  id: string;
  diseaseType: string;
  severity: string;
  date: string;
  confidence: number;
  recordId: string;
}

// 检测记录缓存服务
export class DetectionCacheService {
  private static instance: DetectionCacheService;
  private readonly CACHE_KEY = 'detection_records_cache';
  private readonly MAX_RECORDS = 3; // 最多保存3条记录
  private readonly PREF_NAME = 'DetectionCache';

  static getInstance(): DetectionCacheService {
    if (!DetectionCacheService.instance) {
      DetectionCacheService.instance = new DetectionCacheService();
    }
    return DetectionCacheService.instance;
  }

  // 获取preferences实例
  private async getPreferences(): Promise<preferences.Preferences> {
    const context = getContext() as common.UIAbilityContext;
    return await preferences.getPreferences(context, this.PREF_NAME);
  }

  /**
   * 添加检测记录到缓存
   */
  async addDetectionRecord(
    imageUri: string,
    detectionResult: DetectionResult,
    aiDiagnosis: string,
    chatMessages: ChatMessage[]
  ): Promise<void> {
    try {
      console.info('[DetectionCache] 准备添加检测记录到缓存');
      
      // 创建缓存记录
      const record: CachedDetectionRecord = {
        id: this.generateRecordId(),
        detectionId: detectionResult.detectionId,
        imageUri: imageUri,
        detectionResult: detectionResult,
        aiDiagnosis: aiDiagnosis,
        chatMessages: chatMessages,
        timestamp: Date.now(),
        createdAt: DateUtils.formatDate(new Date())
      };

      // 获取现有记录
      const existingRecords = await this.getDetectionRecords();
      
      // 添加新记录到开头
      const updatedRecords = [record, ...existingRecords];
      
      // 限制记录数量，保留最新的3条
      const limitedRecords = updatedRecords.slice(0, this.MAX_RECORDS);
      
      // 保存到本地存储
      await this.saveRecordsToStorage(limitedRecords);
      
      console.info(`[DetectionCache] 检测记录已添加到缓存，当前记录数: ${limitedRecords.length}`);
      console.info(`[DetectionCache] 记录ID: ${record.id}`);
      
    } catch (error) {
      console.error('[DetectionCache] 添加检测记录失败:', error);
      throw new Error('保存检测记录失败');
    }
  }

  /**
   * 获取所有缓存的检测记录
   */
  async getDetectionRecords(): Promise<CachedDetectionRecord[]> {
    try {
      console.info('[DetectionCache] 从缓存获取检测记录');
      
      // 从preferences读取
      const pref = await this.getPreferences();
      const cachedData = pref.getSync(this.CACHE_KEY, '') as string;
      
      if (!cachedData) {
        console.info('[DetectionCache] 缓存为空，返回空数组');
        return [];
      }

      const records: CachedDetectionRecord[] = JSON.parse(cachedData);
      console.info(`[DetectionCache] 获取到 ${records.length} 条缓存记录`);
      
      // 按时间戳倒序排列（最新的在前）
      return records.sort((a, b) => b.timestamp - a.timestamp);
      
    } catch (error) {
      console.error('[DetectionCache] 获取检测记录失败:', error);
      return [];
    }
  }

  /**
   * 根据ID获取特定检测记录
   */
  async getDetectionRecordById(recordId: string): Promise<CachedDetectionRecord | null> {
    try {
      console.info(`[DetectionCache] 根据ID获取检测记录: ${recordId}`);
      
      const records = await this.getDetectionRecords();
      const record = records.find(r => r.id === recordId);
      
      if (record) {
        console.info(`[DetectionCache] 找到记录: ${record.detectionId}`);
      } else {
        console.warn(`[DetectionCache] 未找到记录: ${recordId}`);
      }
      
      return record || null;
      
    } catch (error) {
      console.error('[DetectionCache] 获取特定记录失败:', error);
      return null;
    }
  }

  /**
   * 清理所有缓存记录
   */
  async clearAllRecords(): Promise<void> {
    try {
      console.info('[DetectionCache] 清理所有缓存记录');
      
      const pref = await this.getPreferences();
      await pref.delete(this.CACHE_KEY);
      await pref.flush();
      console.info('[DetectionCache] 缓存记录已清理完成');
      
    } catch (error) {
      console.error('[DetectionCache] 清理缓存失败:', error);
      throw new Error('清理缓存失败');
    }
  }

  /**
   * 获取缓存统计信息
   */
  async getCacheStats(): Promise<CacheStatsInfo> {
    try {
      const records = await this.getDetectionRecords();
      
      if (records.length === 0) {
        const emptyStats: CacheStatsInfo = {
          count: 0,
          oldestDate: '',
          newestDate: ''
        };
        return emptyStats;
      }

      const sortedRecords = records.sort((a, b) => a.timestamp - b.timestamp);
      
      const stats: CacheStatsInfo = {
        count: records.length,
        oldestDate: sortedRecords[0].createdAt,
        newestDate: sortedRecords[sortedRecords.length - 1].createdAt
      };
      return stats;
      
    } catch (error) {
      console.error('[DetectionCache] 获取缓存统计失败:', error);
      const errorStats: CacheStatsInfo = {
        count: 0,
        oldestDate: '',
        newestDate: ''
      };
      return errorStats;
    }
  }

  /**
   * 保存记录数组到本地存储
   */
  private async saveRecordsToStorage(records: CachedDetectionRecord[]): Promise<void> {
    try {
      const jsonData = JSON.stringify(records);
      const pref = await this.getPreferences();
      await pref.put(this.CACHE_KEY, jsonData);
      await pref.flush();
      console.info(`[DetectionCache] 已保存 ${records.length} 条记录到本地存储`);
      
    } catch (error) {
      console.error('[DetectionCache] 保存记录到本地存储失败:', error);
      throw new Error('保存记录失败');
    }
  }

  /**
   * 生成记录ID
   */
  private generateRecordId(): string {
    const timestamp = Date.now().toString(36);
    const random = Math.random().toString(36).substr(2, 6);
    return `record_${timestamp}_${random}`;
  }

  /**
   * 将检测记录转换为首页显示格式
   */
  convertToHomeFormat(record: CachedDetectionRecord): HomeDetectionFormat {
    // 获取最主要的病害（置信度最高的）
    const mainDisease = record.detectionResult.detectedDiseases.length > 0 
      ? record.detectionResult.detectedDiseases[0]
      : null;
    
    const homeFormat: HomeDetectionFormat = {
      id: record.id,
      diseaseType: mainDisease?.name || '未知病害',
      severity: mainDisease?.severity || 'unknown',
      date: record.createdAt,
      confidence: mainDisease?.confidence || 0,
      recordId: record.id // 用于详情查看
    };
    return homeFormat;
  }

  /**
   * 格式化AI诊断内容为显示文本
   */
  formatAIDiagnosisForDisplay(diagnosis: string): string {
    try {
      // 如果诊断内容太长，进行适当截取
      if (diagnosis.length > 500) {
        return diagnosis.substring(0, 500) + '...\n\n[点击查看完整诊断内容]';
      }
      return diagnosis;
    } catch (error) {
      console.error('[DetectionCache] 格式化AI诊断失败:', error);
      return '诊断内容格式化失败';
    }
  }
}
