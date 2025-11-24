// 我的收藏页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { ApiService } from '../../services/ApiService';
import { Post } from '../../models/CommunityModel';

@Entry
@Component
struct MyFavorites {
  @State favoriteList: Post[] = [];
  @State isLoading: boolean = false;
  @State isEmpty: boolean = true;
  @State currentPage: number = 1;
  @State totalCount: number = 0;

  private apiService = ApiService.getInstance();
  private pageSize: number = 20;

  aboutToAppear() {
    this.loadFavorites();
  }

  // 加载收藏数据
  private async loadFavorites() {
    this.isLoading = true;
    
    try {
      const response = await this.apiService.getUserBookmarks(this.currentPage, this.pageSize);
      
      if (response.success && response.data) {
        this.favoriteList = response.data.posts || [];
        this.totalCount = response.data.total || 0;
        this.isEmpty = this.favoriteList.length === 0;
        console.info('[MyFavorites] 加载收藏成功，共', this.favoriteList.length, '条');
      } else {
        console.error('[MyFavorites] 加载收藏失败:', response.message);
        this.showToast('加载失败: ' + (response.message || '未知错误'));
        this.isEmpty = true;
      }
    } catch (error) {
      console.error('[MyFavorites] 加载收藏异常:', error);
      this.showToast('加载失败，请重试');
      this.isEmpty = true;
    } finally {
      this.isLoading = false;
    }
  }

  // 取消收藏
  private async removeFavorite(postId: number) {
    console.info('[MyFavorites] 取消收藏:', postId);
    
    try {
      const response = await this.apiService.toggleBookmark(postId);
      
      if (response.success) {
        // 从列表中移除
        this.favoriteList = this.favoriteList.filter(item => Number(item.id) !== postId);
        this.totalCount--;
        this.isEmpty = this.favoriteList.length === 0;
        this.showToast('已取消收藏');
      } else {
        this.showToast('操作失败: ' + (response.message || '未知错误'));
      }
    } catch (error) {
      console.error('[MyFavorites] 取消收藏失败:', error);
      this.showToast('操作失败，请重试');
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
    router.back({ url: 'pages/MainTabs' });
  }

  // 构建收藏项
  @Builder
  FavoriteItemBuilder(item: Post) {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        // 类型图标
        Text('💬')
          .fontSize(24)

        Column({ space: 6 }) {
          // 标题
          Text(item.title)
            .fontSize(FontSizes.MEDIUM)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          // 描述/内容
          if (item.content) {
            Text(item.content)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }

          // 作者和时间
          Row({ space: 12 }) {
            if (item.authorName) {
              Text(`作者: ${item.authorName}`)
                .fontSize(FontSizes.TINY)
                .fontColor(Colors.TEXT_DISABLED)
            }
            if (item.createTime) {
              Text(item.createTime)
                .fontSize(FontSizes.TINY)
                .fontColor(Colors.TEXT_DISABLED)
            }
          }

          // 统计信息
          Row({ space: 16 }) {
            Row({ space: 4 }) {
              Text('👁')
                .fontSize(FontSizes.TINY)
              Text(`${item.views || 0}`)
                .fontSize(FontSizes.TINY)
                .fontColor(Colors.TEXT_DISABLED)
            }
            Row({ space: 4 }) {
              Text('👍')
                .fontSize(FontSizes.TINY)
              Text(`${item.likes || 0}`)
                .fontSize(FontSizes.TINY)
                .fontColor(Colors.TEXT_DISABLED)
            }
            Row({ space: 4 }) {
              Text('💬')
                .fontSize(FontSizes.TINY)
              Text(`${item.comments || 0}`)
                .fontSize(FontSizes.TINY)
                .fontColor(Colors.TEXT_DISABLED)
            }
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      // 操作按钮
      Row({ space: 12 }) {
        CustomButton({
          text: '查看详情',
          type: ButtonType.TEXT,
          buttonSize: ButtonSize.SMALL,
          onButtonClick: () => {
            console.info('[MyFavorites] 查看详情:', item.id);
            // TODO: 跳转到帖子详情页
          }
        })

        CustomButton({
          text: '取消收藏',
          type: ButtonType.TEXT,
          buttonSize: ButtonSize.SMALL,
          onButtonClick: () => {
            this.removeFavorite(Number(item.id));
          }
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
      Text('⭐')
        .fontSize(64)
        .opacity(0.3)

      Text('还没有收藏内容')
        .fontSize(FontSizes.MEDIUM)
        .fontColor(Colors.TEXT_SECONDARY)

      Text('去社区逛逛，收藏感兴趣的内容吧')
        .fontSize(FontSizes.SMALL)
        .fontColor(Colors.TEXT_DISABLED)
    }
    .width('100%')
    .height('60%')
    .justifyContent(FlexAlign.Center)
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

        Text('我的收藏')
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
      } else if (this.isEmpty) {
        this.EmptyView()
      } else {
        Scroll() {
          Column({ space: 12 }) {
            // 收藏统计
            Row({ space: 12 }) {
              Text(`共${this.totalCount}条收藏`)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
            }
            .width('100%')
            .padding({ left: Spacing.SMALL })

            ForEach(this.favoriteList, (item: Post) => {
              this.FavoriteItemBuilder(item)
            }, (item: Post) => item.id.toString())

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

