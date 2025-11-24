// 应用启动页面
import router from '@ohos.router';
import { UserManager } from '../models/UserModel';
import { Colors, FontSizes, Routes } from '../constants/AppConstants';

@Entry
@Component
struct Index {
  @State isLoading: boolean = true;

  aboutToAppear() {
    // 检查用户登录状态
    this.checkLoginStatus();
  }

  private async checkLoginStatus() {
    try {
      console.info('[Index] 开始检查登录状态...');
      
      // 初始化UserManager（从本地存储加载用户数据）
      const userManager = UserManager.getInstance();
      await userManager.initialize();
      
      this.isLoading = false;
      
      if (userManager.isUserLoggedIn()) {
        // 已登录，跳转到主页面
        console.info('[Index] 用户已登录，跳转到主页面');
        router.pushUrl({
          url: 'pages/MainTabs'
        }, router.RouterMode.Single);
      } else {
        // 未登录，跳转到登录页面  
        console.info('[Index] 用户未登录，跳转到登录页面');
        router.pushUrl({
          url: 'pages/auth/Login'
        }, router.RouterMode.Single);
      }
    } catch (error) {
      console.error('[Index] 检查登录状态失败:', error);
      this.isLoading = false;
      
      // 如果检查失败，默认跳转到登录页面
      router.pushUrl({
        url: 'pages/auth/Login'
      }, router.RouterMode.Single);
    }
  }

  build() {
    Column() {
      // 启动页内容
      Column({ space: 24 }) {
        // Logo
        Image($r('app.media.startIcon'))
          .width(120)
          .height(120)
          .borderRadius(20)

        // 应用名称
        Text('稻香')
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.PRIMARY)

        // 副标题
        Text('智能水稻病虫害检测防治专家')
          .fontSize(FontSizes.MEDIUM)
          .fontColor(Colors.TEXT_SECONDARY)
          .textAlign(TextAlign.Center)

        // 加载指示器
        Column({ space: 12 }) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Colors.PRIMARY)

          Text('正在启动...')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
        }
        .margin({ top: 40 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor(Colors.BACKGROUND)
    }
    .width('100%')
    .height('100%')
  }
}