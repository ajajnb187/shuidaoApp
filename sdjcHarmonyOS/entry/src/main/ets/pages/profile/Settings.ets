// 设置页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';

@Entry
@Component
struct Settings {
  @State notificationEnabled: boolean = true;
  @State autoDetect: boolean = false;
  @State saveHistory: boolean = true;
  @State language: string = '简体中文';
  @State theme: string = '浅色';

  aboutToAppear() {
    this.loadSettings();
  }

  // 加载设置
  private loadSettings() {
    // TODO: 从本地存储加载设置
    console.info('[Settings] 加载设置');
  }

  // 保存设置
  private async saveSettings() {
    // TODO: 保存到本地存储
    console.info('[Settings] 保存设置');
    this.showToast('设置已保存');
  }

  // 清除缓存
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
        // TODO: 清除缓存
        this.showToast('缓存已清除');
      }
    });
  }

  // 返回上一页
  private goBack() {
    router.back({ url: 'pages/MainTabs' });
  }

  // 显示Toast
  private showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  // 构建设置项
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

  // 构建开关设置项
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
      // 顶部导航栏
      Row() {
        Text('◀')
          .fontSize(24)
          .fontColor(Colors.PRIMARY)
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
          // 通知设置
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

          // 功能设置
          Column({ space: 0 }) {
            Text('功能设置')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .padding({ left: Spacing.MEDIUM, bottom: 8 })

            Column({ space: 1 }) {
              this.SwitchSettingBuilder(
                '🤖',
                '自动检测',
                '拍照后自动进行病害检测',
                this.autoDetect,
                (value: boolean) => {
                  this.autoDetect = value;
                  this.saveSettings();
                }
              )

              Divider()
                .color(Colors.DIVIDER)
                .margin({ left: 52 })

              this.SwitchSettingBuilder(
                '💾',
                '保存检测历史',
                '自动保存每次检测记录',
                this.saveHistory,
                (value: boolean) => {
                  this.saveHistory = value;
                  this.saveSettings();
                }
              )
            }
            .borderRadius(12)
            .clip(true)
          }

          // 外观设置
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

          // 存储设置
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

          // 其他设置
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
                '当前版本: 1.0.0',
                () => {
                  this.showToast('已是最新版本');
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

