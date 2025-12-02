// 修改密码页面
import router from '@ohos.router';
import { ChangePasswordRequest } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { Toast, ToastType } from '../../components/common/Toast';

@Entry
@Component
struct ChangePassword {
  @State oldPassword: string = '';
  @State newPassword: string = '';
  @State confirmPassword: string = '';
  @State isLoading: boolean = false;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;

  private apiService = ApiService.getInstance();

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
    if (!this.oldPassword.trim()) {
      this.showToastMessage('请输入原密码', ToastType.WARNING);
      return false;
    }

    if (!this.newPassword.trim()) {
      this.showToastMessage('请输入新密码', ToastType.WARNING);
      return false;
    }

    if (this.newPassword.length < 6 || this.newPassword.length > 20) {
      this.showToastMessage('新密码长度必须在6-20位之间', ToastType.WARNING);
      return false;
    }

    if (!this.confirmPassword.trim()) {
      this.showToastMessage('请确认新密码', ToastType.WARNING);
      return false;
    }

    if (this.newPassword !== this.confirmPassword) {
      this.showToastMessage('两次输入的密码不一致', ToastType.WARNING);
      return false;
    }

    if (this.oldPassword === this.newPassword) {
      this.showToastMessage('新密码不能与原密码相同', ToastType.WARNING);
      return false;
    }

    return true;
  }

  // 修改密码
  private async changePassword() {
    if (!this.validateForm()) return;

    try {
      this.isLoading = true;

      const request: ChangePasswordRequest = {
        oldPassword: this.oldPassword,
        newPassword: this.newPassword
      };

      const response = await this.apiService.changePassword(request);

      if (response.success) {
        this.showToastMessage('密码修改成功，请重新登录', ToastType.SUCCESS);

        // 延迟后退出登录
        setTimeout(async () => {
          await this.apiService.logout();
          router.replaceUrl({
            url: 'pages/auth/Login'
          });
        }, 2000);
      } else {
        this.showToastMessage('修改失败：' + (response.message || '未知错误'), ToastType.ERROR);
      }
    } catch (error) {
      console.error('修改密码失败:', error);
      let errorMessage = '修改失败，请重试';
      if (error instanceof Error) {
        errorMessage = error.message;
      }
      this.showToastMessage(errorMessage, ToastType.ERROR);
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        // 顶部导航栏
        Row() {
          Image($r('app.media.Return'))
            .width(24)
            .height(24)
            .fillColor(Colors.PRIMARY)
            .onClick(() => {
              router.back({
                url: 'pages/MainTabs'
              });
            })

          Text('修改密码')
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
            // 安全提示
            Column({ space: 8 }) {
              Row({ space: 8 }) {
                Text('🔒')
                  .fontSize(FontSizes.LARGE)

                Text('为了您的账户安全，请定期修改密码')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                  .layoutWeight(1)
              }
              .width('100%')
              .padding(12)
              .backgroundColor(Colors.PRIMARY + '10')
              .borderRadius(8)
            }

            // 原密码
            Column({ space: 8 }) {
              Text('原密码 *')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请输入原密码', text: this.oldPassword })
                .onChange((value: string) => {
                  this.oldPassword = value;
                })
                .type(InputType.Password)
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 新密码
            Column({ space: 8 }) {
              Text('新密码 *')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请输入新密码（6-20位）', text: this.newPassword })
                .onChange((value: string) => {
                  this.newPassword = value;
                })
                .type(InputType.Password)
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 确认密码
            Column({ space: 8 }) {
              Text('确认新密码 *')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)

              TextInput({ placeholder: '请再次输入新密码', text: this.confirmPassword })
                .onChange((value: string) => {
                  this.confirmPassword = value;
                })
                .type(InputType.Password)
                .backgroundColor(Colors.SURFACE)
                .borderRadius(8)
                .padding(12)
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')

            // 修改按钮
            CustomButton({
              text: this.isLoading ? '修改中...' : '确认修改',
              type: ButtonType.PRIMARY,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              onButtonClick: () => {
                if (!this.isLoading) {
                  this.changePassword();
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

