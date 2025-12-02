// 检测历史页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { ApiService, DetectionRecord, DetectionStats } from '../../services/ApiService';
import { ImageUrlHelper } from '../../utils/ImageUrlHelper';

@Entry
@Component
struct DetectionHistory {
  @State historyList: DetectionRecord[] = [];
  @State isLoading: boolean = false;
  @State isEmpty: boolean = true;
  @State stats: DetectionStats = {
    totalCount: 0,
    healthyCount: 0,
    diseaseCount: 0
  };
  @State currentPage: number = 1;
  @State totalCount: number = 0;

  // 图片预览相关
  @State showImagePreview: boolean = false;
  @State previewImageUrl: string = '';

  private apiService = ApiService.getInstance();
  private pageSize: number = 20;

  aboutToAppear() {
    this.loadHistory();
    this.loadStats();
  }

  // 加载检测历史
  private async loadHistory() {
    this.isLoading = true;
    
    try {
      const response = await this.apiService.getDetectionHistory(this.currentPage, this.pageSize);
      
      if (response.success && response.data) {
        this.historyList = response.data.records || [];
        this.totalCount = response.data.total || 0;
        this.isEmpty = this.historyList.length === 0;
        console.info('[DetectionHistory] 加载历史成功，共', this.historyList.length, '条');
      } else {
        console.error('[DetectionHistory] 加载历史失败:', response.message);
        this.showToast('加载失败: ' + (response.message || '未知错误'));
        this.isEmpty = true;
      }
    } catch (error) {
      console.error('[DetectionHistory] 加载历史异常:', error);
      this.showToast('加载失败，请重试');
      this.isEmpty = true;
    } finally {
      this.isLoading = false;
    }
  }

  // 加载统计信息
  private async loadStats() {
    try {
      const response = await this.apiService.getDetectionStats();
      
      if (response.success && response.data) {
        this.stats = response.data;
        console.info('[DetectionHistory] 加载统计成功');
      }
    } catch (error) {
      console.error('[DetectionHistory] 加载统计失败:', error);
    }
  }

  // 删除记录
  private async deleteRecord(id: string | number) {
    console.info('[DetectionHistory] 删除记录:', id);
    
    try {
      const response = await this.apiService.deleteDetectionRecord(String(id));
      
      if (response.success) {
        // 从列表中移除
        this.historyList = this.historyList.filter(item => item.id !== id);
        this.totalCount--;
        this.isEmpty = this.historyList.length === 0;
        // 重新加载统计
        this.loadStats();
        this.showToast('已删除');
      } else {
        this.showToast('删除失败: ' + (response.message || '未知错误'));
      }
    } catch (error) {
      console.error('[DetectionHistory] 删除记录失败:', error);
      this.showToast('删除失败，请重试');
    }
  }

  // 清空历史
  private clearAllHistory() {
    promptAction.showDialog({
      title: '清空历史',
      message: '确定要清空所有检测历史吗？',
      buttons: [
        { text: '取消', color: Colors.TEXT_SECONDARY },
        { text: '确定', color: Colors.ERROR }
      ]
    }).then(async (result) => {
      if (result.index === 1) {
        try {
          const response = await this.apiService.clearDetectionHistory();
          
          if (response.success) {
            this.historyList = [];
            this.totalCount = 0;
            this.isEmpty = true;
            this.stats = {
              totalCount: 0,
              healthyCount: 0,
              diseaseCount: 0
            };
            this.showToast('已清空');
          } else {
            this.showToast('清空失败: ' + (response.message || '未知错误'));
          }
        } catch (error) {
          console.error('[DetectionHistory] 清空历史失败:', error);
          this.showToast('清空失败，请重试');
        }
      }
    });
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
    router.back({ url: 'pages/MainTabs' });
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

  // 构建历史记录项
  @Builder
  HistoryItemBuilder(item: DetectionRecord) {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        // 🔥 检测图片缩略图
        if (item.imageUrl) {
          Image(ImageUrlHelper.convertToAccessibleUrl(item.imageUrl, '[DetectionHistory-Image]'))
            .width(80)
            .height(80)
            .objectFit(ImageFit.Cover)
            .borderRadius(8)
            .backgroundColor('#F5F5F5')
            .onClick(() => {
              // 点击图片放大预览
              const proxyUrl = ImageUrlHelper.convertToAccessibleUrl(item.imageUrl, '[DetectionHistory-Preview]');
              if (proxyUrl) {
                this.previewImageUrl = proxyUrl;
                this.showImagePreview = true;
                console.info('[DetectionHistory] 📷 预览历史图片:', this.previewImageUrl);
              }
            })
            .shadow({
              radius: 4,
              color: 'rgba(0,0,0,0.1)',
              offsetX: 0,
              offsetY: 1
            })
        } else {
          // 无图片时的占位符
          Column() {
            Text('🌾')
              .fontSize(32)
              .opacity(0.3)
          }
          .width(80)
          .height(80)
          .backgroundColor(Colors.BACKGROUND)
          .borderRadius(8)
          .justifyContent(FlexAlign.Center)
        }

        Column({ space: 6 }) {
          // 检测结果（病害名称）
          Row({ space: 8 }) {
            Text('诊断结果:')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
            Text(item.diseaseName || '未识别')
              .fontSize(FontSizes.MEDIUM)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getResultColor(item.diseaseName))
          }

          // 病害类型和严重程度
          Row({ space: 16 }) {
            if (item.diseaseType) {
              Row({ space: 4 }) {
                Text('类型:')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Text(item.diseaseType)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_PRIMARY)
              }
            }

            if (item.severity) {
              Row({ space: 4 }) {
                Text('程度:')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Text(item.severity)
                  .fontSize(FontSizes.SMALL)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.getSeverityColor(item.severity))
              }
            }
          }

          // 置信度级别
          if (item.confidenceLevel) {
            Row({ space: 8 }) {
              Text('置信度:')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
              Text(item.confidenceLevel)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.PRIMARY)
            }
          }

          // 检测时间
          Text(item.detectTime)
            .fontSize(FontSizes.TINY)
            .fontColor(Colors.TEXT_DISABLED)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      // AI诊断结果摘要
      if (item.aiDiagnosis) {
        Column({ space: 4 }) {
          Text('🤖 AI诊断摘要')
            .fontSize(FontSizes.SMALL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
          Text(item.aiDiagnosis)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .padding(8)
        .backgroundColor(Colors.BACKGROUND)
        .borderRadius(6)
        .alignItems(HorizontalAlign.Start)
      }

      // 操作按钮
      Row({ space: 12 }) {
        Text('查看详情')
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.PRIMARY)
          .onClick(() => {
            console.info('[DetectionHistory] 查看详情:', item.id);
            router.pushUrl({
              url: 'pages/profile/DetectionDetail',
              params: {
                recordId: item.id
              }
            }).catch((err: Error) => {
              console.error('[DetectionHistory] 跳转详情页失败:', err);
              this.showToast('打开详情失败');
            });
          })

        Text('删除')
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.ERROR)
          .onClick(() => {
            this.deleteRecord(item.id);
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    }
    .width('100%')
    .padding(Spacing.MEDIUM)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(12)
  }

  // 空状态视图
  @Builder
  EmptyView() {
    Column({ space: 16 }) {
      Text('📋')
        .fontSize(64)
        .opacity(0.3)

      Text('暂无检测历史')
        .fontSize(FontSizes.MEDIUM)
        .fontColor(Colors.TEXT_SECONDARY)

      Text('使用AI检测功能后，记录会显示在这里')
        .fontSize(FontSizes.SMALL)
        .fontColor(Colors.TEXT_DISABLED)
    }
    .width('100%')
    .height('60%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Stack() {
      // 主要内容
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

          Text('检测历史')
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .layoutWeight(1)
            .margin({ left: 12 })

          Text('清空')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.ERROR)
            .onClick(() => {
              this.clearAllHistory();
            })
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
        } else if (this.isEmpty) {
          this.EmptyView()
        } else {
          Scroll() {
            Column({ space: 12 }) {
              // 统计信息
              Row({ space: 16 }) {
                Column({ space: 4 }) {
                  Text(`${this.stats.totalCount}`)
                    .fontSize(FontSizes.LARGE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Colors.PRIMARY)
                  Text('总检测次数')
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Center)

                Column({ space: 4 }) {
                  Text(`${this.stats.healthyCount}`)
                    .fontSize(FontSizes.LARGE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Colors.SUCCESS)
                  Text('健康')
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Center)

                Column({ space: 4 }) {
                  Text(`${this.stats.diseaseCount}`)
                    .fontSize(FontSizes.LARGE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Colors.ERROR)
                  Text('病害')
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Center)
              }
              .width('100%')
              .padding(16)
              .backgroundColor(Colors.SURFACE)
              .borderRadius(12)

              // 历史记录列表
              ForEach(this.historyList, (item: DetectionRecord) => {
                this.HistoryItemBuilder(item)
              }, (item: DetectionRecord) => item.id)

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
      
      // 图片预览弹窗
      if (this.showImagePreview) {
        this.ImagePreviewDialog()
      }
    }
    .width('100%')
    .height('100%')
  }

  // 图片预览弹窗组件
  @Builder
  ImagePreviewDialog() {
    Stack() {
      // 背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Black)
        .opacity(0.8)
        .onClick(() => {
          this.showImagePreview = false;
          console.info('[DetectionHistory] 📷 关闭图片预览');
        })

      // 图片内容
      Column() {
        Image(this.previewImageUrl)
          .width('90%')
          .height('80%')
          .objectFit(ImageFit.Contain)
          .borderRadius(8)
          .onClick(() => {
            // 点击图片也关闭预览
            this.showImagePreview = false;
            console.info('[DetectionHistory] 📷 点击图片关闭预览');
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
  }
}

