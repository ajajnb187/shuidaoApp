// 首页
import router from '@ohos.router';
import { UserManager, User } from '../../models/UserModel';
import { Colors, FontSizes, Spacing, Routes } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { DateUtils, NumberUtils } from '../../utils/CommonUtils';
import { ApiService } from '../../services/ApiService';
import { ApiConfig } from '../../config/ApiConfig';

// 后端返回的检测记录数据结构
interface DetectionRecordData {
  id: number;
  diseaseName: string;
  severity: string;
  confidenceLevel: string;
  imageUrl: string;
  detectTime: string; // 检测时间（格式化后的字符串）
  createTime?: string;
  diseaseType?: string;
  userQuestion?: string;
  aiDiagnosis?: string;
}

// 首页显示的检测记录格式
interface RecentDetection {
  id: number;
  diseaseName: string;
  detectTime: string; // 检测时间
  imageUrl: string; // 图片URL
}

@Component
export struct Home {
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  @State currentDate: string = DateUtils.formatDate(new Date());
  @State recentDetections: RecentDetection[] = [];
  @State isLoadingDetections: boolean = false;
  @State isButtonPressed: boolean = false;

  private apiService = ApiService.getInstance();
  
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

  // 从后端API加载最近检测记录
  private async loadRecentDetections() {
    try {
      this.isLoadingDetections = true;
      console.info('[Home] 开始从API加载最近检测记录');

      const response = await this.apiService.getRecentDetections(3);
      
      if (response.success && response.data) {
        const records = response.data as DetectionRecordData[];
        console.info(`[Home] 成功获取 ${records.length} 条检测记录`);
        console.info(`[Home] 原始数据:`, JSON.stringify(records));
        
        // 转换为首页显示格式
        this.recentDetections = records.map((record: DetectionRecordData): RecentDetection => {
          console.info(`[Home] 处理记录 ID=${record.id}, 病害=${record.diseaseName}, 时间=${record.detectTime}, 图片=${record.imageUrl}`);
          
          // 🔥 转换MinIO URL为代理URL
          const proxyImageUrl = this.convertToProxyImageUrl(record.imageUrl);
          
          return {
            id: record.id || 0,
            diseaseName: record.diseaseName || '未知病害',
            detectTime: this.formatDateTime(record.detectTime),
            imageUrl: proxyImageUrl || ''
          };
        });
        
        console.info(`[Home] 最近检测记录加载完成，共 ${this.recentDetections.length} 条`);
      } else {
        console.warn('[Home] 获取检测记录失败:', response.message);
        this.recentDetections = [];
      }

    } catch (error) {
      console.error('[Home] 加载最近检测记录失败:', error);
      this.recentDetections = [];
    } finally {
      this.isLoadingDetections = false;
    }
  }

  /**
   * 🔥 将MinIO图片URL转换为后端代理URL
   * 解决HarmonyOS模拟器无法直接访问MinIO签名URL的问题
   * 
   * MinIO URL格式: http://localhost:9000/rice-disease-images/xxx.jpg?签名参数
   * 代理URL格式: http://10.0.2.2:8084/api/detection/image-proxy/xxx.jpg
   */
  private convertToProxyImageUrl(minioUrl: string | undefined): string | undefined {
    if (!minioUrl) return undefined;
    
    try {
      // 提取对象名（bucket后面的部分，去除签名参数）
      // 例如: http://localhost:9000/rice-disease-images/xxx.jpg?X-Amz-Algorithm=...
      // 提取: xxx.jpg
      const match = minioUrl.match(/rice-disease-images\/([^?]+)/);
      if (match && match[1]) {
        const objectName = match[1];
        // 使用后端代理接口
        const proxyUrl = `http://10.0.2.2:8084/api/detection/image-proxy/${objectName}`;
        console.info('[Home] 🔄 URL转换 - 原始:', minioUrl);
        console.info('[Home] 🔄 URL转换 - 代理:', proxyUrl);
        return proxyUrl;
      }
    } catch (e) {
      console.error('[Home] ❌ URL转换失败:', e);
    }
    
    return minioUrl; // 转换失败，返回原URL
  }

  // 格式化时间
  private formatDateTime(dateTimeStr: string): string {
    if (!dateTimeStr) return '未知时间';
    
    try {
      // 将 "yyyy-MM-dd HH:mm:ss" 格式转换为Date对象
      const date = new Date(dateTimeStr.replace(' ', 'T'));
      const now = new Date();
      const diff = now.getTime() - date.getTime();
      const minutes = Math.floor(diff / 60000);
      const hours = Math.floor(diff / 3600000);
      const days = Math.floor(diff / 86400000);
      
      if (minutes < 1) return '刚刚';
      if (minutes < 60) return `${minutes}分钟前`;
      if (hours < 24) return `${hours}小时前`;
      if (days < 7) return `${days}天前`;
      
      // 超过7天显示具体日期
      return `${date.getMonth() + 1}月${date.getDate()}日`;
    } catch (e) {
      console.error('[Home] 时间格式化失败:', e, '原始时间:', dateTimeStr);
      return dateTimeStr || '未知时间';
    }
  }

  // 快速检测
  private quickDetection() {
    if (this.onQuickDetect) {
      this.onQuickDetect();
    } else {
      console.warn('[Home] onQuickDetect回调未注册');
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
                // 检测图片（参考Detection.ets的显示方式）
                if (detection.imageUrl) {
                  Image(detection.imageUrl)
                    .width(100)
                    .height(100)
                    .objectFit(ImageFit.Cover)
                    .borderRadius(8)
                    .backgroundColor(Colors.BACKGROUND)
                } else {
                  // 无图片时显示占位图标
                  Column() {
                    Text('🌾')
                      .fontSize(40)
                  }
                  .width(100)
                  .height(100)
                  .backgroundColor('#F5F5F5')
                  .borderRadius(8)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)
                }

                // 检测信息：只显示病害名称和时间
                Column({ space: 8 }) {
                  // 病害名称
                  Text(detection.diseaseName)
                    .fontSize(FontSizes.LARGE)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Colors.TEXT_PRIMARY)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })

                  // 检测时间
                  Text(detection.detectTime)
                    .fontSize(FontSizes.NORMAL)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                .justifyContent(FlexAlign.Center)
              }
              .width('100%')
              .padding(16)
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(12)
            })
          }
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
