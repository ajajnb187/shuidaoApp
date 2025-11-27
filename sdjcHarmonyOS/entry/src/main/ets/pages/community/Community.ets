// 社区讨论页面
import { Post, PostType, Comment, PostPageResult, PostCreateRequest } from '../../models/CommunityModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing, BusinessConstants, PostTypeConfig } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { Toast, ToastType } from '../../components/common/Toast';
import { DateUtils, StringUtils } from '../../utils/CommonUtils';
import { UserManager, User } from '../../models/UserModel';

// 用户信息接口
interface UserInfo {
  id: string;
  nickname: string;
}

@Component
export struct Community {
  @State posts: Post[] = [];
  @State currentFilter: PostType | 'all' = 'all';
  @State isLoading: boolean = false;
  @State isLoadingMore: boolean = false;
  @State hasMoreData: boolean = true;
  @State currentPage: number = 1;
  @State pageSize: number = 20;
  @State searchKeyword: string = '';
  @State orderBy: string = 'latest';
  
  // 发布帖子相关状态
  @State postTitle: string = '';
  @State postContent: string = '';
  @State postType: PostType = PostType.EXPERIENCE;
  @State postTags: string[] = [];
  @State postLocation: string = '';
  
  // 对话框控制器
  private createPostDialogController: CustomDialogController | null = null;
  private postDetailDialogController: CustomDialogController | null = null;
  
  // Toast提示
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;
  
  // 帖子详情相关状态
  @State selectedPost: Post | null = null;
  @State postComments: Comment[] = [];
  @State newComment: string = '';
  @State replyToComment: Comment | null = null;
  @State isLoadingComments: boolean = false;

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  
  // 刷新回调注册函数（从父组件传入）
  registerRefresh?: (callback: () => Promise<void>) => void;

  aboutToAppear() {
    this.loadPosts();
    
    // 注册刷新回调
    if (this.registerRefresh) {
      this.registerRefresh(this.refreshData.bind(this));
    }
  }
  
  // 刷新数据的方法
  private async refreshData(): Promise<void> {
    console.info('[Community] 开始刷新社区数据');
    this.currentPage = 1;
    this.hasMoreData = true;
    await this.loadPosts(true);
    console.info('[Community] 社区数据刷新完成');
  }

  // 加载帖子列表
  private async loadPosts(refresh: boolean = false) {
    if (refresh) {
    this.isLoading = true;
      this.currentPage = 1;
    } else {
      this.isLoadingMore = true;
    }

    try {
      const filterType = this.currentFilter === 'all' ? undefined : this.currentFilter;
      const keyword = this.searchKeyword.trim() || undefined;
      
      const response = await this.apiService.getCommunityPosts(
        this.currentPage,
        this.pageSize,
        filterType,
        keyword,
        this.orderBy
      );

      if (response.success && response.data) {
        const pageResult = response.data;
        
        console.info('[Community] 📦 API返回数据:', JSON.stringify(pageResult.posts.slice(0, 2)));
        
        if (refresh || this.currentPage === 1) {
          this.posts = pageResult.posts;
        } else {
          this.posts = this.posts.concat(pageResult.posts);
        }
        
        this.hasMoreData = pageResult.hasNext;
        this.currentPage += 1;
        
        console.info('[Community] ✅ 加载帖子成功，当前帖子数:', this.posts.length);
        console.info('[Community] 📊 第一个帖子的评论数:', this.posts.length > 0 ? this.posts[0].comments : 'N/A');
      } else {
        console.error('[Community] ❌ API返回失败:', response.message);
        this.showToastMessage('加载帖子失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] ❌ 加载帖子异常:', error);
      console.error('[Community] ❌ 错误详情:', JSON.stringify(error));
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
      
      // 如果是首次加载失败，显示模拟数据
      if (refresh && this.posts.length === 0) {
        console.warn('[Community] ⚠️ 使用模拟数据作为后备（非真实数据！）');
        this.posts = this.generateMockPosts();
      }
    } finally {
      this.isLoading = false;
      this.isLoadingMore = false;
    }
  }

  // 加载更多帖子
  private async loadMorePosts() {
    if (!this.hasMoreData || this.isLoadingMore) {
      return;
    }
    await this.loadPosts(false);
  }

  // 生成模拟帖子数据
  private generateMockPosts(): Post[] {
    return [
      {
        id: '1',
        authorId: '1',
        authorName: '农民老王',
        authorAvatar: undefined,
        type: PostType.EXPERIENCE,
        title: '水稻病虫害防治的实用经验分享',
        content: '经过多年种植经验，我总结了一些防治病虫害的有效方法。首先是预防为主，定期巡田观察；其次是科学用药，不要盲目加大剂量...',
        images: [],
        tags: ['病虫害防治', '经验分享', '水稻种植'],
        likes: 25,
        comments: 8,
        views: 156,
        isLiked: false,
        isBookmarked: false,
        createTime: '2024-03-20T10:00:00Z',
        location: '湖南省长沙市'
      },
      {
        id: '2',
        authorId: '2',
        authorName: '种植达人小李',
        type: PostType.QUESTION,
        title: '水稻叶片出现黄斑，请大家帮忙看看是什么病害？',
        content: '最近发现我家水稻叶片上出现了一些黄色斑点，不知道是什么病害，有经验的朋友帮忙看看，该怎么治疗？',
        images: [],
        tags: ['求助', '病害诊断'],
        likes: 12,
        comments: 15,
        views: 89,
        isLiked: true,
        isBookmarked: true,
        createTime: '2024-03-19T14:30:00Z',
        location: '江西省南昌市'
      },
      {
        id: '3',
        authorId: '3',
        authorName: '农技专家张三',
        type: PostType.NEWS,
        title: '2024年水稻新品种推荐及种植要点',
        content: '今年推出了几个优质高产的水稻新品种，抗病性强，适应性广。以下是详细的种植技术要点...',
        tags: ['新品种', '种植技术', '农技指导'],
        likes: 45,
        comments: 20,
        views: 234,
        isLiked: false,
        isBookmarked: false,
        createTime: '2024-03-18T09:15:00Z'
      }
    ];
  }

  // 获取帖子类型配置
  private getPostTypeConfig(type: PostType): PostTypeConfig {
    const typeKey = type.toString();
    const config = BusinessConstants.POST_TYPES[typeKey];
    return config || { name: '其他', color: Colors.TEXT_SECONDARY };
  }

  // 获取标签颜色（根据索引返回不同颜色）
  private getTagColor(index: number): string {
    const colors = [
      '#4CAF50', // 绿色
      '#2196F3', // 蓝色
      '#FF9800', // 橙色
      '#9C27B0', // 紫色
      '#F44336', // 红色
      '#00BCD4', // 青色
      '#8BC34A', // 浅绿
      '#FF5722'  // 深橙
    ];
    return colors[index % colors.length];
  }

  // 过滤帖子
  private getFilteredPosts(): Post[] {
    return this.posts; // 现在在API层面已经处理了过滤
  }

  // 点赞帖子
  private async toggleLike(post: Post) {
    try {
      const response = await this.apiService.togglePostLike(post.id);
      if (response.success) {
    post.isLiked = !post.isLiked;
    post.likes += post.isLiked ? 1 : -1;
        console.info('[Community] 点赞状态切换成功');
      } else {
        this.showToastMessage('操作失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 切换点赞状态失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 收藏帖子
  private async toggleBookmark(post: Post) {
    try {
      const response = await this.apiService.togglePostBookmark(post.id);
      if (response.success) {
    post.isBookmarked = !post.isBookmarked;
        this.showToastMessage(post.isBookmarked ? '收藏成功' : '取消收藏', ToastType.SUCCESS);
        console.info('[Community] 收藏状态切换成功');
      } else {
        this.showToastMessage('操作失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 切换收藏状态失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 删除帖子
  private async deletePost(post: Post) {
    console.info('[Community] 🗑️ 删除帖子:', post.id);
    
    try {
      const response = await this.apiService.deleteCommunityPost(post.id);
      if (response.success) {
        this.showToastMessage('删除成功', ToastType.SUCCESS);
        // 从列表中移除
        this.posts = this.posts.filter(p => p.id !== post.id);
        console.info('[Community] ✅ 帖子已删除');
      } else {
        this.showToastMessage('删除失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] ❌ 删除帖子失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 发布新帖子
  private createNewPost() {
    console.info('[Community] 🚀 开始创建新帖子');
    this.clearPostForm();
    
    // 使用CustomDialogController
    this.createPostDialogController = new CustomDialogController({
      builder: () => {
        this.CreatePostDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[Community] 发布对话框被取消');
        this.clearPostForm();
      }
    });
    
    this.createPostDialogController.open();
    console.info('[Community] ✅ 对话框已打开');
  }

  // 清空发布表单
  private clearPostForm() {
    this.postTitle = '';
    this.postContent = '';
    this.postType = PostType.EXPERIENCE;
    this.postTags = [];
    this.postLocation = '';
  }

  // 提交发布帖子
  private async submitPost() {
    if (!this.validatePostForm()) {
      return;
    }

    try {
      const postData: PostCreateRequest = {
        type: this.postType,
        title: this.postTitle,
        content: this.postContent,
        tags: this.postTags.length > 0 ? this.postTags : undefined,
        location: this.postLocation.trim() || undefined
      };

      const response = await this.apiService.createCommunityPost(postData);
      if (response.success && response.data) {
        this.showToastMessage('发布成功', ToastType.SUCCESS);
        
        // 关闭对话框
        if (this.createPostDialogController) {
          this.createPostDialogController.close();
        }
        this.clearPostForm();
        
        // 重新加载帖子列表
        await this.refreshData();
        console.info('[Community] 帖子发布成功');
      } else {
        this.showToastMessage('发布失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 发布帖子失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 验证发布表单
  private validatePostForm(): boolean {
    if (!this.postTitle.trim()) {
      this.showToastMessage('请输入帖子标题', ToastType.WARNING);
      return false;
    }
    if (!this.postContent.trim()) {
      this.showToastMessage('请输入帖子内容', ToastType.WARNING);
      return false;
    }
    if (this.postTitle.length > 200) {
      this.showToastMessage('标题长度不能超过200字符', ToastType.WARNING);
      return false;
    }
    if (this.postContent.length > 5000) {
      this.showToastMessage('内容长度不能超过5000字符', ToastType.WARNING);
      return false;
    }
    return true;
  }

  // 切换筛选条件
  private switchFilter(filter: PostType | 'all') {
    if (this.currentFilter !== filter) {
      this.currentFilter = filter;
      this.refreshData();
    }
  }

  // 搜索帖子
  private searchPosts() {
    this.refreshData();
  }

  // 显示Toast消息
  private showToastMessage(message: string, type: ToastType) {
    this.toastMessage = message;
    this.toastType = type;
    this.showToast = true;
    
    // 3秒后自动隐藏
    setTimeout(() => {
      this.showToast = false;
    }, 3000);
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
    
    console.info('[Community] 打开帖子详情:', post.title);
    
    // 使用CustomDialogController
    this.postDetailDialogController = new CustomDialogController({
      builder: () => {
        this.PostDetailDialog()
      },
      alignment: DialogAlignment.Center,
      offset: { dx: 0, dy: 0 },
      customStyle: true,
      cancel: () => {
        console.info('[Community] 帖子详情对话框被取消');
        this.selectedPost = null;
        this.postComments = [];
        this.newComment = '';
        this.replyToComment = null;
      }
    });
    
    this.postDetailDialogController.open();
    console.info('[Community] ✅ 帖子详情对话框已打开');
  }

  // 从后端加载帖子的评论列表
  private async loadPostComments(postId: string) {
    this.isLoadingComments = true;
    
    try {
      const response = await this.apiService.getPostComments(postId);
      
      if (response.success && response.data) {
        this.postComments = response.data;
        console.info('[Community] 加载评论成功，数量:', this.postComments.length);
      } else {
        console.error('[Community] 加载评论失败:', response.message);
        this.postComments = [];
      }
    } catch (error) {
      console.error('[Community] 加载评论异常:', error);
      this.postComments = [];
    } finally {
      this.isLoadingComments = false;
    }
  }


  // 添加评论
  private async addComment() {
    if (!this.newComment.trim()) {
      this.showToastMessage('请输入评论内容', ToastType.WARNING);
      return;
    }

    if (!this.selectedPost) {
      return;
    }

    try {
      const postIdNum = parseInt(this.selectedPost.id);
      const parentIdNum = this.replyToComment ? parseInt(this.replyToComment.id) : undefined;
      
      const response = await this.apiService.createComment(
        postIdNum,
        this.newComment.trim(),
        parentIdNum
      );

      if (response.success && response.data) {
        // 重新加载评论列表
        await this.loadPostComments(this.selectedPost.id);
        
        // 更新帖子的评论数
        if (this.selectedPost) {
          this.selectedPost.comments += 1;
        }
        
        this.showToastMessage(this.replyToComment ? '回复成功' : '评论成功', ToastType.SUCCESS);
        console.info('[Community] 评论创建成功');
        
        // 清空输入
        this.newComment = '';
        this.replyToComment = null;
      } else {
        this.showToastMessage('评论失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 创建评论失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 删除评论
  private async deleteComment(comment: Comment) {
    if (!this.selectedPost) {
      return;
    }

    const currentUserId = this.getCurrentUserInfo().id;
    if (comment.authorId !== currentUserId) {
      this.showToastMessage('只能删除自己的评论', ToastType.WARNING);
      return;
    }

    try {
      const commentIdNum = parseInt(comment.id);
      const response = await this.apiService.deleteComment(commentIdNum);

      if (response.success) {
        // 重新加载评论列表
        await this.loadPostComments(this.selectedPost.id);
        
        // 更新帖子的评论数
        if (this.selectedPost) {
          // 如果是主评论且有回复，需要减去所有回复数量
          const replyCount = comment.replies ? comment.replies.length : 0;
          this.selectedPost.comments -= (1 + replyCount);
        }
        
        this.showToastMessage('删除成功', ToastType.SUCCESS);
        console.info('[Community] 删除评论成功');
      } else {
        this.showToastMessage('删除失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 删除评论失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 点赞评论
  private async toggleCommentLike(comment: Comment) {
    try {
      const commentIdNum = parseInt(comment.id);
      const response = await this.apiService.toggleCommentLike(commentIdNum);

      if (response.success) {
        // 更新本地状态
        comment.isLiked = !comment.isLiked;
        comment.likes += comment.isLiked ? 1 : -1;
        
        const action = comment.isLiked ? '点赞' : '取消点赞';
        console.info(`[Community] ${action}评论成功`);
      } else {
        this.showToastMessage('操作失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Community] 切换评论点赞失败:', error);
      this.showToastMessage('网络连接失败，请重试', ToastType.ERROR);
    }
  }

  // 回复评论
  private replyToCommentAction(comment: Comment) {
    this.replyToComment = comment;
    const displayName = this.getDisplayUserName(comment.authorId, comment.authorName);
    this.newComment = `@${displayName} `;
    console.info('[Community] 回复评论:', displayName);
  }

  // 获取显示的用户名（如果是当前用户就显示"自己"）
  private getDisplayUserName(authorId: string, authorName: string): string {
    if (this.currentUser && authorId === this.currentUser.id.toString()) {
      return '自己';
    }
    return authorName;
  }

  // 获取当前用户的昵称和ID
  private getCurrentUserInfo(): UserInfo {
    if (this.currentUser) {
      return { 
        id: this.currentUser.id.toString(), 
        nickname: this.currentUser.nickname || this.currentUser.username 
      };
    }
    return { id: '1', nickname: '当前用户' };
  }

  build() {
    Stack() {
    Column() {
      // 顶部标题和发布按钮（优化样式）
      Row() {
        Column({ space: 4 }) {
          Text('社区讨论')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .letterSpacing(1)
          
          Text('分享交流 · 共同成长')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_DISABLED)
            .opacity(0.8)
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        // 美化发布按钮
        Row({ space: 6 }) {
          Text('✍️')
            .fontSize(18)
            .fontColor(Colors.SURFACE)
          Text('发布')
            .fontSize(FontSizes.NORMAL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.SURFACE)
        }
        .width(100)
        .height(44)
        .padding({ left: 16, right: 16 })
        .backgroundColor(Colors.PRIMARY)
        .borderRadius(22)
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
        .shadow({
          radius: 8,
          color: Colors.PRIMARY + '50',
          offsetX: 0,
          offsetY: 4
        })
        .onClick(() => {
          console.info('[Community] 🔥 点击发布按钮');
          this.createNewPost();
        })
        .clickEffect({ level: ClickEffectLevel.LIGHT })
      }
      .width('100%')
      .padding({ left: Spacing.LARGE, right: Spacing.LARGE, top: Spacing.MEDIUM, bottom: Spacing.MEDIUM })
      .backgroundColor(Colors.SURFACE)

      // 筛选器（美化样式）
      Scroll() {
        Row({ space: 10 }) {
          // 全部按钮
          Text('全部')
            .fontSize(FontSizes.NORMAL)
            .fontWeight(this.currentFilter === 'all' ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.currentFilter === 'all' ? Colors.SURFACE : Colors.TEXT_SECONDARY)
            .backgroundColor(this.currentFilter === 'all' ? Colors.PRIMARY : '#F5F5F5')
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .borderRadius(20)
            .border(this.currentFilter === 'all' ? undefined : {
              width: 1,
              color: Colors.BORDER
            })
            .shadow(this.currentFilter === 'all' ? {
              radius: 6,
              color: Colors.PRIMARY + '40',
              offsetX: 0,
              offsetY: 2
            } : undefined)
            .onClick(() => {
              this.switchFilter('all');
            })
            .animation({
              duration: 200,
              curve: Curve.EaseInOut
            })

          ForEach(Object.keys(BusinessConstants.POST_TYPES), (type: string) => {
            Text(BusinessConstants.POST_TYPES[type].name)
              .fontSize(FontSizes.NORMAL)
              .fontWeight(this.currentFilter === type ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.currentFilter === type ? Colors.SURFACE : Colors.TEXT_SECONDARY)
              .backgroundColor(this.currentFilter === type ? Colors.PRIMARY : '#F5F5F5')
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .borderRadius(20)
              .border(this.currentFilter === type ? undefined : {
                width: 1,
                color: Colors.BORDER
              })
              .shadow(this.currentFilter === type ? {
                radius: 6,
                color: Colors.PRIMARY + '40',
                offsetX: 0,
                offsetY: 2
              } : undefined)
              .onClick(() => {
                this.switchFilter(type as PostType);
              })
              .animation({
                duration: 200,
                curve: Curve.EaseInOut
              })
          })
        }
        .padding({ left: Spacing.LARGE, right: Spacing.LARGE })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .backgroundColor(Colors.SURFACE)
      .padding({ top: 8, bottom: 12 })

      // 帖子列表
      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Colors.PRIMARY)

          Text('加载中...')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
            .margin({ top: 8 })
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column({ space: 16 }) {
            ForEach(this.getFilteredPosts(), (post: Post) => {
              Column({ space: 14 }) {
                // 帖子头部：作者信息和类型
                Row({ space: 12 }) {
                  // 作者头像（增强样式）
                  Stack() {
                    Image(post.authorAvatar || $r('app.media.startIcon'))
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .backgroundColor('#F0F0F0')
                    
                    // 头像边框渐变
                    Column()
                      .width(44)
                      .height(44)
                      .borderRadius(22)
                      .border({
                        width: 2,
                        color: $r('sys.color.ohos_id_color_palette8')
                      })
                  }

                  // 作者信息
                  Column({ space: 4 }) {
                    Row({ space: 8 }) {
                      Text(post.authorName)
                        .fontSize(FontSizes.MEDIUM)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Colors.TEXT_PRIMARY)
                      
                      // 认证徽章（示例）
                      Text('✔️')
                        .fontSize(12)
                        .fontColor('#4CAF50')

                      Blank()

                      // 美化类型标签
                      Text(this.getPostTypeConfig(post.type).name)
                        .fontSize(FontSizes.SMALL)
                        .fontColor(Colors.SURFACE)
                        .fontWeight(FontWeight.Medium)
                        .backgroundColor(this.getPostTypeConfig(post.type).color)
                        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                        .borderRadius(12)
                        .shadow({
                          radius: 4,
                          color: this.getPostTypeConfig(post.type).color + '40',
                          offsetX: 0,
                          offsetY: 2
                        })
                    }
                    .width('100%')

                    Row({ space: 6 }) {
                      Text('🕒')
                        .fontSize(12)
                      Text(DateUtils.getRelativeTime(post.createTime))
                        .fontSize(FontSizes.SMALL)
                        .fontColor(Colors.TEXT_DISABLED)

                      if (post.location) {
                        Text('📍')
                          .fontSize(12)
                        Text(post.location)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(Colors.TEXT_DISABLED)
                      }
                    }
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                }

                // 帖子内容（增强排版）
                Column({ space: 10 }) {
                  // 标题 - 更突出
                  Text(post.title)
                    .fontSize(FontSizes.LARGE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Colors.TEXT_PRIMARY)
                    .lineHeight(26)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .letterSpacing(0.5)

                  // 内容预览 - 更清晰
                  Text(StringUtils.truncate(post.content, 120))
                    .fontSize(FontSizes.NORMAL)
                    .fontColor(Colors.TEXT_SECONDARY)
                    .lineHeight(22)
                    .maxLines(3)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .opacity(0.85)
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding({ top: 4, bottom: 4 })

                // 标签（美化样式）
                if (post.tags && post.tags.length > 0) {
                  Scroll() {
                    Row({ space: 8 }) {
                      ForEach(post.tags, (tag: string, index: number) => {
                        Text(`#${tag}`)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(this.getTagColor(index))
                          .fontWeight(FontWeight.Medium)
                          .backgroundColor(this.getTagColor(index) + '15')
                          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                          .borderRadius(8)
                          .border({
                            width: 1,
                            color: this.getTagColor(index) + '30'
                          })
                      })
                    }
                  }
                  .scrollable(ScrollDirection.Horizontal)
                  .scrollBar(BarState.Off)
                }

                // 分割线
                Divider()
                  .color(Colors.BORDER)
                  .strokeWidth(1)
                  .opacity(0.3)
                  .margin({ top: 4, bottom: 4 })

                // 互动按钮（美化样式）
                Row() {
                  // 点赞按钮
                  Row({ space: 6 }) {
                    Text(post.isLiked ? '❤️' : '🤍')
                      .fontSize(18)
                      .animation({
                        duration: 300,
                        curve: Curve.EaseInOut
                      })

                    Text(`${post.likes}`)
                      .fontSize(FontSizes.NORMAL)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(post.isLiked ? '#FF6B6B' : Colors.TEXT_SECONDARY)
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(20)
                  .backgroundColor(post.isLiked ? '#FFE5E5' : 'transparent')
                  .onClick(() => {
                    this.toggleLike(post);
                  })

                  // 评论按钮
                  Row({ space: 6 }) {
                    Text('💬')
                      .fontSize(18)

                    Text(`${post.comments}`)
                      .fontSize(FontSizes.NORMAL)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Colors.TEXT_SECONDARY)
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(20)
                  .margin({ left: 12 })

                  // 浏览量
                  Row({ space: 6 }) {
                    Text('👁️')
                      .fontSize(18)

                    Text(`${post.views}`)
                      .fontSize(FontSizes.NORMAL)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Colors.TEXT_SECONDARY)
                  }
                  .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                  .borderRadius(20)
                  .margin({ left: 12 })

                  Blank()

                  // 收藏按钮
                  Row() {
                    Text(post.isBookmarked ? '⭐' : '☆')
                      .fontSize(22)
                      .fontColor(post.isBookmarked ? '#FFD700' : Colors.TEXT_SECONDARY)
                      .animation({
                        duration: 300,
                        curve: Curve.EaseInOut
                      })
                  }
                  .width(40)
                  .height(40)
                  .borderRadius(20)
                  .backgroundColor(post.isBookmarked ? '#FFF9E6' : 'transparent')
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => {
                    this.toggleBookmark(post);
                  })
                  
                  // 删除按钮（只有作者可见）
                  if (post.authorId === this.getCurrentUserInfo().id) {
                    Row() {
                      Text('🗑️')
                        .fontSize(20)
                        .fontColor(Colors.ERROR)
                    }
                    .width(40)
                    .height(40)
                    .borderRadius(20)
                    .backgroundColor('transparent')
                    .justifyContent(FlexAlign.Center)
                    .margin({ left: 8 })
                    .onClick(() => {
                      this.deletePost(post);
                    })
                  }
                }
                .width('100%')
                .padding({ top: 4 })
              }
              .width('100%')
              .padding(18)
              .backgroundColor(Colors.SURFACE)
              .borderRadius(16)
              .shadow({
                radius: 12,
                color: 'rgba(0, 0, 0, 0.08)',
                offsetX: 0,
                offsetY: 4
              })
              .border({
                width: 1,
                color: 'rgba(0, 0, 0, 0.05)'
              })
              .onClick(() => {
                this.openPostDetail(post);
              })
              .animation({
                duration: 200,
                curve: Curve.EaseOut
              })
            })

            // 加载更多
            if (this.hasMoreData && this.posts.length > 0) {
              Column() {
                if (this.isLoadingMore) {
                  Row() {
                    LoadingProgress()
                      .width(20)
                      .height(20)
                      .color(Colors.PRIMARY)
                    
                    Text('加载中...')
                      .fontSize(FontSizes.SMALL)
                      .fontColor(Colors.TEXT_SECONDARY)
                      .margin({ left: 8 })
                  }
                  .padding(Spacing.MEDIUM)
                } else {
                  CustomButton({
                    text: '加载更多',
                    type: ButtonType.OUTLINE,
                    buttonSize: ButtonSize.MEDIUM,
                    onButtonClick: () => {
                      this.loadMorePosts();
                    }
                  })
                  .margin({ top: 8, bottom: 8 })
                }
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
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
        .onScrollEdge((side: Edge) => {
          if (side === Edge.Bottom && this.hasMoreData && !this.isLoadingMore) {
            this.loadMorePosts();
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
      
      // Toast提示
      if (this.showToast) {
        Toast({
          message: this.toastMessage,
          type: this.toastType,
          isVisible: this.showToast
        })
        .position({ x: '50%', y: 60 })
        .markAnchor({ x: '50%', y: 0 })
        .zIndex(1000)
      }
    }
  }

  // 创建帖子对话框
  @Builder
  CreatePostDialog() {
    Column({ space: 20 }) {
      Text('发布帖子')
        .fontSize(FontSizes.LARGE)
        .fontWeight(FontWeight.Bold)
        .fontColor(Colors.TEXT_PRIMARY)

      // 帖子类型选择
      Column({ space: 8 }) {
        Text('帖子类型 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        Scroll() {
          Row({ space: 8 }) {
            ForEach(Object.keys(BusinessConstants.POST_TYPES), (type: string) => {
              Text(BusinessConstants.POST_TYPES[type].name)
                .fontSize(FontSizes.SMALL)
                .fontColor(this.postType === type ? Colors.SURFACE : Colors.TEXT_SECONDARY)
                .backgroundColor(this.postType === type ? Colors.PRIMARY : Colors.BACKGROUND)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .borderRadius(16)
                .onClick(() => {
                  this.postType = type as PostType;
                })
            })
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }

      // 标题输入
      Column({ space: 8 }) {
        Text('标题 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        TextInput({ placeholder: '请输入帖子标题', text: this.postTitle })
          .onChange((value: string) => {
            this.postTitle = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .maxLength(200)
      }

      // 内容输入
      Column({ space: 8 }) {
        Text('内容 *')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        TextArea({ placeholder: '分享你的经验、问题或想法...', text: this.postContent })
          .onChange((value: string) => {
            this.postContent = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .height(120)
          .maxLength(5000)
      }

      // 地点输入
      Column({ space: 8 }) {
        Text('地点')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_PRIMARY)
          .alignSelf(ItemAlign.Start)

        TextInput({ placeholder: '请输入地点（可选）', text: this.postLocation })
          .onChange((value: string) => {
            this.postLocation = value;
          })
          .backgroundColor(Colors.BACKGROUND)
          .maxLength(200)
      }

      // 操作按钮
      Row({ space: 12 }) {
        CustomButton({
          text: '取消',
          type: ButtonType.OUTLINE,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            if (this.createPostDialogController) {
              this.createPostDialogController.close();
            }
            this.clearPostForm();
          }
        })
        .layoutWeight(1)

        CustomButton({
          text: '发布',
          type: ButtonType.PRIMARY,
          buttonSize: ButtonSize.MEDIUM,
          onButtonClick: () => {
            this.submitPost();
          }
        })
        .layoutWeight(1)
      }
      .width('100%')
    }
    .padding(24)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(16)
    .width('90%')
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
          Column({ space: 12 }) {
            Text(`评论 (${this.postComments.length})`)
              .fontSize(FontSizes.MEDIUM)
              .fontWeight(FontWeight.Medium)
              .fontColor(Colors.TEXT_PRIMARY)
              .alignSelf(ItemAlign.Start)

            // 评论输入框
            Row({ space: 8 }) {
              TextInput({ 
                placeholder: this.replyToComment ? `回复 @${this.replyToComment.authorName}` : '写评论...', 
                text: this.newComment 
              })
                .onChange((value: string) => {
                  this.newComment = value;
                })
                .backgroundColor(Colors.BACKGROUND)
                .layoutWeight(1)

              if (this.replyToComment) {
                Text('取消')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .padding(8)
                  .onClick(() => {
                    this.replyToComment = null;
                    this.newComment = '';
                  })
              }

              Button('发送')
                .fontSize(FontSizes.SMALL)
                .height(40)
                .backgroundColor(Colors.PRIMARY)
                .onClick(() => {
                  this.addComment();
                })
            }

            // 评论列表
            ForEach(this.postComments, (comment: Comment) => {
              this.CommentItem(comment, false)
            })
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
      .width('95%')
      .height('90%')
    }
  }

  // 帖子详情内容
  @Builder
  PostDetailContent() {
    if (this.selectedPost) {
      Column({ space: 12 }) {
        // 作者信息
        Row({ space: 12 }) {
        Image(this.selectedPost.authorAvatar || $r('app.media.startIcon'))
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor(Colors.BACKGROUND)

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

      // 内容
      Text(this.selectedPost.content)
        .fontSize(FontSizes.NORMAL)
        .fontColor(Colors.TEXT_PRIMARY)
        .lineHeight(22)
        .width('100%')
        .textAlign(TextAlign.Start)

      // 标签
      if (this.selectedPost.tags && this.selectedPost.tags.length > 0) {
        Scroll() {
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
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      }

      // 互动数据
      Row({ space: 20 }) {
        Row({ space: 4 }) {
          Text(this.selectedPost.isLiked ? '❤️' : '🤍')
            .fontSize(FontSizes.MEDIUM)
            .onClick(() => {
              this.toggleLike(this.selectedPost!);
            })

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

        Blank()

        Text(this.selectedPost.isBookmarked ? '⭐' : '☆')
          .fontSize(FontSizes.MEDIUM)
          .onClick(() => {
            this.toggleBookmark(this.selectedPost!);
          })
      }
      .width('100%')
      }
    }
  }

  // 评论项
  @Builder
  CommentItem(comment: Comment, isReply: boolean) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Image(comment.authorAvatar || $r('app.media.startIcon'))
          .width(32)
          .height(32)
          .borderRadius(16)
          .backgroundColor(Colors.BACKGROUND)

        Column({ space: 2 }) {
          Text(this.getDisplayUserName(comment.authorId, comment.authorName))
            .fontSize(FontSizes.SMALL)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Text(comment.content)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_PRIMARY)
            .lineHeight(18)

          Row({ space: 12 }) {
            Text(DateUtils.getRelativeTime(comment.createTime))
              .fontSize(FontSizes.EXTRA_SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            Row({ space: 4 }) {
              Text(comment.isLiked ? '❤️' : '🤍')
                .fontSize(FontSizes.SMALL)
                .onClick(() => {
                  this.toggleCommentLike(comment);
                })

              Text(`${comment.likes}`)
                .fontSize(FontSizes.EXTRA_SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
            }

            if (!isReply) {
              Text('回复')
                .fontSize(FontSizes.EXTRA_SMALL)
                .fontColor(Colors.PRIMARY)
                .onClick(() => {
                  this.replyToCommentAction(comment);
                })
            }

            if (comment.authorId === this.getCurrentUserInfo().id) {
              Text('删除')
                .fontSize(FontSizes.EXTRA_SMALL)
                .fontColor(Colors.ERROR)
                .onClick(() => {
                  this.deleteComment(comment);
                })
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .alignItems(VerticalAlign.Top)
      .padding({ left: isReply ? 40 : 0 })

      // 回复列表
      if (!isReply && comment.replies && comment.replies.length > 0) {
        Column({ space: 8 }) {
          ForEach(comment.replies, (reply: Comment) => {
            this.CommentItem(reply, true)
          })
        }
        .padding({ left: 40 })
      }
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }
}




