// 我的收藏页面
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { ApiService, TreatmentFavoriteInfo, RecommendedPesticideInfo } from '../../services/ApiService';
import { Post, Comment } from '../../models/CommunityModel';
import { DateUtils } from '../../utils/CommonUtils';
import { ImageUrlHelper } from '../../utils/ImageUrlHelper';

@Entry
@Component
struct MyFavorites {
  // 收藏类型：0-帖子收藏，1-治疗措施收藏
  @State favoriteType: number = 0;
  
  // 帖子收藏相关状态
  @State favoriteList: Post[] = [];
  @State isLoading: boolean = false;
  @State isEmpty: boolean = true;
  @State currentPage: number = 1;
  @State totalCount: number = 0;
  
  // 治疗措施收藏相关状态
  @State treatmentFavorites: TreatmentFavoriteInfo[] = [];
  @State treatmentCurrentPage: number = 1;
  @State treatmentTotalCount: number = 0;
  @State treatmentIsLoading: boolean = false;
  @State treatmentIsEmpty: boolean = true;
  
  // 治疗措施详情弹框状态
  @State showTreatmentDetail: boolean = false;
  @State selectedTreatment: TreatmentFavoriteInfo | null = null;

  // 帖子详情弹框相关状态
  @State showPostDetail: boolean = false;
  @State selectedPost: Post | null = null;
  @State postComments: Comment[] = [];
  @State isLoadingComments: boolean = false;
  @State commentContent: string = '';

  private apiService = ApiService.getInstance();
  private pageSize: number = 20;

  aboutToAppear() {
    this.loadCurrentFavorites();
  }

  // 根据当前收藏类型加载数据
  private loadCurrentFavorites() {
    if (this.favoriteType === 0) {
      this.loadFavorites();
    } else {
      this.loadTreatmentFavorites();
    }
  }

  // 切换收藏类型
  private switchFavoriteType(type: number) {
    if (this.favoriteType !== type) {
      this.favoriteType = type;
      this.loadCurrentFavorites();
    }
  }

  // 加载帖子收藏数据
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

  // 加载治疗措施收藏数据
  private async loadTreatmentFavorites() {
    this.treatmentIsLoading = true;
    
    try {
      const response = await this.apiService.getTreatmentFavorites(this.treatmentCurrentPage, this.pageSize);
      
      if (response.success && response.data) {
        this.treatmentFavorites = response.data.favorites || [];
        this.treatmentTotalCount = response.data.total || 0;
        this.treatmentIsEmpty = this.treatmentFavorites.length === 0;
        console.info('[MyFavorites] 加载治疗措施收藏成功，共', this.treatmentFavorites.length, '条');
      } else {
        console.error('[MyFavorites] 加载治疗措施收藏失败:', response.message);
        this.showToast('加载失败: ' + (response.message || '未知错误'));
        this.treatmentIsEmpty = true;
      }
    } catch (error) {
      console.error('[MyFavorites] 加载治疗措施收藏异常:', error);
      this.showToast('加载失败，请重试');
      this.treatmentIsEmpty = true;
    } finally {
      this.treatmentIsLoading = false;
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

  // 删除治疗措施收藏
  private async removeTreatmentFavorite(favoriteId: string) {
    console.info('[MyFavorites] 删除治疗措施收藏:', favoriteId);
    
    try {
      const response = await this.apiService.deleteTreatmentFavorite(favoriteId);
      
      if (response.success) {
        // 从列表中移除
        this.treatmentFavorites = this.treatmentFavorites.filter(item => item.id !== favoriteId);
        this.treatmentTotalCount--;
        this.treatmentIsEmpty = this.treatmentFavorites.length === 0;
        this.showToast('已删除收藏');
      } else {
        this.showToast('操作失败: ' + (response.message || '未知错误'));
      }
    } catch (error) {
      console.error('[MyFavorites] 删除治疗措施收藏失败:', error);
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

  // 打开帖子详情
  private async openPostDetail(post: Post) {
    console.info('[MyFavorites] 打开帖子详情:', post.id);
    this.selectedPost = post;
    this.showPostDetail = true;
    
    // 加载评论
    await this.loadPostComments(post.id);
  }

  // 加载帖子评论
  private async loadPostComments(postId: string) {
    this.isLoadingComments = true;
    this.postComments = [];
    
    try {
      const response = await this.apiService.getPostComments(postId);
      
      if (response.success && response.data) {
        this.postComments = response.data;
        console.info('[MyFavorites] 加载评论成功，共', this.postComments.length, '条');
      } else {
        console.error('[MyFavorites] 加载评论失败:', response.message);
      }
    } catch (error) {
      console.error('[MyFavorites] 加载评论异常:', error);
    } finally {
      this.isLoadingComments = false;
    }
  }

  // 点赞帖子
  private async togglePostLike(post: Post) {
    try {
      const response = await this.apiService.togglePostLike(post.id);
      
      if (response.success) {
        // 更新帖子状态
        post.isLiked = !post.isLiked;
        post.likes += post.isLiked ? 1 : -1;
        
        // 如果是当前选中的帖子，也要更新
        if (this.selectedPost && this.selectedPost.id === post.id) {
          this.selectedPost.isLiked = post.isLiked;
          this.selectedPost.likes = post.likes;
        }
      }
    } catch (error) {
      console.error('[MyFavorites] 点赞失败:', error);
    }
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
    .onClick(() => {
      this.openPostDetail(item);
    })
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

  // 治疗措施收藏空状态视图
  @Builder
  TreatmentEmptyView() {
    Column({ space: 16 }) {
      Text('💊')
        .fontSize(64)
        .opacity(0.3)

      Text('还没有收藏治疗措施')
        .fontSize(FontSizes.MEDIUM)
        .fontColor(Colors.TEXT_SECONDARY)

      Text('去成本管理获取AI推荐，收藏治疗方案吧')
        .fontSize(FontSizes.SMALL)
        .fontColor(Colors.TEXT_DISABLED)
    }
    .width('100%')
    .height('60%')
    .justifyContent(FlexAlign.Center)
  }

  // 治疗措施收藏项构建器
  @Builder
  TreatmentFavoriteItemBuilder(item: TreatmentFavoriteInfo) {
    Column({ space: 12 }) {
      // 头部信息
      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text(`🦠 ${item.diseaseName}`)
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
          
          Row({ space: 8 }) {
            Text(`面积: ${item.fieldArea}亩`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)
            
            if (item.budget) {
              Text(`预算: ¥${item.budget}`)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
            }
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Column({ space: 2 }) {
          Text(`¥${item.totalCost.toFixed(2)}`)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.PRIMARY)
            .fontWeight(FontWeight.Bold)
          
          Text('总成本')
            .fontSize(FontSizes.TINY)
            .fontColor(Colors.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')

      // 推荐农药数量
      if (item.pesticides && item.pesticides.length > 0) {
        Text(`💊 推荐${item.pesticides.length}种农药`)
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.PRIMARY)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(Colors.PRIMARY + '10')
          .borderRadius(12)
          .alignSelf(ItemAlign.Start)
      }

      // 推荐总结（如果有）
      if (item.recommendSummary) {
        Text(item.recommendSummary)
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_PRIMARY)
          .lineHeight(18)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      // 底部信息
      Row({ space: 12 }) {
        Text(DateUtils.getRelativeTime(item.createTime))
          .fontSize(FontSizes.TINY)
          .fontColor(Colors.TEXT_DISABLED)

        Blank()

        CustomButton({
          text: '删除',
          type: ButtonType.SECONDARY,
          buttonSize: ButtonSize.SMALL,
          onButtonClick: () => {
            this.removeTreatmentFavorite(item.id);
          }
        })
          .width(60)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Colors.SURFACE)
    .borderRadius(12)
    .border({ width: 1, color: Colors.DIVIDER })
    .margin({ bottom: 8 })
    .onClick(() => {
      this.selectedTreatment = item;
      this.showTreatmentDetail = true;
    })
  }

  // 治疗措施详情弹框
  @Builder
  TreatmentDetailDialog() {
    if (this.selectedTreatment) {
      Column() {
        // 对话框头部
        Row() {
          Text('治疗方案详情')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Bold)
            .fontColor(Colors.TEXT_PRIMARY)
            .layoutWeight(1)

          Text('✕')
            .fontSize(FontSizes.EXTRA_LARGE)
            .fontColor(Colors.TEXT_SECONDARY)
            .onClick(() => {
              this.showTreatmentDetail = false;
            })
        }
        .width('100%')
        .padding({ bottom: 16 })

        Scroll() {
          Column({ space: 16 }) {
            // 基本信息
            Column({ space: 12 }) {
              Text(`🦠 ${this.selectedTreatment.diseaseName}`)
                .fontSize(FontSizes.EXTRA_LARGE)
                .fontWeight(FontWeight.Bold)
                .fontColor(Colors.TEXT_PRIMARY)

              Row({ space: 16 }) {
                Text(`面积: ${this.selectedTreatment.fieldArea}亩`)
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_SECONDARY)
                
                if (this.selectedTreatment.budget) {
                  Text(`预算: ¥${this.selectedTreatment.budget}`)
                    .fontSize(FontSizes.NORMAL)
                    .fontColor(Colors.TEXT_SECONDARY)
                }
                
                Text(`总成本: ¥${this.selectedTreatment.totalCost.toFixed(2)}`)
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.PRIMARY)
                  .fontWeight(FontWeight.Bold)
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Colors.BACKGROUND)
            .borderRadius(12)

            // 推荐总结
            if (this.selectedTreatment.recommendSummary) {
              Column({ space: 8 }) {
                Text('📋 推荐总结')
                  .fontSize(FontSizes.LARGE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.TEXT_PRIMARY)
                
                Text(this.selectedTreatment.recommendSummary)
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_PRIMARY)
                  .lineHeight(22)
              }
              .width('100%')
              .padding(16)
              .backgroundColor(Colors.PRIMARY + '08')
              .borderRadius(12)
            }

            // 配合使用建议
            if (this.selectedTreatment.combinationAdvice) {
              Column({ space: 8 }) {
                Text('💡 配合使用建议')
                  .fontSize(FontSizes.LARGE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.TEXT_PRIMARY)
                
                Text(this.selectedTreatment.combinationAdvice)
                  .fontSize(FontSizes.NORMAL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .lineHeight(20)
              }
              .width('100%')
              .padding(16)
              .backgroundColor('#FFF4E6')
              .borderRadius(12)
            }

            // 推荐农药列表
            if (this.selectedTreatment.pesticides && this.selectedTreatment.pesticides.length > 0) {
              Column({ space: 12 }) {
                Text(`💊 推荐农药 (${this.selectedTreatment.pesticides.length}种)`)
                  .fontSize(FontSizes.LARGE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Colors.TEXT_PRIMARY)

                ForEach(this.selectedTreatment.pesticides, (pesticide: RecommendedPesticideInfo, index: number) => {
                  Column({ space: 8 }) {
                    // 农药名称和价格
                    Row({ space: 12 }) {
                      Column({ space: 4 }) {
                        Text(`${index + 1}. ${pesticide.name}`)
                          .fontSize(FontSizes.NORMAL)
                          .fontWeight(FontWeight.Bold)
                          .fontColor(Colors.TEXT_PRIMARY)
                        
                        if (pesticide.type) {
                          Text(pesticide.type)
                            .fontSize(FontSizes.SMALL)
                            .fontColor(Colors.TEXT_SECONDARY)
                            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                            .backgroundColor(Colors.BACKGROUND)
                            .borderRadius(4)
                        }
                      }
                      .layoutWeight(1)
                      .alignItems(HorizontalAlign.Start)

                      Column({ space: 2 }) {
                        Text(`¥${pesticide.price.toFixed(2)}/亩`)
                          .fontSize(FontSizes.NORMAL)
                          .fontColor(Colors.PRIMARY)
                          .fontWeight(FontWeight.Medium)
                        Text(`总计: ¥${pesticide.totalPrice.toFixed(2)}`)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(Colors.TEXT_SECONDARY)
                      }
                      .alignItems(HorizontalAlign.End)
                    }
                    .width('100%')

                    // 用量
                    if (pesticide.dosage) {
                      Row({ space: 6 }) {
                        Text('📏')
                          .fontSize(14)
                        Text(`用量: ${pesticide.dosage}`)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(Colors.TEXT_PRIMARY)
                      }
                    }

                    // 使用方法
                    if (pesticide.usage) {
                      Row({ space: 6 }) {
                        Text('📝')
                          .fontSize(14)
                        Text(`使用方法: ${pesticide.usage}`)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(Colors.TEXT_SECONDARY)
                          .lineHeight(20)
                      }
                    }

                    // 效果说明
                    if (pesticide.effectiveness) {
                      Row({ space: 6 }) {
                        Text('✓')
                          .fontSize(16)
                          .fontColor(Colors.SUCCESS)
                        Text(pesticide.effectiveness)
                          .fontSize(FontSizes.SMALL)
                          .fontColor(Colors.TEXT_PRIMARY)
                          .lineHeight(20)
                      }
                    }

                    // 注意事项
                    if (pesticide.precautions) {
                      Row({ space: 6 }) {
                        Text('⚠️')
                          .fontSize(14)
                        Text(pesticide.precautions)
                          .fontSize(FontSizes.SMALL)
                          .fontColor('#FF6B00')
                          .lineHeight(20)
                      }
                    }
                  }
                  .width('100%')
                  .padding(16)
                  .backgroundColor(Colors.SURFACE)
                  .borderRadius(12)
                  .border({ width: 1, color: Colors.DIVIDER })
                })
              }
            }

            // 收藏时间
            Text(`收藏时间: ${DateUtils.getRelativeTime(this.selectedTreatment.createTime)}`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
              .alignSelf(ItemAlign.Center)
              .margin({ top: 16 })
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
      .shadow({
        radius: 20,
        color: 'rgba(0,0,0,0.3)',
        offsetX: 0,
        offsetY: 10
      })
    }
  }

  // 帖子详情弹框
  @Builder
  PostDetailDialog() {
    if (this.selectedPost) {
      // 主要内容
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
                this.showPostDetail = false;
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

                // 评论输入框
                Row({ space: 8 }) {
                  TextInput({ 
                    placeholder: '说点什么...', 
                    text: this.commentContent 
                  })
                    .onChange((value: string) => {
                      this.commentContent = value;
                    })
                    .layoutWeight(1)
                    .fontSize(FontSizes.NORMAL)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .backgroundColor(Colors.BACKGROUND)
                    .borderRadius(16)
                    .border({
                      width: 1,
                      color: Colors.BORDER
                    })

                  Text('发布')
                    .fontSize(FontSizes.NORMAL)
                    .fontColor(Colors.SURFACE)
                    .backgroundColor(Colors.PRIMARY)
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .borderRadius(12)
                    .onClick(() => {
                      // TODO: 添加评论功能
                    })
                }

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
      .shadow({
        radius: 20,
        color: 'rgba(0,0,0,0.3)',
        offsetX: 0,
        offsetY: 10
      })
    }
  }

  // 帖子详情内容
  @Builder
  PostDetailContent() {
    if (this.selectedPost) {
      Column({ space: 12 }) {
        // 作者信息
        Row({ space: 12 }) {
          Image(ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.authorAvatar, '[MyFavorites-Avatar]') || $r('app.media.startIcon'))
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
        }

        // 标题
        Text(this.selectedPost.title)
          .fontSize(FontSizes.LARGE)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.TEXT_PRIMARY)
          .width('100%')
          .textAlign(TextAlign.Start)

        // 帖子图片
        if (this.selectedPost.images && this.selectedPost.images.length > 0) {
          Column({ space: 8 }) {
            // 图片容器
            Image(ImageUrlHelper.convertToAccessibleUrl(this.selectedPost.images[0], '[MyFavorites-Image]'))
              .width('100%')
              .aspectRatio(1.2)
              .objectFit(ImageFit.Cover)
              .borderRadius(12)
              .backgroundColor('#F5F5F5')
              .shadow({
                radius: 8,
                color: 'rgba(0,0,0,0.1)',
                offsetX: 0,
                offsetY: 2
              })
            
            // 多图指示器
            if (this.selectedPost.images && this.selectedPost.images.length > 1) {
              Row({ space: 4 }) {
                Text(`📷 ${this.selectedPost.images.length} 张图片`)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Color.White)
                  .backgroundColor('rgba(0,0,0,0.6)')
                  .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                  .borderRadius(10)
              }
              .width('100%')
              .justifyContent(FlexAlign.End)
              .margin({ top: -30 })
              .padding({ right: 12 })
            }
          }
          .width('100%')
        }

        // 内容
        Text(this.selectedPost.content)
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_PRIMARY)
          .lineHeight(22)
          .width('100%')
          .textAlign(TextAlign.Start)

        // 互动数据
        Row({ space: 20 }) {
          Row({ space: 4 }) {
            Text(this.selectedPost.isLiked ? '❤️' : '🤍')
              .fontSize(FontSizes.MEDIUM)
              .onClick(() => {
                this.togglePostLike(this.selectedPost!);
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
              // 取消收藏
              this.removeFavorite(Number(this.selectedPost!.id));
              this.showPostDetail = false;
            })
        }
        .width('100%')
      }
    }
  }

  // 评论项
  @Builder
  CommentItem(comment: Comment) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Image(ImageUrlHelper.convertToAccessibleUrl(comment.authorAvatar, '[MyFavorites-Comment]') || $r('app.media.startIcon'))
          .width(32)
          .height(32)
          .borderRadius(16)
          .backgroundColor(Colors.BACKGROUND)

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
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 8, bottom: 8 })
    .backgroundColor(Colors.BACKGROUND)
    .borderRadius(8)
    .margin({ bottom: 8 })
  }

  build() {
    Stack() {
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

      // Tab切换器
      Row() {
        ForEach(['帖子收藏', '治疗措施'], (tabName: string, index: number) => {
          Text(tabName)
            .fontSize(FontSizes.NORMAL)
            .fontColor(this.favoriteType === index ? Colors.PRIMARY : Colors.TEXT_SECONDARY)
            .fontWeight(this.favoriteType === index ? FontWeight.Bold : FontWeight.Normal)
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor(this.favoriteType === index ? Colors.PRIMARY + '10' : 'transparent')
            .borderRadius(20)
            .onClick(() => {
              this.switchFavoriteType(index);
            })
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM, top: 8, bottom: 8 })
      .backgroundColor(Colors.BACKGROUND)

      // 内容区域
      if (this.favoriteType === 0) {
        // 帖子收藏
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
                Text(`共${this.totalCount}条帖子收藏`)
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
      } else {
        // 治疗措施收藏
        if (this.treatmentIsLoading) {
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
        } else if (this.treatmentIsEmpty) {
          this.TreatmentEmptyView()
        } else {
          Scroll() {
            Column({ space: 12 }) {
              // 收藏统计
              Row({ space: 12 }) {
                Text(`共${this.treatmentTotalCount}条治疗措施收藏`)
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
              .width('100%')
              .padding({ left: Spacing.SMALL })

              ForEach(this.treatmentFavorites, (item: TreatmentFavoriteInfo) => {
                this.TreatmentFavoriteItemBuilder(item)
              }, (item: TreatmentFavoriteInfo) => item.id.toString())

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
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)

    // 治疗措施详情弹框
    if (this.showTreatmentDetail) {
      // 背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.5)')
        .onClick(() => {
          this.showTreatmentDetail = false;
        })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .zIndex(1000)

      // 弹框内容
      Column() {
        this.TreatmentDetailDialog()
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .zIndex(1001)
    }

    // 帖子详情弹框
      if (this.showPostDetail) {
        // 背景遮罩
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0,0,0,0.5)')
          .onClick(() => {
            this.showPostDetail = false;
          })
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .zIndex(1000)

        // 弹框内容
        Column() {
          this.PostDetailDialog()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .zIndex(1001)
      }
    }
  }
}

