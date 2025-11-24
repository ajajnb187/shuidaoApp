// 检测详情页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { ApiService, DetectionRecord } from '../../services/ApiService';

@Entry
@Component
struct DetectionDetail {
  @State record: DetectionRecord | null = null;
  @State isLoading: boolean = true;
  
  private apiService = ApiService.getInstance();
  private recordId: string | number = '';

  aboutToAppear() {
    // 获取路由参数
    const params = router.getParams() as Record<string, Object>;
    if (params && params['recordId']) {
      this.recordId = params['recordId'] as string | number;
      this.loadDetail();
    } else {
      this.showToast('参数错误');
      this.goBack();
    }
  }

  // 加载详情
  private async loadDetail() {
    this.isLoading = true;
    
    try {
      const response = await this.apiService.getDetectionRecordById(String(this.recordId));
      
      if (response.success && response.data) {
        this.record = response.data;
        console.info('[DetectionDetail] 加载详情成功');
      } else {
        console.error('[DetectionDetail] 加载详情失败:', response.message);
        this.showToast('加载失败: ' + (response.message || '未知错误'));
        this.goBack();
      }
    } catch (error) {
      console.error('[DetectionDetail] 加载详情异常:', error);
      this.showToast('加载失败，请重试');
      this.goBack();
    } finally {
      this.isLoading = false;
    }
  }

  // 显示Toast
  private showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  // 返回上一页
  private goBack() {
    router.back();
  }

  // 获取结果颜色
  private getResultColor(diseaseName?: string): string {
    if (diseaseName === '健康' || diseaseName === '正常') {
      return Colors.SUCCESS;
    }
    return Colors.ERROR;
  }

  // 获取严重程度颜色
  private getSeverityColor(severity?: string): string {
    switch (severity) {
      case '重度':
        return Colors.ERROR;
      case '中度':
        return Colors.WARNING;
      case '轻度':
        return Colors.SUCCESS;
      case '无':
        return Colors.TEXT_DISABLED;
      default:
        return Colors.TEXT_SECONDARY;
    }
  }

  // 信息行组件
  @Builder
  InfoRow(label: string, value: string, valueColor?: string) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(FontSizes.SMALL)
        .fontColor(Colors.TEXT_SECONDARY)
        .width(80)
      
      Text(value)
        .fontSize(FontSizes.SMALL)
        .fontColor(valueColor || Colors.TEXT_PRIMARY)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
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

        Text('检测详情')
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

      // 内容区域
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(50)
            .height(50)
            .color(Colors.PRIMARY)
          Text('加载中...')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.record) {
        Scroll() {
          Column({ space: 16 }) {
            // 检测图片（如果有）
            if (this.record.imageUrl) {
              Image(this.record.imageUrl)
                .width('100%')
                .height(200)
                .objectFit(ImageFit.Cover)
                .borderRadius(12)
            } else {
              Column() {
                Text('🌾')
                  .fontSize(64)
                  .opacity(0.3)
                Text('暂无图片')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_DISABLED)
                  .margin({ top: 8 })
              }
              .width('100%')
              .height(200)
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(12)
              .justifyContent(FlexAlign.Center)
            }

            // 诊断结果卡片
            Column({ space: 12 }) {
              Text('🔬 诊断结果')
                .fontSize(FontSizes.LARGE)
                .fontWeight(FontWeight.Bold)
                .fontColor(Colors.TEXT_PRIMARY)

              Divider()
                .color(Colors.DIVIDER)

              // 病害名称
              Row({ space: 8 }) {
                Text('诊断结果:')
                  .fontSize(FontSizes.MEDIUM)
                  .fontColor(Colors.TEXT_SECONDARY)
                Text(this.record.diseaseName || '未识别')
                  .fontSize(FontSizes.LARGE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.getResultColor(this.record.diseaseName))
              }
              .width('100%')

              // 病害类型
              if (this.record.diseaseType) {
                this.InfoRow('病害类型:', this.record.diseaseType)
              }

              // 严重程度
              if (this.record.severity) {
                this.InfoRow('严重程度:', this.record.severity, this.getSeverityColor(this.record.severity))
              }

              // 置信度
              if (this.record.confidenceLevel) {
                this.InfoRow('置信度:', this.record.confidenceLevel, Colors.PRIMARY)
              }

              // 检测时间
              if (this.record.detectTime) {
                this.InfoRow('检测时间:', this.record.detectTime)
              }
            }
            .width('100%')
            .padding(Spacing.MEDIUM)
            .backgroundColor(Colors.SURFACE)
            .borderRadius(12)

            // 用户提问（如果有）
            if (this.record.userQuestion) {
              Column({ space: 8 }) {
                Text('💬 用户提问')
                  .fontSize(FontSizes.MEDIUM)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.TEXT_PRIMARY)

                Text(this.record.userQuestion)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .lineHeight(20)
              }
              .width('100%')
              .padding(Spacing.MEDIUM)
              .backgroundColor(Colors.SURFACE)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
            }

            // AI诊断详情
            if (this.record.aiDiagnosis) {
              Column({ space: 8 }) {
                Text('🤖 AI诊断详情')
                  .fontSize(FontSizes.MEDIUM)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.TEXT_PRIMARY)

                Text(this.record.aiDiagnosis)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .lineHeight(20)
              }
              .width('100%')
              .padding(Spacing.MEDIUM)
              .backgroundColor(Colors.SURFACE)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
  }
}

