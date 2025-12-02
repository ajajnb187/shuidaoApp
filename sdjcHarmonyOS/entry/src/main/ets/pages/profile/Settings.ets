import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { ApiService, AppVersionInfo } from '../../services/ApiService';
import bundleManager from '@ohos.bundle.bundleManager';
import common from '@ohos.app.ability.common';
import Want from '@ohos.app.ability.Want';
import { BusinessError } from '@kit.BasicServicesKit';
import pasteboard from '@ohos.pasteboard';
import preferences from '@ohos.data.preferences';
import { EnvironmentDetector, EnvironmentType } from '../../utils/EnvironmentDetector';
import { ApiConfig } from '../../config/ApiConfig';

// 环境选项接口
interface EnvironmentOption {
  name: string;
  value: string;
}

// 简化常量：移除不兼容的权限类型绑定，避免编译错误
const PREF_NAME = 'app_settings';
const KEY_NOTIFICATION = 'notification_enabled';
const KEY_SAVE_HISTORY = 'save_history_enabled';
const KEY_DEVELOPER_MODE = 'developer_mode_enabled'; // 开发者模式
// 直接用字符串，不绑定Permissions类型（避免类型不匹配错误）
const NOTIFICATION_PERMISSION = 'ohos.permission.NOTIFICATION';
const CLICK_COUNT_TO_ENABLE_DEV_MODE = 7; // 连续点击7次激活开发者模式

@Entry
@Component
struct Settings {
  @State notificationEnabled: boolean = true; // 消息通知开关（仅本地存储）
  @State saveHistory: boolean = true; // 保存检测历史开关（本地存储）
  @State language: string = '简体中文';
  @State theme: string = '浅色';
  @State currentVersion: string = '1.0.3';
  @State currentVersionCode: number = 1000001;
  @State isCheckingUpdate: boolean = false;
  @State currentEnvironment: string = EnvironmentType.AUTO;
  @State currentApiUrl: string = '';
  @State developerModeEnabled: boolean = false; // 开发者模式状态
  private apiService = ApiService.getInstance();
  private prefInstance: preferences.Preferences | null = null;
  private versionClickCount: number = 0; // 版本号点击计数器
  private versionClickTimer: number = -1; // 点击计时器

  aboutToAppear() {
    this.initPreferences();
    this.loadCurrentVersion();
    this.loadCurrentEnvironment();
  }

  // 初始化本地存储（明确类型，无any）
  private async initPreferences() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.prefInstance = await preferences.getPreferences(context, PREF_NAME);
      console.info('[Settings] 本地存储初始化成功');
      this.loadSettings();
    } catch (error) {
      console.error('[Settings] 本地存储初始化失败:', error);
      this.showToast('设置加载失败');
    }
  }

  // 加载设置（修复any类型，明确boolean断言）
  private async loadSettings() {
    if (!this.prefInstance) return;

    try {
      // 错误1、2修复：明确类型，无any
      const notificationVal = await this.prefInstance.get(KEY_NOTIFICATION, true);
      this.notificationEnabled = notificationVal as boolean;

      const saveHistoryVal = await this.prefInstance.get(KEY_SAVE_HISTORY, true);
      this.saveHistory = saveHistoryVal as boolean;

      const developerModeVal = await this.prefInstance.get(KEY_DEVELOPER_MODE, false);
      this.developerModeEnabled = developerModeVal as boolean;

      console.info('[Settings] 加载设置成功:', {
        notificationEnabled: this.notificationEnabled,
        saveHistory: this.saveHistory,
        developerMode: this.developerModeEnabled
      });
    } catch (error) {
      console.error('[Settings] 加载设置失败:', error);
      this.showToast('设置加载失败');
    }
  }

  // 保存设置（仅本地存储，移除系统通知联动）
  private async saveSettings() {
    if (!this.prefInstance) return;

    try {
      await this.prefInstance.put(KEY_NOTIFICATION, this.notificationEnabled);
      await this.prefInstance.put(KEY_SAVE_HISTORY, this.saveHistory);
      await this.prefInstance.put(KEY_DEVELOPER_MODE, this.developerModeEnabled);
      await this.prefInstance.flush();

      console.info('[Settings] 保存设置成功');
      this.showToast('设置已保存');
    } catch (error) {
      console.error('[Settings] 保存设置失败:', error);
      this.showToast('设置保存失败');
    }
  }

  // 加载当前应用版本（保持原逻辑）
  private async loadCurrentVersion() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const bundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.currentVersion = bundleInfo.versionName;
      this.currentVersionCode = bundleInfo.versionCode;
      console.info('[Settings] 当前版本:', this.currentVersion, '版本代码:', this.currentVersionCode);
    } catch (error) {
      console.error('[Settings] 获取版本信息失败:', error);
    }
  }

  // 加载当前环境配置
  private async loadCurrentEnvironment() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.currentEnvironment = await EnvironmentDetector.getCurrentEnvironment(context);
      this.currentApiUrl = EnvironmentDetector.getCurrentApiUrl();
      console.info('[Settings] 当前环境:', this.currentEnvironment, 'API:', this.currentApiUrl);
    } catch (error) {
      console.error('[Settings] 加载环境配置失败:', error);
    }
  }

  // 处理版本号点击（连续点击7次激活开发者模式）
  private handleVersionClick() {
    this.versionClickCount++;
    
    // 清除之前的计时器
    if (this.versionClickTimer !== -1) {
      clearTimeout(this.versionClickTimer);
    }
    
    // 3秒内没有继续点击，重置计数器
    this.versionClickTimer = setTimeout(() => {
      this.versionClickCount = 0;
    }, 3000);
    
    console.info('[Settings] 版本号点击次数:', this.versionClickCount);
    
    // 达到7次，激活开发者模式
    if (this.versionClickCount >= CLICK_COUNT_TO_ENABLE_DEV_MODE) {
      if (!this.developerModeEnabled) {
        this.developerModeEnabled = true;
        this.saveSettings();
        this.showToast('👨‍💻 开发者模式已启用');
        console.info('[Settings] ✅ 开发者模式已启用');
      } else {
        this.showToast('开发者模式已经启用');
      }
      this.versionClickCount = 0;
      clearTimeout(this.versionClickTimer);
      this.versionClickTimer = -1;
    } else {
      // 显示提示：还差几次
      const remaining = CLICK_COUNT_TO_ENABLE_DEV_MODE - this.versionClickCount;
      if (remaining <= 3) {
        this.showToast(`再点击${remaining}次启用开发者模式`);
      }
    }
  }
  
  // 关闭开发者模式
  private disableDeveloperMode() {
    promptAction.showDialog({
      title: '关闭开发者模式',
      message: '确定要关闭开发者模式吗？',
      buttons: [
        { text: '取消', color: Colors.TEXT_SECONDARY },
        { text: '确定', color: Colors.ERROR }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.developerModeEnabled = false;
        this.saveSettings();
        this.showToast('开发者模式已关闭');
        console.info('[Settings] 开发者模式已关闭');
      }
    }).catch((error: Error) => {
      console.error('[Settings] 关闭开发者模式错误:', error.message);
    });
  }

  // 切换环境
  private async switchEnvironment() {
    const environmentOptions: EnvironmentOption[] = [
      { name: '🔄 自动检测', value: EnvironmentType.AUTO },
      { name: '📱 模拟器 (10.0.2.2)', value: EnvironmentType.SIMULATOR },
      { name: '💻 本地 (localhost)', value: EnvironmentType.LOCALHOST },
      { name: '🌐 开发服务器', value: EnvironmentType.DEVELOPMENT },
      { name: '🚀 生产服务器', value: EnvironmentType.PRODUCTION }
    ];

    try {
      const result = await promptAction.showActionMenu({
        title: '选择环境',
        buttons: [
          { text: '🔄 自动检测', color: Colors.TEXT_PRIMARY },
          { text: '📱 模拟器 (10.0.2.2)', color: Colors.TEXT_PRIMARY },
          { text: '💻 本地 (localhost)', color: Colors.TEXT_PRIMARY },
          { text: '🌐 开发服务器', color: Colors.TEXT_PRIMARY },
          { text: '🚀 生产服务器', color: Colors.TEXT_PRIMARY }
        ]
      });

      const selectedIndex = result.index;
      const selectedEnv = environmentOptions[selectedIndex].value;
      console.info('[Settings] 用户选择环境:', selectedEnv);

      // 切换环境
      const context = getContext(this) as common.UIAbilityContext;
      await EnvironmentDetector.switchEnvironment(selectedEnv, context);
      
      // 更新显示
      this.currentEnvironment = selectedEnv;
      this.currentApiUrl = EnvironmentDetector.getCurrentApiUrl();
      
      this.showToast(`已切换到：${environmentOptions[selectedIndex].name}`);
      console.info('[Settings] 环境切换成功，当前API:', this.currentApiUrl);
    } catch (error) {
      console.error('[Settings] 环境切换失败:', error);
      this.showToast('环境切换失败');
    }
  }

  // 清除缓存（保持原逻辑）
  private clearCache() {
    promptAction.showDialog({
      title: '清除缓存',
      message: '确定要清除所有缓存数据吗？',
      buttons: [
        { text: '取消', color: Colors.TEXT_SECONDARY },
        { text: '确定', color: Colors.ERROR }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.showToast('缓存已清除');
      }
    });
  }

  // 返回上一页（保持原逻辑）
  private goBack() {
    router.back({ url: 'pages/MainTabs' });
  }

  // 显示Toast（保持原逻辑）
  private showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  // 检查更新（保持原逻辑）
  private async checkForUpdate() {
    if (this.isCheckingUpdate) {
      return;
    }

    this.isCheckingUpdate = true;
    this.showToast('正在检查更新...');

    try {
      console.info('[Settings] 开始检查更新');
      const response = await this.apiService.checkUpdate(this.currentVersion, this.currentVersionCode);

      if (response.success && response.data) {
        const versionInfo = response.data;
        console.info('[Settings] 检查更新成功:', versionInfo);

        if (versionInfo.needUpdate) {
          this.showUpdateDialog(versionInfo);
        } else {
          this.showToast('已是最新版本');
        }
      } else {
        this.showToast('检查更新失败');
      }
    } catch (error) {
      console.error('[Settings] 检查更新失败:', error);
      this.showToast('检查更新失败，请稍后重试');
    } finally {
      this.isCheckingUpdate = false;
    }
  }

  // 显示更新对话框（保持原逻辑）
  private showUpdateDialog(versionInfo: AppVersionInfo) {
    const updateMessage = `${versionInfo.updateDescription}\n\n版本: ${versionInfo.versionName}\n大小: ${versionInfo.fileSize}MB`;

    if (versionInfo.forceUpdate) {
      promptAction.showDialog({
        title: '⚠️ 强制更新',
        message: updateMessage,
        buttons: [
          { text: '立即更新', color: Colors.PRIMARY }
        ]
      }).then(() => {
        this.openAppMarket(versionInfo);
      });
    } else {
      promptAction.showDialog({
        title: versionInfo.updateTitle,
        message: updateMessage,
        buttons: [
          { text: '稍后更新', color: Colors.TEXT_SECONDARY },
          { text: '立即更新', color: Colors.PRIMARY }
        ]
      }).then((result) => {
        if (result.index === 1) {
          this.openAppMarket(versionInfo);
        }
      });
    }
  }

  // 打开应用市场（保持原逻辑）
  private async openAppMarket(versionInfo: AppVersionInfo) {
    const context = getContext(this) as common.UIAbilityContext;

    try {
      console.info('[Settings] 尝试通过应用市场下载');
      const bundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      const bundleName = bundleInfo.name;

      console.info('[Settings] 应用包名:', bundleName);
      this.showToast('正在打开应用市场...');

      const marketWant: Want = {
        action: 'ohos.want.action.viewData',
        uri: `appmarket://details?id=${bundleName}`,
        entities: ['entity.system.default']
      };

      await context.startAbility(marketWant);
      console.info('[Settings] 成功打开应用市场');
    } catch (error) {
      const err = error as BusinessError;
      console.error('[Settings] 应用市场方案失败 - code:', err.code, 'message:', err.message);
      this.openInBrowser(versionInfo);
    }
  }

  // 在浏览器中打开AppGallery（保持原逻辑）
  private async openInBrowser(versionInfo: AppVersionInfo) {
    try {
      const downloadLink = versionInfo.appGalleryUrl || versionInfo.downloadUrl;

      if (!downloadLink) {
        this.showToast('未配置下载地址');
        return;
      }

      console.info('[Settings] 使用浏览器打开:', downloadLink);
      const context = getContext(this) as common.UIAbilityContext;

      const browserWant: Want = {
        action: 'ohos.want.action.viewData',
        entities: ['entity.system.browsable'],
        uri: downloadLink
      };

      await context.startAbility(browserWant);
      console.info('[Settings] 已在浏览器中打开');
      this.showToast('已在浏览器中打开下载页');
    } catch (error) {
      const err = error as BusinessError;
      console.error('[Settings] 浏览器打开失败:', err.code, err.message);

      const downloadLink = versionInfo.appGalleryUrl || versionInfo.downloadUrl || '';

      promptAction.showDialog({
        title: '更新提示',
        message: `应用更新功能在上架后自动启用。\n\n当前您可以：\n1. 复制下载链接在浏览器中打开\n2. 等待应用正式上架\n\n下载链接：${downloadLink}`,
        buttons: [
          { text: '取消', color: Colors.TEXT_SECONDARY },
          { text: '复制链接', color: Colors.PRIMARY }
        ]
      }).then((result) => {
        if (result.index === 1 && downloadLink) {
          this.copyToClipboard(downloadLink);
        }
      });
    }
  }

  // 复制到剪贴板（保持原逻辑）
  private copyToClipboard(text: string) {
    try {
      const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      const systemPasteboard = pasteboard.getSystemPasteboard();
      systemPasteboard.setData(pasteData);

      console.info('[Settings] 已复制到剪贴板:', text);
      this.showToast('链接已复制，请在浏览器中粘贴打开');
    } catch (error) {
      console.error('[Settings] 复制失败:', error);
      this.showToast('复制失败');
    }
  }

  // 构建设置项（保持原逻辑）
  @Builder
  SettingItemBuilder(icon: string, title: string, content: string, onClick?: () => void) {
    Row({ space: 12 }) {
      Text(icon)
        .fontSize(FontSizes.LARGE)

      Column({ space: 4 }) {
        Text(title)
          .fontSize(FontSizes.MEDIUM)
          .fontColor(Colors.TEXT_PRIMARY)

        Text(content)
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_SECONDARY)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text('>')
        .fontSize(FontSizes.MEDIUM)
        .fontColor(Colors.TEXT_DISABLED)
    }
    .width('100%')
    .height(72)
    .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
    .backgroundColor(Colors.SURFACE)
    .clickEffect({ level: ClickEffectLevel.LIGHT })
    .onClick(() => {
      if (onClick) {
        onClick();
      }
    })
  }

  // 构建开关设置项（保持原逻辑）
  @Builder
  SwitchSettingBuilder(icon: string, title: string, description: string, enabled: boolean, onChange: (value: boolean) => void) {
    Row({ space: 12 }) {
      Text(icon)
        .fontSize(FontSizes.LARGE)

      Column({ space: 4 }) {
        Text(title)
          .fontSize(FontSizes.MEDIUM)
          .fontColor(Colors.TEXT_PRIMARY)

        Text(description)
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_SECONDARY)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Toggle({ type: ToggleType.Switch, isOn: enabled })
        .onChange((value: boolean) => {
          onChange(value);
        })
    }
    .width('100%')
    .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM, top: 12, bottom: 12 })
    .backgroundColor(Colors.SURFACE)
  }

  build() {
    Column() {
      // 顶部导航栏（保持原逻辑）
      Row() {
        Image($r('app.media.Return'))
          .width(24)
          .height(24)
          .fillColor(Colors.PRIMARY)
          .onClick(() => {
            this.goBack();
          })

        Text('设置')
          .fontSize(FontSizes.EXTRA_LARGE)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.TEXT_PRIMARY)
          .layoutWeight(1)
          .margin({ left: 12 })
      }
      .width('100%')
      .height(56)
      .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
      .backgroundColor(Colors.SURFACE)

      Scroll() {
        Column({ space: 16 }) {
          // 通知设置（简化：仅本地存储开关，不联动系统权限）
          Column({ space: 0 }) {
            Text('通知设置')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .padding({ left: Spacing.MEDIUM, bottom: 8 })

            this.SwitchSettingBuilder(
              '🔔',
              '消息通知',
              '接收系统消息和互动提醒',
              this.notificationEnabled,
              (value: boolean) => {
                this.notificationEnabled = value;
                this.saveSettings();
              }
            )
          }

          // 开发者选项（仅在开发者模式启用时显示）
          if (this.developerModeEnabled) {
            Column({ space: 0 }) {
              Text('👨‍💻 开发者选项')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_DISABLED)
                .padding({ left: Spacing.MEDIUM, bottom: 8 })

              Column({ space: 1 }) {
                this.SettingItemBuilder(
                  '🌍',
                  '环境切换',
                  `当前: ${EnvironmentDetector.getEnvironmentName(this.currentEnvironment)}\n${this.currentApiUrl}`,
                  () => {
                    this.switchEnvironment();
                  }
                )
                
                Divider()
                  .color(Colors.DIVIDER)
                  .margin({ left: 52 })
                
                this.SettingItemBuilder(
                  '❌',
                  '关闭开发者模式',
                  '隐藏开发者选项',
                  () => {
                    this.disableDeveloperMode();
                  }
                )
              }
              .borderRadius(12)
              .clip(true)
            }
          }

          // 功能设置（仅保留"保存检测历史"）
          Column({ space: 0 }) {
            Text('功能设置')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .padding({ left: Spacing.MEDIUM, bottom: 8 })

            this.SwitchSettingBuilder(
              '💾',
              '保存检测历史',
              '自动保存每次检测记录（可在历史页查看）',
              this.saveHistory,
              (value: boolean) => {
                this.saveHistory = value;
                this.saveSettings();
              }
            )
          }

          // 外观设置（保持原逻辑）
          Column({ space: 0 }) {
            Text('外观设置')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .padding({ left: Spacing.MEDIUM, bottom: 8 })

            Column({ space: 1 }) {
              this.SettingItemBuilder(
                '🌐',
                '语言',
                this.language,
                () => {
                  this.showToast('语言切换功能开发中');
                }
              )

              Divider()
                .color(Colors.DIVIDER)
                .margin({ left: 52 })

              this.SettingItemBuilder(
                '🎨',
                '主题',
                this.theme,
                () => {
                  this.showToast('主题切换功能开发中');
                }
              )
            }
            .borderRadius(12)
            .clip(true)
          }

          // 存储设置（保持原逻辑）
          Column({ space: 0 }) {
            Text('存储设置')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .padding({ left: Spacing.MEDIUM, bottom: 8 })

            this.SettingItemBuilder(
              '🗑️',
              '清除缓存',
              '清除应用缓存数据',
              () => {
                this.clearCache();
              }
            )
          }

          // 其他设置（保持原逻辑）
          Column({ space: 0 }) {
            Text('其他')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .padding({ left: Spacing.MEDIUM, bottom: 8 })

            Column({ space: 1 }) {
              this.SettingItemBuilder(
                '📜',
                '隐私政策',
                '查看隐私政策',
                () => {
                  this.showToast('隐私政策功能开发中');
                }
              )

              Divider()
                .color(Colors.DIVIDER)
                .margin({ left: 52 })

              this.SettingItemBuilder(
                '📄',
                '用户协议',
                '查看用户协议',
                () => {
                  this.showToast('用户协议功能开发中');
                }
              )

              Divider()
                .color(Colors.DIVIDER)
                .margin({ left: 52 })

              this.SettingItemBuilder(
                '📱',
                '检查更新',
                `当前版本: ${this.currentVersion}`,
                () => {
                  this.checkForUpdate();
                }
              )
              
              Divider()
                .color(Colors.DIVIDER)
                .margin({ left: 52 })
              
              // 版本号（点击7次启用开发者模式）
              this.SettingItemBuilder(
                '🔖',
                '应用版本',
                `v${this.currentVersion} (${this.currentVersionCode})`,
                () => {
                  this.handleVersionClick();
                }
              )
            }
            .borderRadius(12)
            .clip(true)
          }

          // 底部间距
          Column()
            .height(20)
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
      }
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
  }
}