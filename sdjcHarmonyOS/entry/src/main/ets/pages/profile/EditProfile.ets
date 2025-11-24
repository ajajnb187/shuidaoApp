// 编辑个人资料页面
import router from '@ohos.router';
import { UserManager, User, UpdateProfileRequest } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { Toast, ToastType } from '../../components/common/Toast';

@Entry
@Component
struct EditProfile {
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  @State nickname: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State address: string = '';
  @State isLoading: boolean = false;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();

  aboutToAppear() {
    // 初始化表单数据
    if (this.currentUser) {
      this.nickname = this.currentUser.nickname || '';
      this.phone = this.currentUser.phone || '';
      this.email = this.currentUser.email || '';
      this.address = this.currentUser.address || '';
    }
  }

  // 显示提示消息
  private showToastMessage(message: string, type: ToastType = ToastType.INFO) {
    this.toastMessage = message;
    this.toastType = type;
    this.showToast = true;

    setTimeout(() => {
      this.showToast = false;
    }, 3000);
  }

  // 验证表单
  private validateForm(): boolean {
    if (!this.nickname.trim()) {
      this.showToastMessage('请输入昵称', ToastType.WARNING);
      return false;
    }

    if (this.phone && !/^1[3-9]\d{9}$/.test(this.phone)) {
      this.showToastMessage('手机号格式不正确', ToastType.WARNING);
      return false;
    }

    if (this.email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(this.email)) {
      this.showToastMessage('邮箱格式不正确', ToastType.WARNING);
      return false;
    }

    return true;
  }

  // 保存资料
  private async saveProfile() {
    if (!this.validateForm()) return;

    try {
      this.isLoading = true;

      const request: UpdateProfileRequest = {
        nickname: this.nickname,
        phone: this.phone || undefined,
        email: this.email || undefined,
        address: this.address || undefined
      };

      const response = await this.apiService.updateProfile(request);

      if (response.success && response.data) {
        // 更新本地用户信息
        await this.userManager.setCurrentUser(response.data);
        this.showToastMessage('资料更新成功', ToastType.SUCCESS);

        // 延迟返回上一页
        setTimeout(() => {
          router.back({
            url: 'pages/MainTabs'
          });
        }, 1500);
      } else {
        this.showToastMessage('更新失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('更新资料失败:', error);
      this.showToastMessage('更新失败，请重试', ToastType.ERROR);
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        // 顶部导航栏
        Row() {
          Text('◀')
            .fontSize(FontSizes.LARGE)
            .fontColor(Colors.PRIMARY)
            .padding(8)
            .onClick(() => {
              router.back({
                url: 'pages/MainTabs'
              });
            })

          Text('编辑资料')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Text('   ')
            .fontSize(FontSizes.LARGE)
            .padding(8)
        }
        .width('100%')
        .padding(Spacing.MEDIUM)
        .backgroundColor(Colors.SURFACE)

        // 表单内容
        Scroll() {
          Column({ space: 20 }) {
            // 昵称
            Column({ space: 8 }) {
              Text('昵称 *')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请输入昵称', text: this.nickname })
                .onChange((value: string) => {
                  this.nickname = value;
                })
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 手机号
            Column({ space: 8 }) {
              Text('手机号')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请输入手机号（可选）', text: this.phone })
                .onChange((value: string) => {
                  this.phone = value;
                })
                .type(InputType.PhoneNumber)
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 邮箱
            Column({ space: 8 }) {
              Text('邮箱')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请输入邮箱（可选）', text: this.email })
                .onChange((value: string) => {
                  this.email = value;
                })
                .type(InputType.Email)
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 地址
            Column({ space: 8 }) {
              Text('所在城市')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请输入所在城市（可选）', text: this.address })
                .onChange((value: string) => {
                  this.address = value;
                })
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 保存按钮
            CustomButton({
              text: this.isLoading ? '保存中...' : '保存',
              type: ButtonType.PRIMARY,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              onButtonClick: () => {
                if (!this.isLoading) {
                  this.saveProfile();
                }
              }
            })
            .margin({ top: 20 })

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
        .position({ x: 0, y: 60 })
        .zIndex(1000)
      }
    }
  }
}

