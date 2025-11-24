/**
 * 会话选择对话框组件
 * 用于在AI检测前选择或创建会话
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

@CustomDialog
export struct ConversationSelectorDialog {
  // 会话列表（不使用@Link，直接传值）
  conversations: ConversationItem[] = [];
  // 是否正在加载
  isLoading: boolean = false;
  // 新会话标题
  @State newSessionTitle: string = '';
  // 是否显示新建输入框
  @State showNewSessionInput: boolean = false;
  // 错误提示
  @State errorMessage: string = '';
  
  // 回调函数
  onSelectConversation?: (conversationId: string) => void;
  onCreateNewConversation?: (title: string) => Promise<string | null>;
  
  // 对话框控制器
  controller?: CustomDialogController;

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
      // 标题栏
      Row() {
        Text('选择会话')
          .fontSize(FontSizes.EXTRA_LARGE)
          .fontWeight(FontWeight.Bold)
          .fontColor(Colors.TEXT_PRIMARY)
        
        Blank()
        
        // 关闭按钮
        Image($r('sys.symbol.xmark'))
          .width(24)
          .height(24)
          .fillColor(Colors.TEXT_SECONDARY)
          .onClick(() => {
            this.controller?.close();
          })
      }
      .width('100%')
      .height(56)
      .padding({ left: 20, right: 20 })
      .backgroundColor(Colors.SURFACE)

      // 提示文本
      Text('请选择历史会话或创建新会话进行AI检测')
        .fontSize(FontSizes.SMALL)
        .fontColor(Colors.TEXT_SECONDARY)
        .padding({ left: 20, right: 20, top: 12, bottom: 12 })
        .backgroundColor(Color.Transparent)

      Divider()
        .color(Colors.DIVIDER)
        .strokeWidth(1)

      // 新建会话按钮/输入框
      if (this.showNewSessionInput) {
        Column({ space: 8 }) {
          TextInput({ 
            placeholder: '请输入会话标题（如：水稻稻瘟病检测）',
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
              buttonSize: ButtonSize.MEDIUM,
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
              buttonSize: ButtonSize.MEDIUM,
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
                      // 创建成功，关闭对话框
                      if (this.controller) {
                        this.controller.close();
                      }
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
        .backgroundColor(Colors.BACKGROUND)
      } else {
        Row({ space: 8 }) {
          Image($r('sys.symbol.plus'))
            .width(20)
            .height(20)
            .fillColor(Colors.PRIMARY)
          
          Text('新建会话')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.PRIMARY)
        }
        .width('100%')
        .height(52)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(Colors.BACKGROUND)
        .borderRadius(8)
        .onClick(() => {
          this.showNewSessionInput = true;
        })
      }

      Divider()
        .color(Colors.DIVIDER)
        .strokeWidth(1)

      // 会话列表标题
      if (this.conversations.length > 0) {
        Text('历史会话')
          .fontSize(FontSizes.NORMAL)
          .fontWeight(FontWeight.Medium)
          .fontColor(Colors.TEXT_SECONDARY)
          .padding({ left: 20, right: 20, top: 16, bottom: 8 })
      }

      // 会话列表或空状态
      if (this.isLoading) {
        // 加载状态
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Colors.PRIMARY)
          
          Text('正在加载会话列表...')
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_SECONDARY)
            .margin({ top: 12 })
        }
        .width('100%')
        .height(200)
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
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 会话列表
        List({ space: 0 }) {
          ForEach(this.conversations, (item: ConversationItem, index: number) => {
            ListItem() {
              this.ConversationItemView(item)
            }
          }, (item: ConversationItem) => item.conversationId)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .divider({
          strokeWidth: 1,
          color: Colors.DIVIDER
        })
      }

      // 底部说明
      if (!this.isLoading && this.conversations.length > 0) {
        Text(`共 ${this.conversations.length} 个历史会话`)
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.TEXT_DISABLED)
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding(12)
          .backgroundColor(Colors.SURFACE)
      }
    }
    .width('90%')
    .constraintSize({ maxHeight: '80%' })
    .backgroundColor(Colors.BACKGROUND)
    .borderRadius(16)
    .shadow({
      radius: 20,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetY: 4
    })
  }

  @Builder
  ConversationItemView(item: ConversationItem) {
    Column({ space: 0 }) {
      Row({ space: 12 }) {
        // 会话图标
        Column() {
          Image($r('sys.symbol.message'))
            .width(24)
            .height(24)
            .fillColor(Colors.PRIMARY)
        }
        .width(44)
        .height(44)
        .backgroundColor(Colors.PRIMARY_LIGHT)
        .borderRadius(22)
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
            Text(`${item.messageCount} 条消息`)
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_SECONDARY)

            Text(this.formatTime(item.lastActiveAt))
              .fontSize(FontSizes.SMALL)
              .fontColor(Colors.TEXT_DISABLED)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        // 选择按钮
        Image($r('sys.symbol.chevron_right'))
          .width(20)
          .height(20)
          .fillColor(Colors.TEXT_DISABLED)
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .backgroundColor(Colors.SURFACE)
    .onClick(() => {
      if (this.onSelectConversation) {
        this.onSelectConversation(item.conversationId);
      }
      this.controller?.close();
    })
    .gesture(
      LongPressGesture()
        .onAction(() => {
          // 长按可以显示更多操作（如删除等）
          console.info('长按会话：', item.title);
        })
    )
  }
}
