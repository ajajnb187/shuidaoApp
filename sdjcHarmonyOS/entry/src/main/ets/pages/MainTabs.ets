// 主页面Tab布局
import { Colors, FontSizes } from '../constants/AppConstants';
import { Home } from './home/Home';
import { Detection } from './detection/Detection';
import { FarmManagement } from './farm/FarmManagement';
import { Community } from './community/Community';
import { Profile } from './profile/Profile';

interface TabItem {
  name: string;
  icon: Resource;
  activeIcon: Resource;
}

@Entry
@Component
struct MainTabs {
  @State currentIndex: number = 0;
  @State isRefreshing: boolean = false;
  
  // Tabs控制器
  private tabsController: TabsController = new TabsController();
  
  // 各个Tab页面的刷新回调
  private homeRefreshCallback?: () => Promise<void>;
  private farmRefreshCallback?: () => Promise<void>;
  private communityRefreshCallback?: () => Promise<void>;
  private profileRefreshCallback?: () => Promise<void>;
  
  // 检测页面的相册触发回调
  private detectionSelectImageCallback?: () => void;
  
  // 社区页面打开发布框回调
  private communityOpenPublishCallback?: () => void;
  
  // 监听切换到社区Tab的信号
  @StorageLink('switchToCommunityTab') switchToCommunitySignal: number = 0;

  // Tab配置
  private tabsData: TabItem[] = [
    {
      name: '首页',
      icon: $rawfile('icons/home.svg'),
      activeIcon: $rawfile('icons/home_active.svg')
    },
    {
      name: '检测',
      icon: $rawfile('icons/detection.svg'),
      activeIcon: $rawfile('icons/detection_active.svg')
    },
    {
      name: '农事',
      icon: $rawfile('icons/farm.svg'),
      activeIcon: $rawfile('icons/farm_active.svg')
    },
    {
      name: '社区',
      icon: $rawfile('icons/community.svg'),
      activeIcon: $rawfile('icons/community_active.svg')
    },
    {
      name: '我的',
      icon: $rawfile('icons/profile.svg'),
      activeIcon: $rawfile('icons/profile_active.svg')
    }
  ];

  // 标记是否需要在切换到检测Tab时自动打开相册
  private shouldOpenGalleryOnSwitch: boolean = false;
  
  // 标记是否需要在切换到社区Tab时自动打开发布框
  private shouldOpenPublishOnSwitch: boolean = false;
  
  // 切换到检测页并自动打开相册
  private switchToDetectionAndOpenGallery = () => {
    console.info('[MainTabs] 切换到检测页并打开相册');
    
    // 设置标志
    this.shouldOpenGalleryOnSwitch = true;
    
    // 使用TabsController切换到检测Tab（索引为1）
    this.tabsController.changeIndex(1);
    console.info('[MainTabs] 已调用changeIndex(1)切换到检测页');
  }
  
  // 监听切换到社区Tab的信号
  private lastSwitchSignal: number = 0;
  
  // 处理Tab切换完成后的操作
  private handleTabSwitchComplete(index: number) {
    console.info(`[MainTabs] Tab切换完成，当前index: ${index}`);
    
    // 如果是切换到检测Tab且需要打开相册
    if (index === 1 && this.shouldOpenGalleryOnSwitch) {
      this.shouldOpenGalleryOnSwitch = false;
      
      console.info('[MainTabs] 延迟触发打开相册');
      // 延迟确保Detection组件完全初始化
      setTimeout(() => {
        if (this.detectionSelectImageCallback) {
          console.info('[MainTabs] 触发打开相册');
          this.detectionSelectImageCallback();
        } else {
          console.error('[MainTabs] 相册回调未注册');
        }
      }, 800);  // 增加延迟时间确保组件初始化
    }
    
    // 如果是切换到社区Tab且需要打开发布框
    if (index === 3 && this.shouldOpenPublishOnSwitch) {
      this.shouldOpenPublishOnSwitch = false;
      
      console.info('[MainTabs] 延迟触发打开发布框');
      setTimeout(() => {
        if (this.communityOpenPublishCallback) {
          console.info('[MainTabs] 触发打开发布框');
          this.communityOpenPublishCallback();
        } else {
          console.error('[MainTabs] 发布框回调未注册');
        }
      }, 500);
    }
  }
  
  // 组件初始化
  aboutToAppear() {
    // 使用定时器检查切换信号（每100ms检查一次）
    setInterval(() => {
      const switchSignal = AppStorage.get<number>('switchToCommunityTab');
      if (switchSignal && switchSignal > 0 && switchSignal !== this.lastSwitchSignal) {
        this.lastSwitchSignal = switchSignal;
        console.info('[MainTabs] 收到切换到社区Tab信号:', switchSignal);
        
        // 设置标志
        this.shouldOpenPublishOnSwitch = true;
        
        // 切换到社区Tab（索引为3）
        this.tabsController.changeIndex(3);
        console.info('[MainTabs] 已切换到社区Tab');
      }
    }, 100);
  }

  // 手动触发当前Tab页面的刷新
  private refreshCurrentTab() {
    const currentIndex = this.currentIndex;
    console.info(`[MainTabs] 开始刷新Tab ${currentIndex}`);
    
    // 异步执行刷新，但立即返回
    Promise.resolve().then(async () => {
      try {
        switch (currentIndex) {
          case 0: // 首页
            if (this.homeRefreshCallback) {
              await this.homeRefreshCallback();
            }
            break;
          case 2: // 农事管理
            if (this.farmRefreshCallback) {
              await this.farmRefreshCallback();
            }
            break;
          case 3: // 社区
            if (this.communityRefreshCallback) {
              await this.communityRefreshCallback();
            }
            break;
          case 4: // 个人中心
            if (this.profileRefreshCallback) {
              await this.profileRefreshCallback();
            }
            break;
        }
        console.info(`[MainTabs] Tab ${currentIndex} 刷新完成`);
      } catch (error) {
        console.error(`[MainTabs] Tab ${currentIndex} 刷新失败:`, error);
      } finally {
        // 关闭刷新状态 - 在下一个tick执行，确保UI更新
        setTimeout(() => {
          this.isRefreshing = false;
          console.info(`[MainTabs] 刷新状态已关闭，isRefreshing=${this.isRefreshing}`);
        }, 300); // 给一点延迟让用户看到刷新完成
      }
    });
  }

  @Builder
  TabBuilder(index: number) {
    Column({ space: 4 }) {
      // 根据当前选中状态显示不同的SVG图标
      Image(this.currentIndex === index ? this.tabsData[index].activeIcon : this.tabsData[index].icon)
        .width(24)
        .height(24)
        .objectFit(ImageFit.Contain)

      Text(this.tabsData[index].name)
        .fontSize(FontSizes.SMALL)
        .fontColor(this.currentIndex === index ? Colors.PRIMARY : Colors.TEXT_SECONDARY)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Column() {
      Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
        // 首页
        TabContent() {
          Refresh({ refreshing: this.isRefreshing }) {
            Home({ 
              registerRefresh: (callback: () => Promise<void>) => {
                this.homeRefreshCallback = callback;
              },
              onQuickDetect: this.switchToDetectionAndOpenGallery
            })
          }
          .onRefreshing(() => {
            if (!this.isRefreshing) {
              this.isRefreshing = true;
              this.refreshCurrentTab();
            }
          })
        }
        .tabBar(this.TabBuilder(0))

        // 检测页
        TabContent() {
          Detection({
            onRegisterSelectImage: (callback: () => void) => {
              this.detectionSelectImageCallback = callback;
              console.info('[MainTabs] Detection回调已注册');
            }
          })
        }
        .tabBar(this.TabBuilder(1))

        // 农事管理
        TabContent() {
          Refresh({ refreshing: this.isRefreshing }) {
            FarmManagement({ 
              registerRefresh: (callback: () => Promise<void>) => {
                this.farmRefreshCallback = callback;
              }
            })
          }
          .onRefreshing(() => {
            if (!this.isRefreshing) {
              this.isRefreshing = true;
              this.refreshCurrentTab();
            }
          })
        }
        .tabBar(this.TabBuilder(2))

        // 社区讨论
        TabContent() {
          Refresh({ refreshing: this.isRefreshing }) {
            Community({ 
              registerRefresh: (callback: () => Promise<void>) => {
                this.communityRefreshCallback = callback;
              },
              onRegisterOpenPublish: (callback: () => void) => {
                this.communityOpenPublishCallback = callback;
                console.info('[MainTabs] Community发布框回调已注册');
              }
            })
          }
          .onRefreshing(() => {
            if (!this.isRefreshing) {
              this.isRefreshing = true;
              this.refreshCurrentTab();
            }
          })
        }
        .tabBar(this.TabBuilder(3))

        // 个人中心
        TabContent() {
          Refresh({ refreshing: this.isRefreshing }) {
            Profile({ 
              registerRefresh: (callback: () => Promise<void>) => {
                this.profileRefreshCallback = callback;
              }
            })
          }
          .onRefreshing(() => {
            if (!this.isRefreshing) {
              this.isRefreshing = true;
              this.refreshCurrentTab();
            }
          })
        }
        .tabBar(this.TabBuilder(4))
      }
      .vertical(false)
      .scrollable(false)
      .barMode(BarMode.Fixed)
      .barHeight(60)
      .animationDuration(300)
      .onChange((index: number) => {
        console.info(`[MainTabs] onChange触发，切换到Tab ${index}`);
        this.currentIndex = index;
        
        // 延迟一下确保TabContent组件已创建
        setTimeout(() => {
          this.handleTabSwitchComplete(index);
        }, 100);
      })
      .backgroundColor(Colors.BACKGROUND)
      .barBackgroundColor(Colors.SURFACE)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
  }
  
}
