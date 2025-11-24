// 农事活动提醒服务
import notificationManager from '@ohos.notificationManager';
import vibrator from '@ohos.vibrator';
import { BusinessError } from '@ohos.base';
import { FarmActivityInfo } from '../models/FarmModel';
import { ApiService } from './ApiService';

export class ReminderService {
  private static instance: ReminderService;
  private activeTimers: Map<string, number> = new Map(); // 存储活动的定时器ID

  private constructor() {}

  public static getInstance(): ReminderService {
    if (!ReminderService.instance) {
      ReminderService.instance = new ReminderService();
    }
    return ReminderService.instance;
  }

  /**
   * 为农事活动设置定时提醒（像闹钟一样）
   * @param activity 农事活动信息
   */
  public scheduleReminder(activity: FarmActivityInfo): void {
    if (!activity.reminderTime || !activity.id) {
      return;
    }

    try {
      // 解析提醒时间
      const reminderDate = this.parseReminderTime(activity.reminderTime);
      if (!reminderDate) {
        console.error('[ReminderService] 提醒时间格式错误:', activity.reminderTime);
        return;
      }

      // 计算距离提醒时间的毫秒数
      const now = new Date().getTime();
      const reminderTime = reminderDate.getTime();
      const delay = reminderTime - now;

      // 如果时间已过，不设置提醒
      if (delay <= 0) {
        console.info('[ReminderService] ⏰ 提醒时间已过，跳过:', activity.title);
        return;
      }

      // 取消该活动的旧定时器（如果存在）
      this.cancelReminder(activity.id);

      // 设置新的定时器
      const timerId = setTimeout(() => {
        console.info('[ReminderService] ⏰ 定时器触发，准备发送提醒:', activity.title);
        this.triggerReminder(activity);
        this.activeTimers.delete(activity.id);
      }, delay);

      // 保存定时器ID
      this.activeTimers.set(activity.id, timerId);

      console.info('[ReminderService] ✅ 提醒已设置:', activity.title);
      console.info('[ReminderService] ⏱️ 将在', Math.round(delay / 1000), '秒后触发');
    } catch (error) {
      console.error('[ReminderService] ❌ 设置提醒失败:', error);
    }
  }

  /**
   * 取消指定活动的提醒
   * @param activityId 活动ID
   */
  public cancelReminder(activityId: string): void {
    const timerId = this.activeTimers.get(activityId);
    if (timerId) {
      clearTimeout(timerId);
      this.activeTimers.delete(activityId);
      console.info('[ReminderService] 🗑️ 提醒已取消:', activityId);
    }
  }

  /**
   * 取消所有提醒
   */
  public cancelAllReminders(): void {
    this.activeTimers.forEach((timerId) => {
      clearTimeout(timerId);
    });
    this.activeTimers.clear();
    console.info('[ReminderService] 🗑️ 所有提醒已取消');
  }

  /**
   * 批量设置提醒
   * @param activities 活动列表
   */
  public scheduleMultipleReminders(activities: FarmActivityInfo[]): void {
    console.info('[ReminderService] 📋 批量设置提醒，共', activities.length, '个活动');
    let scheduled = 0;
    
    for (const activity of activities) {
      if (activity.reminderTime && !activity.completed) {
        this.scheduleReminder(activity);
        scheduled++;
      }
    }
    
    console.info('[ReminderService] ✅ 成功设置', scheduled, '个提醒');
  }

  /**
   * 触发提醒：发送通知（带声音和振动）并标记活动为已完成
   */
  private async triggerReminder(activity: FarmActivityInfo): Promise<void> {
    try {
      console.info('[ReminderService] 🔔 触发提醒:', activity.title);
      
      // 发送带声音和振动的通知
      await this.sendNotificationWithSoundAndVibration(
        `🌾 农事提醒：${activity.title}`,
        activity.description || '请及时处理农事活动'
      );
      
      console.info('[ReminderService] ✅ 提醒已触发成功');
      
      // 自动标记活动为已完成
      await this.markActivityAsCompleted(activity);
    } catch (error) {
      console.error('[ReminderService] ❌ 触发提醒失败:', error);
    }
  }

  /**
   * 标记活动为已完成
   */
  private async markActivityAsCompleted(activity: FarmActivityInfo): Promise<void> {
    try {
      if (!activity.id) {
        console.warn('[ReminderService] 活动ID为空，无法标记为已完成');
        return;
      }
      
      console.info('[ReminderService] 📝 标记活动为已完成:', activity.title);
      
      const apiService = ApiService.getInstance();
      const response = await apiService.updateFarmActivity(
        activity.id.toString(),
        {
          id: activity.id.toString(),
          title: activity.title,
          type: activity.type,
          activityDate: activity.activityDate,
          description: activity.description || '',
          location: activity.location,
          cost: activity.cost,
          notes: activity.notes,
          reminderTime: activity.reminderTime,
          completed: true // 标记为已完成
        }
      );
      
      if (response.success) {
        console.info('[ReminderService] ✅ 活动已标记为已完成');
      } else {
        console.error('[ReminderService] ❌ 标记活动失败:', response.message);
      }
    } catch (error) {
      console.error('[ReminderService] ❌ 标记活动为已完成时出错:', error);
    }
  }

  /**
   * 发送带声音和振动的通知
   */
  private async sendNotificationWithSoundAndVibration(title: string, content: string): Promise<void> {
    try {
      console.info('[ReminderService] 🔔 准备发送通知（声音+振动）');
      
      // 先确保通知slot已创建并启用声音
      await this.ensureNotificationSlot();
      
      const notificationRequest: notificationManager.NotificationRequest = {
        id: Date.now(),
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: content
          }
        },
        deliveryTime: new Date().getTime(),
        // 在真机上会显示横幅通知（模拟器不支持）
        showDeliveryTime: true
      };

      await notificationManager.publish(notificationRequest);
      console.info('[ReminderService] ✅ 通知已发送');
      
      // 主动触发振动，确保用户能感知
      await this.triggerVibration();
    } catch (error) {
      console.error('[ReminderService] ❌ 发送通知失败:', error);
    }
  }

  /**
   * 触发设备振动
   */
  private async triggerVibration(): Promise<void> {
    try {
      // 振动1秒
      vibrator.vibrate(1000);
      console.info('[ReminderService] 📳 振动已触发');
    } catch (error) {
      console.error('[ReminderService] ❌ 振动失败:', error);
    }
  }

  /**
   * 确保通知slot已创建并启用声音
   */
  private async ensureNotificationSlot(): Promise<void> {
    try {
      // HarmonyOS会自动使用默认通知slot配置
      // 这里只是一个占位方法，实际不需要手动创建slot
      console.info('[ReminderService] 使用默认通知配置');
    } catch (error) {
      console.error('[ReminderService] ❌ 通知配置失败:', error);
    }
  }

  /**
   * 解析提醒时间字符串为Date对象
   * @param timeStr 格式: yyyy-MM-dd HH:mm
   */
  private parseReminderTime(timeStr: string): Date | null {
    try {
      const parts = timeStr.split(' ');
      if (parts.length !== 2) {
        return null;
      }

      const dateParts = parts[0].split('-');
      const timeParts = parts[1].split(':');

      if (dateParts.length !== 3 || timeParts.length !== 2) {
        return null;
      }

      const year = parseInt(dateParts[0]);
      const month = parseInt(dateParts[1]) - 1; // 月份从0开始
      const day = parseInt(dateParts[2]);
      const hour = parseInt(timeParts[0]);
      const minute = parseInt(timeParts[1]);

      return new Date(year, month, day, hour, minute, 0);
    } catch (error) {
      console.error('[ReminderService] 解析时间失败:', error);
      return null;
    }
  }

  /**
   * 发送即时通知（不是定时提醒）
   */
  public async sendNotification(title: string, content: string): Promise<void> {
    try {
      const notificationRequest: notificationManager.NotificationRequest = {
        id: Date.now(),
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: content
          }
        }
      };

      await notificationManager.publish(notificationRequest);
      console.info('[ReminderService] ✅ 通知发送成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error('[ReminderService] ❌ 发送通知失败:', err.code, err.message);
    }
  }
}
