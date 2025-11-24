// 首页
import router from '@ohos.router';
import { UserManager, User } from '../../models/UserModel';
import { Colors, FontSizes, Spacing, Routes } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { DateUtils, NumberUtils } from '../../utils/CommonUtils';
import { DetectionCacheService, CachedDetectionRecord, HomeDetectionFormat } from '../../services/DetectionCacheService';

interface RecentDetection {
  id: string;
  diseaseType: string;
  severity: string;
  date: string;
  confidence: number;
  recordId: string; // 用于详情查看
}

@Component
export struct Home {
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  @State currentDate: string = DateUtils.formatDate(new Date());
  @State recentDetections: RecentDetection[] = [];
  @State isLoadingDetections: boolean = false;
  @State isButtonPressed: boolean = false;

  private cacheService = DetectionCacheService.getInstance();
  
  // 刷新回调注册函数（从父组件传入）
  registerRefresh?: (callback: () => Promise<void>) => void;
  
  // 快速检测回调（从父组件传入）
  onQuickDetect?: () => void;

  aboutToAppear() {
    // 加载真实的检测记录
    this.loadRecentDetections();
    
    // 注册刷新回调
    if (this.registerRefresh) {
      this.registerRefresh(this.refreshData.bind(this));
    }
  }
  
  // 刷新数据的方法
  private async refreshData(): Promise<void> {
    console.info('[Home] 开始刷新首页数据');
    this.currentDate = DateUtils.formatDate(new Date());
    await this.loadRecentDetections();
    console.info('[Home] 首页数据刷新完成');
  }

  // 从缓存加载最近检测记录
  private async loadRecentDetections() {
    try {
      this.isLoadingDetections = true;
      console.info('[Home] 开始加载最近检测记录');

      const cachedRecords = await this.cacheService.getDetectionRecords();
      console.info(`[Home] 加载到 ${cachedRecords.length} 条缓存记录`);

      // 转换为首页显示格式
      this.recentDetections = cachedRecords.map(record => 
        this.cacheService.convertToHomeFormat(record)
      );

      console.info(`[Home] 最近检测记录加载完成，共 ${this.recentDetections.length} 条`);

    } catch (error) {
      console.error('[Home] 加载最近检测记录失败:', error);
      this.recentDetections = []; // 失败时显示空列表
    } finally {
      this.isLoadingDetections = false;
    }
  }

  // 查看检测记录详情
  private async viewDetectionDetail(recordId: string) {
    try {
      console.info(`[Home] 查看检测记录详情: ${recordId}`);
      
      const record = await this.cacheService.getDetectionRecordById(recordId);
      
      if (!record) {
        AlertDialog.show({
          title: '记录不存在',
          message: '检测记录可能已被清理，请重新进行检测。',
          primaryButton: {
            value: '确定',
            action: () => {}
          }
        });
        return;
      }

      // 显示详细信息弹窗
      this.showDetailDialog(record);
      
    } catch (error) {
      console.error('[Home] 查看检测记录详情失败:', error);
      AlertDialog.show({
        title: '查看失败',
        message: '获取检测记录详情失败，请稍后重试。',
        primaryButton: {
          value: '确定',
          action: () => {}
        }
      });
    }
  }

  // 显示详情弹窗
  private showDetailDialog(record: CachedDetectionRecord) {
    const diseases = record.detectionResult.detectedDiseases.map((disease) => 
      `${disease.name}(${(disease.confidence * 100).toFixed(1)}%)`
    ).join('、');

    const diagnosisPreview = this.cacheService.formatAIDiagnosisForDisplay(record.aiDiagnosis);

    AlertDialog.show({
      title: `检测记录 - ${record.createdAt}`,
      message: `检测到的病虫害：\n${diseases}\n\nAI诊断摘要：\n${diagnosisPreview}`,
      primaryButton: {
        value: '查看完整诊断',
        action: () => {
          // 这里可以跳转到详细页面或显示完整对话框
          this.showFullDiagnosisDialog(record);
        }
      },
      secondaryButton: {
        value: '关闭',
        action: () => {}
      }
    });
  }

  // 显示完整诊断对话框
  private showFullDiagnosisDialog(record: CachedDetectionRecord) {
    AlertDialog.show({
      title: '完整AI诊断',
      message: record.aiDiagnosis,
      primaryButton: {
        value: '确定',
        action: () => {}
      }
    });
  }

  // 快速检测
  private quickDetection() {
    if (this.onQuickDetect) {
      this.onQuickDetect();
    } else {
      console.warn('[Home] onQuickDetect回调未注册');
    }
  }

  // 获取严重程度颜色
  private getSeverityColor(severity: string): string {
    switch (severity) {
      case 'light': return Colors.SUCCESS;
      case 'moderate': return Colors.WARNING;
      case 'severe': return Colors.ERROR;
      default: return Colors.TEXT_SECONDARY;
    }
  }

  // 获取严重程度文本
  private getSeverityText(severity: string): string {
    switch (severity) {
      case 'light': return '轻度';
      case 'moderate': return '中度';
      case 'severe': return '重度';
      default: return '未知';
    }
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        // 顶部问候
        Row() {
          Column({ space: 4 }) {
            Text(`你好，${this.currentUser?.nickname || '农民朋友'}`)
              .fontSize(FontSizes.EXTRA_LARGE)
              .fontWeight(FontWeight.Bold)
              .fontColor(Colors.TEXT_PRIMARY)

            Text(`今天是 ${this.currentDate}，祝您农事顺利`)
              .fontSize(FontSizes.NORMAL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          // 用户头像
          Image(this.currentUser?.avatar || $r('app.media.startIcon'))
            .width(48)
            .height(48)
            .borderRadius(24)
            .backgroundColor(Colors.SURFACE)
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)

        // 智能检测大圆按钮
        Column({ space: 0 }) {
          Stack() {
            // 外层光晕效果
            Column()
              .width(200)
              .height(200)
              .borderRadius(100)
              .backgroundColor('#4CAF50')
              .opacity(0.2)
              .blur(20)
            
            // 主按钮
            Column({ space: 12 }) {
              Text('🌾')
                .fontSize(56)
                .animation({
                  duration: 2000,
                  iterations: -1,
                  curve: Curve.EaseInOut
                })
              
              Text('智能检测')
                .fontSize(FontSizes.EXTRA_LARGE)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
              
              Text('点击开始')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Color.White)
                .opacity(0.9)
            }
            .width(180)
            .height(180)
            .borderRadius(90)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .linearGradient({
              angle: 135,
              colors: [
                ['#66BB6A', 0.0],
                ['#43A047', 0.5],
                ['#2E7D32', 1.0]
              ]
            })
            .shadow({
              radius: this.isButtonPressed ? 15 : 30,
              color: '#4CAF50',
              offsetX: 0,
              offsetY: this.isButtonPressed ? 3 : 8
            })
            .scale({
              x: this.isButtonPressed ? 0.95 : 1.0,
              y: this.isButtonPressed ? 0.95 : 1.0
            })
            .animation({
              duration: 150,
              curve: Curve.FastOutSlowIn
            })
            .onClick(() => {
              this.quickDetection();
            })
            .onTouch((event: TouchEvent) => {
              if (event.type === TouchType.Down) {
                this.isButtonPressed = true;
              } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                this.isButtonPressed = false;
              }
            })
          }
          .width('100%')
          .height(240)
          .alignContent(Alignment.Center)
          
          // 说明文字
          Column({ space: 4 }) {
            Text('拍照或选择图片')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .fontWeight(FontWeight.Medium)
            
            Text('快速识别水稻病虫害，获取AI诊断方案')
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .padding({ top: 16 })
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)

        // 最近检测记录
        Column({ space: 12 }) {
          Row() {
            Text('最近检测')
              .fontSize(FontSizes.LARGE)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)

            Blank()

            if (this.recentDetections.length > 0) {
              Text(`共${this.recentDetections.length}条记录`)
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)
            }
          }
          .width('100%')

          // 加载状态
          if (this.isLoadingDetections) {
            Row({ space: 12 }) {
              LoadingProgress()
                .width(24)
                .height(24)
                .color(Colors.PRIMARY)
              
              Text('加载检测记录中...')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)
            }
            .width('100%')
            .height(60)
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            .backgroundColor(Colors.BACKGROUND)
            .borderRadius(8)
          } else if (this.recentDetections.length === 0) {
            // 空状态
            Column({ space: 8 }) {
              Text('📝')
                .fontSize(32)
                .opacity(0.3)
              
              Text('暂无检测记录')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)
              
              Text('完成首次检测后，记录将显示在这里')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_DISABLED)
            }
            .width('100%')
            .height(120)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .backgroundColor(Colors.BACKGROUND)
            .borderRadius(8)
          } else {
            // 检测记录列表
            ForEach(this.recentDetections, (detection: RecentDetection) => {
              Row({ space: 12 }) {
                // 疾病图标
                Column() {
                  Text('🦠')
                    .fontSize(24)
                }
                .width(48)
                .height(48)
                .backgroundColor(this.getSeverityColor(detection.severity) + '20')
                .borderRadius(24)
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)

                // 检测信息
                Column({ space: 4 }) {
                  Row() {
                    Text(detection.diseaseType)
                      .fontSize(FontSizes.MEDIUM)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Colors.TEXT_PRIMARY)

                    Blank()

                    Text(this.getSeverityText(detection.severity))
                      .fontSize(FontSizes.SMALL)
                      .fontColor(this.getSeverityColor(detection.severity))
                      .backgroundColor(this.getSeverityColor(detection.severity) + '20')
                      .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                      .borderRadius(4)
                  }
                  .width('100%')

                  Row() {
                    Text(`检测时间：${detection.date}`)
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)

                    Blank()

                    Text(`置信度：${(detection.confidence * 100).toFixed(0)}%`)
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)
                  }
                  .width('100%')
                }
                .layoutWeight(1)
              }
              .width('100%')
              .padding(12)
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
              .onClick(() => {
                // 查看检测记录详情
                this.viewDetectionDetail(detection.recordId);
              })
            })
          }
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)

        // 今日农事提醒
        Column({ space: 12 }) {
          Text('今日农事提醒')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Row({ space: 12 }) {
            Text('📅')
              .fontSize(24)

            Column({ space: 4 }) {
              Text('暂无今日农事安排')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)

              Text('点击添加农事活动安排')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_DISABLED)
            }
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Colors.BACKGROUND)
          .borderRadius(8)
          .onClick(() => {
            // 跳转到农事管理页面
          })
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)

        // 底部间距
        Column()
          .height(20)
      }
      .width('100%')
      .padding(Spacing.MEDIUM)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
    .scrollable(ScrollDirection.Vertical)
    .scrollBar(BarState.Auto)
  }
}
