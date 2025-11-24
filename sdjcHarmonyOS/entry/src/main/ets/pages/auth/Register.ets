// 注册页面
import router from '@ohos.router';
import { UserManager, RegisterRequest } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing, Routes } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { CustomInput } from '../../components/common/CustomInput';
import { LoadingDialog } from '../../components/common/LoadingDialog';
import { Toast, ToastType } from '../../components/common/Toast';
import { StringUtils } from '../../utils/CommonUtils';

@Entry
@Component
struct Register {
  @State username: string = '';
  @State password: string = '';
  @State confirmPassword: string = '';
  @State nickname: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State address: string = '';
  @State isLoading: boolean = false;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;
  
  // 错误提示状态
  @State usernameError: string = '';
  @State passwordError: string = '';
  @State confirmPasswordError: string = '';
  @State nicknameError: string = '';
  @State phoneError: string = '';
  @State emailError: string = '';
  @State addressError: string = '';

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();

  // 验证输入
  private validateInput(): boolean {
    let isValid = true;

    // 验证用户名
    if (StringUtils.isEmpty(this.username)) {
      this.usernameError = '请输入用户名';
      isValid = false;
    } else if (this.username.length < 3) {
      this.usernameError = '用户名长度不能少于3位';
      isValid = false;
    } else {
      this.usernameError = '';
    }

    // 验证昵称
    if (StringUtils.isEmpty(this.nickname)) {
      this.nicknameError = '请输入昵称';
      isValid = false;
    } else {
      this.nicknameError = '';
    }

    // 验证密码
    if (StringUtils.isEmpty(this.password)) {
      this.passwordError = '请输入密码';
      isValid = false;
    } else if (this.password.length < 6) {
      this.passwordError = '密码长度不能少于6位';
      isValid = false;
    } else {
      this.passwordError = '';
    }

    // 验证确认密码
    if (StringUtils.isEmpty(this.confirmPassword)) {
      this.confirmPasswordError = '请确认密码';
      isValid = false;
    } else if (this.password !== this.confirmPassword) {
      this.confirmPasswordError = '两次输入的密码不一致';
      isValid = false;
    } else {
      this.confirmPasswordError = '';
    }

    // 验证手机号（可选）
    if (!StringUtils.isEmpty(this.phone) && !StringUtils.isValidPhone(this.phone)) {
      this.phoneError = '请输入正确的手机号';
      isValid = false;
    } else {
      this.phoneError = '';
    }

    // 验证邮箱（可选）
    if (!StringUtils.isEmpty(this.email) && !StringUtils.isValidEmail(this.email)) {
      this.emailError = '请输入正确的邮箱地址';
      isValid = false;
    } else {
      this.emailError = '';
    }

    return isValid;
  }

  // 显示提示
  private showToastMessage(message: string, type: ToastType = ToastType.INFO) {
    this.toastMessage = message;
    this.toastType = type;
    this.showToast = true;
    
    setTimeout(() => {
      this.showToast = false;
    }, 3000);
  }

  // 注册
  private async handleRegister() {
    if (!this.validateInput()) {
      return;
    }

    this.isLoading = true;

    try {
      const registerRequest: RegisterRequest = {
        username: this.username,
        password: this.password,
        nickname: this.nickname,
        phone: StringUtils.isEmpty(this.phone) ? undefined : this.phone,
        email: StringUtils.isEmpty(this.email) ? undefined : this.email,
        address: StringUtils.isEmpty(this.address) ? undefined : this.address
      };

      const response = await this.apiService.register(registerRequest);
      
      if (response.success && response.data) {
        // ApiService内部已经调用UserManager保存用户信息
        this.showToastMessage('注册成功', ToastType.SUCCESS);
        
        // 延迟跳转到主页面
        setTimeout(() => {
          router.pushUrl({
            url: 'pages/MainTabs'
          });
        }, 1500);
      } else {
        this.showToastMessage(response.message || '注册失败', ToastType.ERROR);
      }
    } catch (error) {
      console.error('注册异常:', error);
      this.showToastMessage('网络异常，请重试', ToastType.ERROR);
    } finally {
      this.isLoading = false;
    }
  }

  // 返回登录页面
  private navigateToLogin() {
    router.back();
  }

  build() {
    Stack() {
      Column() {
        // 顶部标题栏
        Row() {
          Button('返回')
            .backgroundColor('transparent')
            .fontColor(Colors.PRIMARY)
            .onClick(() => {
              this.navigateToLogin();
            })

          Blank()

          Text('注册账号')
            .fontSize(FontSizes.LARGE)
            .fontWeight(FontWeight.Medium)
            .fontColor(Colors.TEXT_PRIMARY)

          Blank()
        }
        .width('100%')
        .height(56)
        .padding({ left: 16, right: 16 })
        .backgroundColor(Colors.SURFACE)

        // 注册表单
        Scroll() {
          Column({ space: 20 }) {
            // 头部说明
            Column({ space: 8 }) {
              Text('创建您的稻香账号')
                .fontSize(FontSizes.EXTRA_LARGE)
                .fontWeight(FontWeight.Bold)
                .fontColor(Colors.TEXT_PRIMARY)

              Text('加入稻香，开启智能农业之旅')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)
            }
            .alignItems(HorizontalAlign.Start)
            .margin({ top: 24, bottom: 16 })

            // 用户名输入
            CustomInput({
              placeholder: '请输入用户名（3位以上）',
              value: this.username,
              maxLength: 20,
              showError: !StringUtils.isEmpty(this.usernameError),
              errorMessage: this.usernameError,
              onInputChange: (value: string) => {
                this.username = value;
                if (!StringUtils.isEmpty(value) && value.length >= 3) {
                  this.usernameError = '';
                }
              }
            })

            // 昵称输入
            CustomInput({
              placeholder: '请输入昵称',
              value: this.nickname,
              maxLength: 20,
              showError: !StringUtils.isEmpty(this.nicknameError),
              errorMessage: this.nicknameError,
              onInputChange: (value: string) => {
                this.nickname = value;
                if (!StringUtils.isEmpty(value)) {
                  this.nicknameError = '';
                }
              }
            })

            // 手机号输入（可选）
            CustomInput({
              placeholder: '请输入手机号（可选）',
              value: this.phone,
              inputType: InputType.PhoneNumber,
              maxLength: 11,
              showError: !StringUtils.isEmpty(this.phoneError),
              errorMessage: this.phoneError,
              onInputChange: (value: string) => {
                this.phone = value;
                if (StringUtils.isEmpty(value) || StringUtils.isValidPhone(value)) {
                  this.phoneError = '';
                }
              }
            })

            // 邮箱输入（可选）
            CustomInput({
              placeholder: '请输入邮箱（可选）',
              value: this.email,
              inputType: InputType.Email,
              showError: !StringUtils.isEmpty(this.emailError),
              errorMessage: this.emailError,
              onInputChange: (value: string) => {
                this.email = value;
                if (StringUtils.isEmpty(value) || StringUtils.isValidEmail(value)) {
                  this.emailError = '';
                }
              }
            })

            // 地址输入（可选）
            CustomInput({
              placeholder: '请输入所在城市（可选，如：长沙）',
              value: this.address,
              maxLength: 50,
              showError: !StringUtils.isEmpty(this.addressError),
              errorMessage: this.addressError,
              onInputChange: (value: string) => {
                this.address = value;
                this.addressError = '';
              }
            })

            // 密码输入
            CustomInput({
              placeholder: '请输入密码（6位以上）',
              value: this.password,
              inputType: InputType.Password,
              showError: !StringUtils.isEmpty(this.passwordError),
              errorMessage: this.passwordError,
              onInputChange: (value: string) => {
                this.password = value;
                if (!StringUtils.isEmpty(value) && value.length >= 6) {
                  this.passwordError = '';
                }
              }
            })

            // 确认密码输入
            CustomInput({
              placeholder: '请再次输入密码',
              value: this.confirmPassword,
              inputType: InputType.Password,
              showError: !StringUtils.isEmpty(this.confirmPasswordError),
              errorMessage: this.confirmPasswordError,
              onInputChange: (value: string) => {
                this.confirmPassword = value;
                if (!StringUtils.isEmpty(value) && value === this.password) {
                  this.confirmPasswordError = '';
                }
              }
            })

            // 注册按钮
            CustomButton({
              text: '注册',
              type: ButtonType.PRIMARY,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              loading: this.isLoading,
              onButtonClick: () => {
                this.handleRegister();
              }
            })

            // 登录链接
            Row() {
              Text('已有账号？')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)

              Text('立即登录')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.PRIMARY)
                .fontWeight(FontWeight.Medium)
                .onClick(() => {
                  this.navigateToLogin();
                })
            }
            .justifyContent(FlexAlign.Center)
            .margin({ top: 16, bottom: 32 })
          }
          .width('100%')
          .padding({ left: 32, right: 32 })
        }
        .layoutWeight(1)
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Colors.BACKGROUND)

      // 加载对话框
      LoadingDialog({
        message: '注册中...',
        isVisible: this.isLoading
      })

      // Toast提示
      Toast({
        message: this.toastMessage,
        type: this.toastType,
        isVisible: this.showToast
      })
    }
    .width('100%')
    .height('100%')
  }
}
