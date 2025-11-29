// 关于我们页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';

@Entry
@Component
struct About {
  private appVersion: string = '1.0.0';
  private buildNumber: string = '2024100201';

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

  // 联系我们
  private contactUs() {
    promptAction.showDialog({
      title: '联系我们',
      message: '邮箱: support@rice-detection.com\n电话: 400-123-4567',
      buttons: [{ text: '确定', color: Colors.PRIMARY }]
    });
  }

  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Image($r('app.media.Return'))
          .width(24)
          .height(24)
          .fillColor(Colors.PRIMARY)
          .onClick(() => {
            this.goBack();
          })

        Text('关于我们')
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
        Column({ space: 24 }) {
          // 应用Logo和名称
          Column({ space: 16 }) {
            Column() {
              Text('🌾')
                .fontSize(80)
            }
            .width(120)
            .height(120)
            .backgroundColor(Colors.BACKGROUND)
            .borderRadius(24)
            .justifyContent(FlexAlign.Center)

            Text('水稻病害检测系统')
              .fontSize(FontSizes.TITLE)
              .fontWeight(FontWeight.Bold)
              .fontColor(Colors.TEXT_PRIMARY)

            Text(`版本 ${this.appVersion} (${this.buildNumber})`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
          .width('100%')
          .padding(Spacing.LARGE)

          // 应用介绍
          Column({ space: 12 }) {
            Text('应用简介')
              .fontSize(FontSizes.MEDIUM)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)

            Text('水稻病害检测系统是一款基于人工智能技术的智能农业应用，致力于帮助农户快速、准确地识别水稻病害，提供科学的防治建议，助力农业生产智能化升级。')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
              .lineHeight(22)
          }
          .width('100%')
          .padding(Spacing.MEDIUM)
          .backgroundColor(Colors.SURFACE)
          .borderRadius(12)
          .alignItems(HorizontalAlign.Start)

          // 核心功能
          Column({ space: 12 }) {
            Text('核心功能')
              .fontSize(FontSizes.MEDIUM)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)

            Column({ space: 10 }) {
              Row({ space: 12 }) {
                Text('🤖')
                  .fontSize(24)
                Column({ space: 4 }) {
                  Text('AI智能检测')
                    .fontSize(FontSizes.SMALL)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Colors.TEXT_PRIMARY)
                  Text('高精度识别多种水稻病害')
                    .fontSize(FontSizes.TINY)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .alignItems(HorizontalAlign.Start)
              }

              Row({ space: 12 }) {
                Text('💬')
                  .fontSize(24)
                Column({ space: 4 }) {
                  Text('AI诊断助手')
                    .fontSize(FontSizes.SMALL)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Colors.TEXT_PRIMARY)
                  Text('智能对话，提供专业建议')
                    .fontSize(FontSizes.TINY)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .alignItems(HorizontalAlign.Start)
              }

              Row({ space: 12 }) {
                Text('🌱')
                  .fontSize(24)
                Column({ space: 4 }) {
                  Text('农事管理')
                    .fontSize(FontSizes.SMALL)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Colors.TEXT_PRIMARY)
                  Text('记录农事活动，科学管理')
                    .fontSize(FontSizes.TINY)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .alignItems(HorizontalAlign.Start)
              }

              Row({ space: 12 }) {
                Text('👥')
                  .fontSize(24)
                Column({ space: 4 }) {
                  Text('社区交流')
                    .fontSize(FontSizes.SMALL)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Colors.TEXT_PRIMARY)
                  Text('分享经验，互帮互助')
                    .fontSize(FontSizes.TINY)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .alignItems(HorizontalAlign.Start)
              }
            }
          }
          .width('100%')
          .padding(Spacing.MEDIUM)
          .backgroundColor(Colors.SURFACE)
          .borderRadius(12)
          .alignItems(HorizontalAlign.Start)

          // 技术支持
          Column({ space: 12 }) {
            Text('技术支持')
              .fontSize(FontSizes.MEDIUM)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)

            Column({ space: 8 }) {
              Row({ space: 8 }) {
                Text('AI模型:')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Text('YOLOv8 + 深度学习')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_PRIMARY)
              }

              Row({ space: 8 }) {
                Text('对话AI:')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Text('智谱AI ChatGLM')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_PRIMARY)
              }

              Row({ space: 8 }) {
                Text('框架:')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Text('HarmonyOS + Spring Boot')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_PRIMARY)
              }
            }
          }
          .width('100%')
          .padding(Spacing.MEDIUM)
          .backgroundColor(Colors.SURFACE)
          .borderRadius(12)
          .alignItems(HorizontalAlign.Start)

          // 操作按钮
          Column({ space: 12 }) {
            CustomButton({
              text: '联系我们',
              type: ButtonType.PRIMARY,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              onButtonClick: () => {
                this.contactUs();
              }
            })

            CustomButton({
              text: '用户反馈',
              type: ButtonType.OUTLINE,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              onButtonClick: () => {
                this.showToast('反馈功能开发中');
              }
            })

            CustomButton({
              text: '官方网站',
              type: ButtonType.OUTLINE,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              onButtonClick: () => {
                this.showToast('即将打开官网');
              }
            })
          }
          .width('100%')

          // 版权信息
          Column({ space: 8 }) {
            Text('© 2024 水稻病害检测系统')
              .fontSize(FontSizes.TINY)
              .fontColor(Colors.TEXT_DISABLED)
              .textAlign(TextAlign.Center)

            Text('All Rights Reserved')
              .fontSize(FontSizes.TINY)
              .fontColor(Colors.TEXT_DISABLED)
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .padding({ top: 16, bottom: 32 })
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

