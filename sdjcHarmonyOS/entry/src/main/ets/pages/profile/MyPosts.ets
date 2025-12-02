// 我的帖子页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing, BusinessConstants } from '../../constants/AppConstants';
import { ApiService } from '../../services/ApiService';
import { Post, Comment, PostType } from '../../models/CommunityModel';
import { DateUtils } from '../../utils/CommonUtils';
import { UserManager } from '../../models/UserModel';
import { ImageUrlHelper } from '../../utils/ImageUrlHelper';

// 关键修复：定义接口替代对象字面量类型（放在文件顶部，组件外）
interface PostTypeConfig {
  name: string;
  color: string;
}

@Entry
@Component
struct MyPosts {
  @State posts: Post[] = [];
  @State isLoading: boolean = false;
  @State isEmpty: boolean = true;
  @State currentPage: number = 1;
  @State totalCount: number = 0;

  // 帖子详情相关状态
  @State selectedPost: Post | null = null;
  @State postComments: Comment[] = [];
  @State isLoadingComments: boolean = false;
  @State newComment: string = '';
  @State replyToComment: Comment | null = null;
  private postDetailDialogController: CustomDialogController | null = null;

  private apiService: ApiService = ApiService.getInstance();
  private userManager: UserManager = UserManager.getInstance();
  private pageSize: number = 20;

  aboutToAppear() {
    this.loadMyPosts();
  }

  // 加载我的帖子
  private async loadMyPosts() {
    this.isLoading = true;

    try {
      const currentUser = this.userManager.getCurrentUser();
      if (!currentUser) {
        this.showToast('请先登录');
        this.isEmpty = true;
        return;
      }

      const response = await this.apiService.getUserPosts(
        currentUser.id.toString(),
        this.currentPage,
        this.pageSize
      );

      if (response.success && response.data) {
        this.posts = response.data.posts || [];
        this.totalCount = response.data.total || 0;
        this.isEmpty = this.posts.length === 0;
        console.info('[MyPosts] 加载我的帖子成功，共', this.posts.length, '条');
      } else {
        console.error('[MyPosts] 加载帖子失败:', response.message);
        this.showToast('加载失败: ' + (response.message || '未知错误'));
        this.isEmpty = true;
      }
    } catch (error) {
      console.error('[MyPosts] 加载帖子异常:', error);
      this.showToast('加载失败，请重试');
      this.isEmpty = true;
    } finally {
      this.isLoading = false;
    }
  }

  // 删除帖子
  private async deletePost(post: Post) {
    console.info('[MyPosts] 准备删除帖子:', post.id);

    // 弹出确认对话框
    AlertDialog.show({
      title: '确认删除',
      message: `确定要删除帖子"${post.title}"吗？删除后将无法恢复。`,
      primaryButton: {
        value: '取消',
        action: () => {
          console.info('[MyPosts] 取消删除帖子');
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Colors.ERROR,
        action: async () => {
          console.info('[MyPosts] 确认删除帖子');
          await this.confirmDeletePost(post);
        }
      }
    });
  }

  // 确认删除帖子
  private async confirmDeletePost(post: Post) {
    try {
      const response = await this.apiService.deleteCommunityPost(post.id);
      if (response.success) {
        this.showToast('删除成功');
        // 从列表中移除
        this.posts = this.posts.filter(p => p.id !== post.id);
        this.totalCount--;
        this.isEmpty = this.posts.length === 0;
        console.info('[MyPosts] ✅ 帖子已删除');
      } else {
        this.showToast('删除失败：' + (response.message || '未知错误'));
      }
    } catch (error) {
      console.error('[MyPosts] ❌ 删除帖子失败:', error);
      this.showToast('网络连接失败，请重试');
    }
  }

  // 显示Toast
  private showToast(message: string) {
    promptAction.showToast({
      message: message,
      duration: 2000
    });
  }

  // 返回
  private goBack() {
    router.back();
  }

  // 关键修复：用接口替代对象字面量类型，默认对象绑定类型
  private getPostTypeConfig(type: PostType): PostTypeConfig {
    const typeKey = type.toString();
    // 类型断言：确保 config 符合 PostTypeConfig 接口（避免 any 类型）
    const config = BusinessConstants.POST_TYPES[typeKey] as PostTypeConfig | undefined;
    // 默认对象绑定接口类型（二选一：as 断言 或 显式声明变量）
    return config || ({
      name: '其他',
      color: Colors.TEXT_SECONDARY
    } as PostTypeConfig);
  }

  // 打开帖子详情
  private async openPostDetail(post: Post) {
    this.selectedPost = post;
    this.newComment = '';
    this.replyToComment = null;

    // 增加浏览量（本地）
    post.views += 1;

    // 从后端加载评论
    await this.loadPostComments(post.id);

    console.info('[MyPosts] 打开帖子详情:', post.title);

    // 使用CustomDialogController
    this.postDetailDialogController = new CustomDialogController({
      builder: () => {
        this.PostDetailDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[MyPosts] 帖子详情对话框被取消');
        this.selectedPost = null;
        this.postComments = [];
        this.newComment = '';
        this.replyToComment = null;
      }
    });

    this.postDetailDialogController.open();
    console.info('[MyPosts] ✅ 帖子详情对话框已打开');
  }

  // 加载帖子评论
  private async loadPostComments(postId: string) {
    this.isLoadingComments = true;
    this.postComments = [];

    try {
      const response = await this.apiService.getPostComments(postId);
      if (response.success && response.data) {
        this.postComments = response.data;
        console.info('[MyPosts] 加载评论成功，共', this.postComments.length, '条');
      }
    } catch (error) {
      console.error('[MyPosts] 加载评论失败:', error);
    } finally {
      this.isLoadingComments = false;
    }
  }


  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Image($r('app.media.Return'))
          .width(24)
          .height(24)
          .onClick(() => {
            this.goBack();
          })

        Text('我的帖子')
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

      // 统计信息
      Row() {
        Text(`共 ${this.totalCount} 篇帖子`)
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_SECONDARY)
      }
      .width('100%')
      .padding(Spacing.MEDIUM)
      .backgroundColor(Colors.BACKGROUND)

      // 帖子列表
      if (this.isLoading) {
        // 加载状态
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Colors.PRIMARY)

          Text('加载中...')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.isEmpty) {
        // 空状态
        Column({ space: 12 }) {
          Image($r('sys.symbol.doc_text'))
            .width(64)
            .height(64)
            .fillColor(Colors.TEXT_DISABLED)

          Text('暂无发布的帖子')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)

          Text('快去社区发布你的第一篇帖子吧')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_DISABLED)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 帖子列表
        List({ space: 12 }) {
          ForEach(this.posts, (post: Post) => {
            ListItem() {
              this.PostItemView(post)
            }
          }, (post: Post) => post.id)
        }
        .width('100%')
        .layoutWeight(1)
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.BACKGROUND)
        .scrollBar(BarState.Auto)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
  }

  // 帖子项视图
  @Builder
  PostItemView(post: Post) {
    Column({ space: 12 }) {
      // 顶部：类型标签和时间
      Row({ space: 8 }) {
        Text(this.getPostTypeConfig(post.type).name)
          .fontSize(FontSizes.SMALL)
          .fontColor(this.getPostTypeConfig(post.type).color)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(this.getPostTypeConfig(post.type).color + '20')
          .borderRadius(4)

        // 🔒 私密标识
        if (post.isPrivate) {
          Text('🔒 仅自己可见')
            .fontSize(10)
            .fontColor('#FF9800')
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#FFF3E0')
            .padding({ left: 6, right: 6, top: 3, bottom: 3 })
            .borderRadius(8)
        }

        Text(DateUtils.formatDate(post.createTime))
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_DISABLED)
          .layoutWeight(1)

        // 删除按钮
        Image($r('app.media.delete'))
          .width(20)
          .height(20)
          .onClick(() => {
            this.deletePost(post);
          })
      }
      .width('100%')

      // 标题
      Text(post.title)
        .fontSize(FontSizes.MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(Colors.TEXT_PRIMARY)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      // 内容摘要
      if (post.content) {
        Text(post.content)
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_SECONDARY)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }

      // 图片预览（最多显示3张）
      if (post.images && post.images.length > 0) {
        Row({ space: 8 }) {
          ForEach(post.images.slice(0, 3), (imageUrl: string, index: number) => {
            Image(ImageUrlHelper.convertToAccessibleUrl(imageUrl, '[MyPosts-Image]') || imageUrl)
              .width(80)
              .height(80)
              .borderRadius(8)
              .objectFit(ImageFit.Cover)
              .backgroundColor(Colors.BACKGROUND)
          }, (imageUrl: string, index: number) => `${post.id}_${index}`)
        }
        .width('100%')
      }

      // 底部：位置、标签、互动数据
      Column({ space: 8 }) {
        // 位置
        if (post.location) {
          Row({ space: 4 }) {
            Text('📍')
              .fontSize(FontSizes.SMALL)
            Text(post.location)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
        }

        // 标签
        if (post.tags && post.tags.length > 0) {
          Row({ space: 6 }) {
            ForEach(post.tags, (tag: string) => {
              Text(`#${tag}`)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.PRIMARY)
            }, (tag: string) => `${post.id}_tag_${tag}`)
          }
          .width('100%')
        }

        // 互动数据
        Row({ space: 16 }) {
          Row({ space: 4 }) {
            Text('👍')
              .fontSize(FontSizes.NORMAL)
            Text(`${post.likes || 0}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }

          Row({ space: 4 }) {
            Text('💬')
              .fontSize(FontSizes.NORMAL)
            Text(`${post.comments || 0}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }

          Row({ space: 4 }) {
            Text('👁️')
              .fontSize(FontSizes.NORMAL)
            Text(`${post.views || 0}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
        }
        .width('100%')
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(12)
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.05)',
      offsetY: 2
    })
    .onClick(() => {
      this.openPostDetail(post);
    })
  }

  // 帖子详情对话框
  @Builder
  PostDetailDialog() {
    if (this.selectedPost) {
      Column() {
        // 对话框头部
        Row() {
          Text('帖子详情')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .layoutWeight(1)

          Text('✕')
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontColor(Colors.TEXT_SECONDARY)
            .onClick(() => {
              if (this.postDetailDialogController) {
                this.postDetailDialogController.close();
              }
            })
        }
        .width('100%')
        .padding({ bottom: 16 })

        Scroll() {
          Column({ space: 16 }) {
            // 帖子内容
            this.PostDetailContent()

            // 评论区
            Column({ space: 8 }) {
              Text(`评论 ${this.postComments.length}`)
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)
                .alignSelf(ItemAlign.Start)

              // 评论列表
              if (this.isLoadingComments) {
                Row() {
                  LoadingProgress()
                    .width(20)
                    .height(20)
                    .color(Colors.PRIMARY)
                  Text('加载评论中...')
                    .fontSize(FontSizes.SMALL)
                    .fontColor(Colors.TEXT_SECONDARY)
                    .margin({ left: 8 })
                }
                .justifyContent(FlexAlign.Center)
                .padding(16)
              } else {
                ForEach(this.postComments, (comment: Comment) => {
                  this.CommentItem(comment)
                })
              }
            }
          }
        }
        .layoutWeight(1)
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
      }
      .padding(24)
      .backgroundColor(Colors.SURFACE)
      .borderRadius(16)
      .width('90%')
      .height('85%')
    }
  }

  // 帖子详情内容
  @Builder
  PostDetailContent() {
    if (this.selectedPost) {
      Column({ space: 12 }) {
        // 作者信息和类型标签
        Row({ space: 12 }) {
          // 🔥 新增+修复：作者头像，使用转换方法
          Image(ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.authorAvatar, '[MyPosts-Avatar]') || $r('app.media.startIcon'))
            .width(40)
            .height(40)
            .borderRadius(20)
            .backgroundColor('#F0F0F0')

          Column({ space: 4 }) {
            Text(this.selectedPost.authorName)
              .fontSize(FontSizes.NORMAL)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)

            Text(DateUtils.getRelativeTime(this.selectedPost.createTime))
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(this.getPostTypeConfig(this.selectedPost.type).name)
            .fontSize(FontSizes.SMALL)
            .fontColor(this.getPostTypeConfig(this.selectedPost.type).color)
            .backgroundColor(this.getPostTypeConfig(this.selectedPost.type).color + '20')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(4)
        }

        // 标题
        Text(this.selectedPost.title)
          .fontSize(FontSizes.LARGE)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.TEXT_PRIMARY)
          .width('100%')
          .textAlign(TextAlign.Start)
        
        // 🔒 私密标识（详情页）
        if (this.selectedPost.isPrivate) {
          Row({ space: 6 }) {
            Text('🔒')
              .fontSize(14)
            Text('仅自己可见')
              .fontSize(FontSizes.SMALL)
              .fontColor('#FF9800')
              .fontWeight(FontWeight.Medium)
          }
          .backgroundColor('#FFF3E0')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .borderRadius(12)
        }

        // 图片
        if (this.selectedPost.images && this.selectedPost.images.length > 0) {
          Image(ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.images[0], '[MyPosts-Detail]'))
            .width('100%')
            .aspectRatio(1.2)
            .objectFit(ImageFit.Cover)
            .borderRadius(12)
            .backgroundColor('#F5F5F5')
        }

        // 内容
        Text(this.selectedPost.content)
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_PRIMARY)
          .lineHeight(22)
          .width('100%')
          .textAlign(TextAlign.Start)

        // 标签
        if (this.selectedPost.tags && this.selectedPost.tags.length > 0) {
          Row({ space: 6 }) {
            ForEach(this.selectedPost.tags, (tag: string) => {
              Text(`#${tag}`)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.PRIMARY)
                .backgroundColor(Colors.PRIMARY + '10')
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(4)
            })
          }
        }

        // 位置
        if (this.selectedPost.location) {
          Row({ space: 4 }) {
            Text('📍')
              .fontSize(FontSizes.SMALL)
            Text(this.selectedPost.location)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
          }
        }

        // 互动数据
        Row({ space: 16 }) {
          Row({ space: 4 }) {
            Text('👍')
              .fontSize(FontSizes.MEDIUM)
            Text(`${this.selectedPost.likes}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }

          Row({ space: 4 }) {
            Text('💬')
              .fontSize(FontSizes.MEDIUM)
            Text(`${this.selectedPost.comments}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }

          Row({ space: 4 }) {
            Text('👁️')
              .fontSize(FontSizes.MEDIUM)
            Text(`${this.selectedPost.views}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
          }
        }
      }
      .width('100%')
    }
  }

  // 评论项
  @Builder
  CommentItem(comment: Comment) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Image(ImageUrlHelper.convertToAccessibleUrl(comment.authorAvatar, '[MyPosts-Comment]') || $r('app.media.startIcon'))
          .width(32)
          .height(32)
          .borderRadius(16)
          .backgroundColor('#F0F0F0')

        Column({ space: 2 }) {
          Text(comment.authorName)
            .fontSize(FontSizes.NORMAL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Text(comment.content)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_PRIMARY)
            .lineHeight(20)

          Row({ space: 8 }) {
            Text(DateUtils.getRelativeTime(comment.createTime))
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            Row({ space: 4 }) {
              Text(comment.isLiked ? '❤️' : '🤍')
                .fontSize(FontSizes.NORMAL)

              if (comment.likes > 0) {
                Text(`${comment.likes}`)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }
}