// 剪贴板工具类
import pasteboard from '@ohos.pasteboard';
import promptAction from '@ohos.promptAction';

/**
 * 剪贴板工具类
 * 提供文本复制和粘贴功能
 */
export class ClipboardUtils {
  
  /**
   * 复制文本到剪贴板
   */
  static async copyText(text: string): Promise<boolean> {
    try {
      console.info('[ClipboardUtils] 开始复制文本，长度:', text.length);
      
      // 创建剪贴板数据
      const pasteboardData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      
      // 获取系统剪贴板
      const systemPasteboard = pasteboard.getSystemPasteboard();
      
      // 设置数据到剪贴板
      await systemPasteboard.setData(pasteboardData);
      
      console.info('[ClipboardUtils] 文本复制成功');
      
      // 显示提示
      promptAction.showToast({
        message: '已复制到剪贴板',
        duration: 2000,
        bottom: 100
      });
      
      return true;
    } catch (error) {
      console.error('[ClipboardUtils] 复制文本失败:', JSON.stringify(error));
      
      promptAction.showToast({
        message: '复制失败',
        duration: 2000,
        bottom: 100
      });
      
      return false;
    }
  }
  
  /**
   * 从剪贴板获取文本
   */
  static async getClipboardText(): Promise<string> {
    try {
      console.info('[ClipboardUtils] 开始获取剪贴板文本');
      
      // 获取系统剪贴板
      const systemPasteboard = pasteboard.getSystemPasteboard();
      
      // 获取剪贴板数据
      const pasteData = await systemPasteboard.getPasteData();
      
      // 获取主要文本
      const text = pasteData.getPrimaryText();
      
      console.info('[ClipboardUtils] 获取剪贴板文本成功，长度:', text ? text.length : 0);
      
      return text || '';
    } catch (error) {
      console.error('[ClipboardUtils] 获取剪贴板文本失败:', JSON.stringify(error));
      return '';
    }
  }
  
  /**
   * 检查剪贴板是否有文本
   */
  static async hasClipboardText(): Promise<boolean> {
    try {
      const systemPasteboard = pasteboard.getSystemPasteboard();
      const pasteData = await systemPasteboard.getPasteData();
      const text = pasteData.getPrimaryText();
      return text !== null && text !== undefined && text.length > 0;
    } catch (error) {
      console.error('[ClipboardUtils] 检查剪贴板失败:', JSON.stringify(error));
      return false;
    }
  }
  
  /**
   * 清空剪贴板
   */
  static async clearClipboard(): Promise<boolean> {
    try {
      const systemPasteboard = pasteboard.getSystemPasteboard();
      await systemPasteboard.clear();
      console.info('[ClipboardUtils] 剪贴板已清空');
      return true;
    } catch (error) {
      console.error('[ClipboardUtils] 清空剪贴板失败:', JSON.stringify(error));
      return false;
    }
  }
}
