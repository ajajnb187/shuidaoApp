// 通用工具类

// 日期格式化工具
export class DateUtils {
  // 格式化日期为 YYYY-MM-DD
  static formatDate(date: Date | string): string {
    const d = typeof date === 'string' ? new Date(date) : date;
    const year = d.getFullYear();
    const month = String(d.getMonth() + 1).padStart(2, '0');
    const day = String(d.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
  }

  // 格式化日期时间为 YYYY-MM-DD HH:MM
  static formatDateTime(date: Date | string): string {
    const d = typeof date === 'string' ? new Date(date) : date;
    const dateStr = DateUtils.formatDate(d);
    const hours = String(d.getHours()).padStart(2, '0');
    const minutes = String(d.getMinutes()).padStart(2, '0');
    return `${dateStr} ${hours}:${minutes}`;
  }

  // 获取相对时间描述
  static getRelativeTime(date: Date | string | null | undefined): string {
    // 处理空值情况
    if (!date) {
      return '未知时间';
    }
    
    try {
      // 如果是字符串，需要处理 yyyy-MM-dd HH:mm:ss 格式
      let d: Date;
      if (typeof date === 'string') {
        // 将 yyyy-MM-dd HH:mm:ss 格式转换为 Date 对象
        d = new Date(date.replace(' ', 'T'));
      } else {
        d = date;
      }
      
      // 检查日期是否有效
      if (isNaN(d.getTime())) {
        console.error('[DateUtils] 无效的日期:', date);
        return '未知时间';
      }
      
      const now = new Date();
      const diffMs = now.getTime() - d.getTime();
      const diffMinutes = Math.floor(diffMs / (1000 * 60));
      const diffHours = Math.floor(diffMs / (1000 * 60 * 60));
      const diffDays = Math.floor(diffMs / (1000 * 60 * 60 * 24));

      if (diffMinutes < 1) return '刚刚';
      if (diffMinutes < 60) return `${diffMinutes}分钟前`;
      if (diffHours < 24) return `${diffHours}小时前`;
      if (diffDays < 7) return `${diffDays}天前`;
      return DateUtils.formatDate(d);
    } catch (error) {
      console.error('[DateUtils] 时间格式化错误:', error);
      return '未知时间';
    }
  }
}

// 字符串工具
export class StringUtils {
  // 截断文本
  static truncate(text: string, length: number): string {
    if (text.length <= length) return text;
    return text.substring(0, length) + '...';
  }

  // 检查是否为空字符串
  static isEmpty(str?: string): boolean {
    return !str || str.trim().length === 0;
  }

  // 验证手机号
  static isValidPhone(phone: string): boolean {
    const phoneRegex = /^1[3-9]\d{9}$/;
    return phoneRegex.test(phone);
  }

  // 验证邮箱
  static isValidEmail(email: string): boolean {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return emailRegex.test(email);
  }
}

// 数字工具
export class NumberUtils {
  // 格式化数字（千分位）
  static formatNumber(num: number): string {
    return num.toLocaleString('zh-CN');
  }

  // 格式化价格
  static formatPrice(price: number): string {
    return `¥${price.toFixed(2)}`;
  }

  // 格式化面积
  static formatArea(area: number): string {
    return `${area}亩`;
  }
}

// 图片工具
export class ImageUtils {
  // 生成默认头像URL
  static getDefaultAvatar(username: string): string {
    // 可以根据用户名生成默认头像
    return `https://ui-avatars.com/api/?name=${encodeURIComponent(username)}&background=007DFF&color=ffffff`;
  }

  // 压缩图片URI（模拟）
  static compressImage(uri: string): Promise<string> {
    // 这里应该实现图片压缩逻辑
    return Promise.resolve(uri);
  }
}

// 存储工具
export class StorageUtils {
  // 保存数据到本地存储
  static async saveData(key: string, data: Object): Promise<void> {
    try {
      const jsonData = JSON.stringify(data);
      // 这里应该使用HarmonyOS的数据存储API
      console.log(`保存数据 ${key}:`, jsonData);
    } catch (error) {
      console.error('保存数据失败:', error);
    }
  }

  // 从本地存储读取数据
  static async loadData<T>(key: string): Promise<T | null> {
    try {
      // 这里应该使用HarmonyOS的数据存储API
      console.log(`读取数据 ${key}`);
      return null;
    } catch (error) {
      console.error('读取数据失败:', error);
      return null;
    }
  }

  // 删除本地存储数据
  static async removeData(key: string): Promise<void> {
    try {
      // 这里应该使用HarmonyOS的数据存储API
      console.log(`删除数据 ${key}`);
    } catch (error) {
      console.error('删除数据失败:', error);
    }
  }
}
