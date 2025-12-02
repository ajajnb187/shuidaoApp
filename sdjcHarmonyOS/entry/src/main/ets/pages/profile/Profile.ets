// 个人中心页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { UserManager, User, UserStats } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing, Routes } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { ImageUtils, DateUtils } from '../../utils/CommonUtils';

@Component
export struct Profile {
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  @State userStats: UserStats = {
    loginCount: 0,
    lastLoginTime: undefined
  };
  @State isLoading: boolean = false;

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();
  
  // 刷新回调注册函数（从父组件传入）
  registerRefresh?: (callback: () => Promise<void>) => void;

  // 初始化数据
  aboutToAppear() {
    this.loadUserInfo();
    
    // 注册刷新回调
    if (this.registerRefresh) {
      this.registerRefresh(this.refreshData.bind(this));
    }
  }
  
  // 刷新数据的方法
  private async refreshData(): Promise<void> {
    console.info('[Profile] 开始刷新个人中心数据');
    await this.loadUserInfo();
    console.info('[Profile] 个人中心数据刷新完成');
  }

  // 加载用户信息（从服务器获取最新数据）
  private async loadUserInfo() {
    try {
      this.isLoading = true;
      
      const response = await this.apiService.getUserInfo();
      if (response.success && response.data) {
        this.currentUser = response.data;
        this.loadUserStats();
      }
    } catch (error) {
      console.error('加载用户信息失败:', error);
      // 如果网络请求失败，使用本地缓存的用户信息
      this.currentUser = this.userManager.getCurrentUser();
      this.loadUserStats();
    } finally {
      this.isLoading = false;
    }
  }

  // 加载用户统计数据
  private loadUserStats() {
    if (this.currentUser && this.currentUser.stats) {
      this.userStats = {
        loginCount: this.currentUser.stats.loginCount,
        lastLoginTime: this.currentUser.stats.lastLoginTime
      };
    }
  }

  /**
   * 🔥 将MinIO头像URL转换为后端代理URL
   * 解决HarmonyOS模拟器无法直接访问MinIO签名URL的问题
   * 
   * MinIO URL格式: http://localhost:9000/user-avatars/xxx.jpg?签名参数
   * 代理URL格式: http://10.0.2.2:8084/api/user/avatar-proxy/xxx.jpg
   */
  private convertAvatarToProxyUrl(minioUrl: string | undefined): string | undefined {
    if (!minioUrl) return undefined;
    
    try {
      // 匹配 MinIO URL 中的对象名（user-avatars bucket）
      const match = minioUrl.match(/user-avatars\/([^?]+)/);
      if (match && match[1]) {
        const objectName = match[1];
        // 使用后端代理接口
        const proxyUrl = `http://10.0.2.2:8084/api/user/avatar-proxy/${objectName}`;
        console.info('[Profile] 🔄 头像URL转换 - 原始:', minioUrl);
        console.info('[Profile] 🔄 头像URL转换 - 代理:', proxyUrl);
        return proxyUrl;
      }
    } catch (e) {
      console.error('[Profile] ❌ 头像URL转换失败:', e);
    }
    
    return minioUrl; // 转换失败，返回原URL
  }

  // 退出登录
  private async logout() {
    try {
      this.isLoading = true;
      
      // 调用API登出
      await this.apiService.logout();
      
      // 跳转到登录页面
      router.pushUrl({
        url: 'pages/auth/Login'
      }, router.RouterMode.Single);
    } catch (error) {
      console.error('登出失败:', error);
      // 即使API调用失败，也要清除本地数据并跳转
      this.userManager.logout();
      router.pushUrl({
        url: 'pages/auth/Login'
      }, router.RouterMode.Single);
    } finally {
      this.isLoading = false;
    }
  }

  // 编辑个人信息
  private editProfile() {
    console.info('[Profile] 跳转到编辑资料页面');
    router.pushUrl({
      url: 'pages/profile/EditProfile'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  // 修改密码
  private changePassword() {
    console.info('[Profile] 跳转到修改密码页面');
    router.pushUrl({
      url: 'pages/profile/ChangePassword'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  // 显示Toast提示
  private showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  // 跳转到我的收藏
  private goToFavorites() {
    console.info('[Profile] 跳转到我的收藏页面');
    router.pushUrl({
      url: 'pages/profile/MyFavorites'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  // 跳转到我的帖子
  private goToMyPosts() {
    console.info('[Profile] 跳转到我的帖子页面');
    router.pushUrl({
      url: 'pages/profile/MyPosts'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  // 跳转到检测历史
  private goToDetectionHistory() {
    console.info('[Profile] 跳转到检测历史页面');
    router.pushUrl({
      url: 'pages/profile/DetectionHistory'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  // 跳转到设置
  private goToSettings() {
    console.info('[Profile] 跳转到设置页面');
    router.pushUrl({
      url: 'pages/profile/Settings'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  // 跳转到关于我们
  private goToAbout() {
    console.info('[Profile] 跳转到关于页面');
    router.pushUrl({
      url: 'pages/profile/About'
    }).catch((error: Error) => {
      console.error('[Profile] 跳转失败:', error);
    });
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        // 用户信息卡片
        Column({ space: 16 }) {
          // 头像和基本信息
          Row({ space: 16 }) {
            // 用户头像
            Image(this.convertAvatarToProxyUrl(this.currentUser?.avatar) || ImageUtils.getDefaultAvatar(this.currentUser?.username || ''))
              .width(80)
              .height(80)
              .borderRadius(40)
              .backgroundColor(Colors.BACKGROUND)

            // 用户信息
            Column({ space: 6 }) {
              Text(this.currentUser?.nickname || '未设置昵称')
                .fontSize(FontSizes.EXTRA_LARGE)
                .fontWeight(FontWeight.Bold)
                .fontColor(Colors.TEXT_PRIMARY)

              Text(`@${this.currentUser?.username || ''}`)
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)

              // 地址信息
              if (this.currentUser?.address) {
                Row({ space: 6 }) {
                  Text('📍')
                    .fontSize(FontSizes.SMALL)
                  Text(this.currentUser.address)
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_DISABLED)
                }
              }

              if (this.currentUser?.createTime) {
                Text(`加入时间：${DateUtils.formatDate(this.currentUser.createTime)}`)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_DISABLED)
              }
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          // 编辑按钮
          CustomButton({
            text: '编辑个人信息',
            type: ButtonType.OUTLINE,
            buttonSize: ButtonSize.MEDIUM,
            fullWidth: true,
            onButtonClick: () => {
              this.editProfile();
            }
          })
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)

        // 数据统计卡片
        Column({ space: 12 }) {
          Text('我的数据')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Grid() {
            GridItem() {
              Column({ space: 8 }) {
                Text('🔑')
                  .fontSize(32)

                Text(`${this.userStats.loginCount}`)
                  .fontSize(FontSizes.EXTRA_LARGE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.PRIMARY)

                Text('登录次数')
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
              .width('100%')
              .height(100)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
            }

            GridItem() {
              Column({ space: 8 }) {
                Text('⏰')
                  .fontSize(32)

                Text(this.userStats.lastLoginTime ? 
                  DateUtils.formatDate(this.userStats.lastLoginTime) : '未知')
                  .fontSize(FontSizes.MEDIUM)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.SUCCESS)
                  .textAlign(TextAlign.Center)

                Text('最后登录')
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
              .width('100%')
              .height(100)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
            }
          }
          .columnsTemplate('1fr 1fr')
          .rowsTemplate('1fr')
          .columnsGap(12)
          .width('100%')
          .height(120)
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)

        // 功能菜单
        Column({ space: 0 }) {
          // 我的收藏
          Row({ space: 12 }) {
            Text('⭐')
              .fontSize(FontSizes.LARGE)

            Text('我的收藏')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .layoutWeight(1)

            Text('>')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(56)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .backgroundColor(Colors.SURFACE)
          .clickEffect({ level: ClickEffectLevel.LIGHT })
          .enabled(true)
          .onClick(() => {
            this.goToFavorites();
          })

          Divider()
            .color(Colors.DIVIDER)

          // 我的帖子
          Row({ space: 12 }) {
            Text('📝')
              .fontSize(FontSizes.LARGE)

            Text('我的帖子')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .layoutWeight(1)

            Text('>')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(56)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .backgroundColor(Colors.SURFACE)
          .clickEffect({ level: ClickEffectLevel.LIGHT })
          .enabled(true)
          .onClick(() => {
            this.goToMyPosts();
          })

          Divider()
            .color(Colors.DIVIDER)

          // 检测历史
          Row({ space: 12 }) {
            Text('📋')
              .fontSize(FontSizes.LARGE)

            Text('检测历史')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .layoutWeight(1)

            Text('>')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(56)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .backgroundColor(Colors.SURFACE)
          .clickEffect({ level: ClickEffectLevel.LIGHT })
          .enabled(true)
          .onClick(() => {
            this.goToDetectionHistory();
          })

          Divider()
            .color(Colors.DIVIDER)

          // 修改密码
          Row({ space: 12 }) {
            Text('🔑')
              .fontSize(FontSizes.LARGE)

            Text('修改密码')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .layoutWeight(1)

            Text('>')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(56)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .backgroundColor(Colors.SURFACE)
          .clickEffect({ level: ClickEffectLevel.LIGHT })
          .enabled(true)
          .onClick(() => {
            console.info('[Profile] 🔑 点击了修改密码');
            this.changePassword();
          })

          Divider()
            .color(Colors.DIVIDER)

          // 设置
          Row({ space: 12 }) {
            Text('⚙️')
              .fontSize(FontSizes.LARGE)

            Text('设置')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .layoutWeight(1)

            Text('>')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(56)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .backgroundColor(Colors.SURFACE)
          .clickEffect({ level: ClickEffectLevel.LIGHT })
          .enabled(true)
          .onClick(() => {
            this.goToSettings();
          })

          Divider()
            .color(Colors.DIVIDER)

          // 关于我们
          Row({ space: 12 }) {
            Text('ℹ️')
              .fontSize(FontSizes.LARGE)

            Text('关于我们')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_PRIMARY)
              .layoutWeight(1)

            Text('>')
              .fontSize(FontSizes.MEDIUM)
              .fontColor(Colors.TEXT_DISABLED)
          }
          .width('100%')
          .height(56)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .backgroundColor(Colors.SURFACE)
          .clickEffect({ level: ClickEffectLevel.LIGHT })
          .enabled(true)
          .onClick(() => {
            this.goToAbout();
          })
        }
        .borderRadius(12)
        .clip(true)

        // 退出登录按钮
        CustomButton({
          text: '退出登录',
          type: ButtonType.OUTLINE,
          buttonSize: ButtonSize.LARGE,
          fullWidth: true,
          onButtonClick: () => {
            this.logout();
          }
        })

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



