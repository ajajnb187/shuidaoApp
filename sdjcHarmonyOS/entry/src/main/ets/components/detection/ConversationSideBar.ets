/**
 * 会话管理侧边栏组件
 * 用于显示、选择和创建会话
 */
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../common/CustomButton';

// 会话列表项接口
export interface ConversationItem {
  conversationId: string;
  title: string;
  createdAt: string;
  lastActiveAt: string;
  messageCount: number;
}

@Component
export struct ConversationSideBar {
  // 会话列表
  @Link conversations: ConversationItem[];
  // 是否正在加载
  @Link isLoading: boolean;
  // 新会话标题
  @State newSessionTitle: string = '';
  // 是否显示新建输入框
  @State showNewSessionInput: boolean = false;
  // 错误提示
  @State errorMessage: string = '';
  // 当前选中的会话ID
  @Prop currentConversationId: string = '';
  
  // 回调函数
  onSelectConversation?: (conversationId: string) => void;
  onCreateNewConversation?: (title: string) => Promise<string | null>;
  onDeleteConversation?: (conversationId: string) => Promise<boolean>;
  onCloseSidebar?: () => void;

  // 简单的时间格式化
  private formatTime(timestamp: string): string {
    try {
      const time = parseInt(timestamp);
      if (isNaN(time)) return '未知';
      const now = Date.now();
      const diff = now - time;
      const minutes = Math.floor(diff / 60000);
      const hours = Math.floor(diff / 3600000);
      const days = Math.floor(diff / 86400000);
      
      if (minutes < 1) return '刚刚';
      if (minutes < 60) return `${minutes}分钟前`;
      if (hours < 24) return `${hours}小时前`;
      if (days < 7) return `${days}天前`;
      return '很久以前';
    } catch (e) {
      return '未知';
    }
  }

  build() {
    Column({ space: 0 }) {
      // 侧边栏顶部标题栏
      Row() {
        Text('📋 会话管理')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
        
        Blank()
        
        // 关闭按钮
        Text('✕')
          .fontSize(24)
          .fontColor(Color.White)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .borderRadius(16)
          .backgroundColor('rgba(255, 255, 255, 0.2)')
          .onClick(() => {
            if (this.onCloseSidebar) {
              this.onCloseSidebar();
            }
          })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Colors.PRIMARY)
      .shadow({
        radius: 4,
        color: 'rgba(0, 0, 0, 0.15)',
        offsetY: 2
      })

      // 新建会话区域
      Column({ space: 0 }) {
        if (this.showNewSessionInput) {
          // 新建会话输入框
          Column({ space: 12 }) {
            TextInput({ 
              placeholder: '输入会话标题',
              text: this.newSessionTitle
            })
              .fontSize(FontSizes.NORMAL)
              .height(44)
              .backgroundColor(Colors.BACKGROUND)
              .borderRadius(8)
              .onChange((value: string) => {
                this.newSessionTitle = value;
                this.errorMessage = '';
              })

            if (this.errorMessage) {
              Text(this.errorMessage)
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.ERROR)
            }

            Row({ space: 12 }) {
              CustomButton({
                text: '取消',
                type: ButtonType.OUTLINE,
                buttonSize: ButtonSize.SMALL,
                onButtonClick: () => {
                  this.showNewSessionInput = false;
                  this.newSessionTitle = '';
                  this.errorMessage = '';
                }
              })
                .layoutWeight(1)

              CustomButton({
                text: '创建',
                type: ButtonType.PRIMARY,
                buttonSize: ButtonSize.SMALL,
                disabled: !(this.newSessionTitle.trim().length > 0 && !this.isLoading),
                onButtonClick: async () => {
                  if (this.newSessionTitle.trim().length === 0) {
                    this.errorMessage = '请输入会话标题';
                    return;
                  }
                  
                  if (this.onCreateNewConversation) {
                    try {
                      const conversationId = await this.onCreateNewConversation(this.newSessionTitle.trim());
                      if (conversationId) {
                        // 创建成功，重置输入框
                        this.showNewSessionInput = false;
                        this.newSessionTitle = '';
                        this.errorMessage = '';
                      } else {
                        this.errorMessage = '创建会话失败，请重试';
                      }
                    } catch (error) {
                      this.errorMessage = '创建会话失败：' + (error instanceof Error ? error.message : '未知错误');
                    }
                  }
                }
              })
                .layoutWeight(1)
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Colors.SURFACE)
        } else {
          // 新建会话按钮
          Row({ space: 8 }) {
            Text('➕')
              .fontSize(20)
            
            Text('新建会话')
              .fontSize(FontSizes.NORMAL)
              .fontColor(Colors.PRIMARY)
              .fontWeight(FontWeight.Medium)
          }
          .width('100%')
          .height(50)
          .padding({ left: 16, right: 16 })
          .justifyContent(FlexAlign.Center)
          .backgroundColor(Colors.SURFACE)
          .borderRadius(8)
          .margin({ left: 12, right: 12, top: 12, bottom: 8 })
          .shadow({
            radius: 2,
            color: 'rgba(0, 0, 0, 0.08)',
            offsetY: 1
          })
          .onClick(() => {
            this.showNewSessionInput = true;
          })
        }
      }
      .width('100%')

      Divider()
        .color(Colors.DIVIDER)
        .strokeWidth(1)

      // 会话列表区域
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
      } else if (this.conversations.length === 0) {
        // 空状态
        Column({ space: 12 }) {
          Image($r('sys.symbol.folder'))
            .width(64)
            .height(64)
            .fillColor(Colors.TEXT_DISABLED)
          
          Text('暂无历史会话')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
          
          Text('点击上方按钮创建新会话')
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_DISABLED)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 会话列表标题
        Text(`历史会话 (${this.conversations.length})`)
          .fontSize(FontSizes.SMALL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_SECONDARY)
          .padding({ left: 16, right: 16, top: 12, bottom: 8 })
        
        // 会话列表
        List({ space: 0 }) {
          ForEach(this.conversations, (item: ConversationItem) => {
            ListItem() {
              this.ConversationItemView(item)
            }
          }, (item: ConversationItem) => item.conversationId)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Colors.BACKGROUND)
  }

  @Builder
  ConversationItemView(item: ConversationItem) {
    Row({ space: 10 }) {
      // 会话图标
      Column() {
        Text('💬')
          .fontSize(20)
      }
      .width(40)
      .height(40)
      .backgroundColor(this.currentConversationId === item.conversationId ? Colors.PRIMARY : Colors.PRIMARY_LIGHT)
      .borderRadius(20)
      .justifyContent(FlexAlign.Center)

      // 会话信息
      Column({ space: 4 }) {
        Text(item.title)
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_PRIMARY)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Row({ space: 16 }) {
          Text(`💬 ${item.messageCount}`)
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_SECONDARY)

          Text(this.formatTime(item.lastActiveAt))
            .fontSize(FontSizes.SMALL)
            .fontColor(Colors.TEXT_DISABLED)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => {
        if (this.onSelectConversation) {
          this.onSelectConversation(item.conversationId);
        }
      })

      // 删除按钮
      Text('🗑️')
        .fontSize(18)
        .width(36)
        .height(36)
        .textAlign(TextAlign.Center)
        .borderRadius(18)
        .backgroundColor('rgba(244, 67, 54, 0.1)')
        .onClick(() => {
          // 弹出确认对话框
          AlertDialog.show({
            title: '确认删除',
            message: `确定要删除会话"${item.title}"吗？删除后将无法恢复。`,
            primaryButton: {
              value: '取消',
              action: () => {
                console.info('[ConversationSideBar] 取消删除会话');
              }
            },
            secondaryButton: {
              value: '删除',
              fontColor: Colors.ERROR,
              action: async () => {
                console.info('[ConversationSideBar] 确认删除会话:', item.conversationId);
                if (this.onDeleteConversation) {
                  const success = await this.onDeleteConversation(item.conversationId);
                  if (!success) {
                    console.error('[ConversationSideBar] 删除会话失败');
                  }
                }
              }
            }
          });
        })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    .backgroundColor(this.currentConversationId === item.conversationId ? Colors.PRIMARY_LIGHT : Colors.SURFACE)
    .borderRadius(8)
    .margin({ left: 8, right: 8, top: 4, bottom: 4 })
    .shadow(this.currentConversationId === item.conversationId ? {
      radius: 2,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetY: 1
    } : undefined)
  }
}
