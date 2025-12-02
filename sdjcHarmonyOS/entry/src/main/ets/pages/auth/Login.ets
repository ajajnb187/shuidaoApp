// 登录页面
import router from '@ohos.router';
import { UserManager, LoginRequest, HuaweiAccountLoginRequest } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { HuaweiAccountService } from '../../services/HuaweiAccountService';
import { Colors, FontSizes, Spacing, Routes } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { CustomInput } from '../../components/common/CustomInput';
import { LoadingDialog } from '../../components/common/LoadingDialog';
import { Toast, ToastType } from '../../components/common/Toast';
import { StringUtils } from '../../utils/CommonUtils';

@Entry
@Component
struct Login {
  @State username: string = '';
  @State password: string = '';
  @State isLoading: boolean = false;
  @State showToast: boolean = false;
  @State toastMessage: string = '';
  @State toastType: ToastType = ToastType.INFO;
  @State usernameError: string = '';
  @State passwordError: string = '';
  @State isHuaweiLoginLoading: boolean = false;

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();
  private huaweiAccountService = HuaweiAccountService.getInstance();

  // 验证输入
  private validateInput(): boolean {
    let isValid = true;

    // 验证用户名
    if (StringUtils.isEmpty(this.username)) {
      this.usernameError = '请输入用户名';
      isValid = false;
    } else {
      this.usernameError = '';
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

  // 登录
  private async handleLogin() {
    if (!this.validateInput()) {
      return;
    }

    console.info('[Login] 开始登录流程，用户名:', this.username);
    this.isLoading = true;

    try {
      const loginRequest: LoginRequest = {
        username: this.username,
        password: this.password
      };

      console.info('[Login] 发起登录请求');
      const response = await this.apiService.login(loginRequest);
      console.info('[Login] 登录请求完成，响应:', response.success);
      
      if (response.success && response.data) {
        // ApiService内部已经调用UserManager保存登录信息
        console.info('[Login] 登录成功，用户:', response.data.user.username);
        
        // 验证登录状态是否正确保存
        const userManager = UserManager.getInstance();
        const isLoggedIn = userManager.isUserLoggedIn();
        console.info('[Login] 验证登录状态保存结果:', isLoggedIn);
        
        this.showToastMessage('登录成功', ToastType.SUCCESS);
        
        // 延迟跳转到主页面
        setTimeout(() => {
          console.info('[Login] 准备跳转到主页面');
          router.pushUrl({
            url: 'pages/MainTabs'
          });
        }, 1500);
      } else {
        console.warn('[Login] 登录失败:', response.message);
        this.showToastMessage(response.message || '登录失败', ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Login] 登录异常:', error);
      this.showToastMessage('网络异常，请重试', ToastType.ERROR);
    } finally {
      this.isLoading = false;
      console.info('[Login] 登录流程结束');
    }
  }

  // 跳转到注册页面
  private navigateToRegister() {
    router.pushUrl({
      url: 'pages/auth/Register'
    });
  }

  // 华为账号一键登录
  private async handleHuaweiAccountLogin() {
    console.info('[Login] 开始华为账号一键登录流程');
    this.isHuaweiLoginLoading = true;

    try {
      // 调用华为账号登录服务
      const authResult = await this.huaweiAccountService.login();
      
      if (!authResult.success) {
        console.error('[Login] 华为账号授权失败:', authResult.errorMessage);
        this.showToastMessage(authResult.errorMessage || '华为账号登录失败', ToastType.ERROR);
        return;
      }

      if (!authResult.authorizationCode || !authResult.accountInfo) {
        console.error('[Login] 华为账号授权数据不完整');
        this.showToastMessage('获取华为账号信息失败', ToastType.ERROR);
        return;
      }

      console.info('[Login] 华为账号授权成功，准备调用后端登录接口');
      
      // 构建华为账号登录请求
      const loginRequest: HuaweiAccountLoginRequest = {
        authorizationCode: authResult.authorizationCode,
        idToken: authResult.idToken,
        openId: authResult.accountInfo.openId,
        unionId: authResult.accountInfo.unionId,
        displayName: authResult.accountInfo.displayName,
        avatarUrl: authResult.accountInfo.avatarUrl,
        email: authResult.accountInfo.email
      };

      // 调用后端华为账号登录接口
      console.info('[Login] 发起后端华为账号登录请求');
      const response = await this.apiService.huaweiAccountLogin(loginRequest);
      
      if (response.success && response.data) {
        console.info('[Login] 华为账号登录成功，用户:', response.data.user.username);
        
        // 验证登录状态是否正确保存
        const isLoggedIn = this.userManager.isUserLoggedIn();
        console.info('[Login] 验证华为账号登录状态保存结果:', isLoggedIn);
        
        this.showToastMessage('华为账号登录成功', ToastType.SUCCESS);
        
        // 延迟跳转到主页面
        setTimeout(() => {
          console.info('[Login] 准备跳转到主页面');
          router.pushUrl({
            url: 'pages/MainTabs'
          });
        }, 1500);
      } else {
        console.warn('[Login] 后端华为账号登录失败:', response.message);
        this.showToastMessage(response.message || '华为账号登录失败', ToastType.ERROR);
      }
    } catch (error) {
      console.error('[Login] 华为账号登录异常:', error);
      this.showToastMessage('华为账号登录异常，请重试', ToastType.ERROR);
    } finally {
      this.isHuaweiLoginLoading = false;
      console.info('[Login] 华为账号登录流程结束');
    }
  }

  build() {
    Stack() {
      Column() {
        // 顶部logo和标题
        Column({ space: 24 }) {
          // Logo区域
          Column({ space: 12 }) {
            Image($r('app.media.startIcon'))
              .width(80)
              .height(80)
              .borderRadius(16)

            Text('稻香')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(Colors.PRIMARY)

            Text('智能水稻病虫害检测防治专家')
              .fontSize(FontSizes.NORMAL)
              .fontColor(Colors.TEXT_SECONDARY)
              .textAlign(TextAlign.Center)
          }
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .margin({ top: 60, bottom: 40 })


          // 登录表单
          Column({ space: 20 }) {
            // 用户名输入
            CustomInput({
              placeholder: '请输入用户名',
              value: this.username,
              showError: !StringUtils.isEmpty(this.usernameError),
              errorMessage: this.usernameError,
              onInputChange: (value: string) => {
                this.username = value;
                if (!StringUtils.isEmpty(value)) {
                  this.usernameError = '';
                }
              }
            })

            // 密码输入
            CustomInput({
              placeholder: '请输入密码',
              value: this.password,
              inputType: InputType.Password,
              showError: !StringUtils.isEmpty(this.passwordError),
              errorMessage: this.passwordError,
              onInputChange: (value: string) => {
                this.password = value;
                if (!StringUtils.isEmpty(value)) {
                  this.passwordError = '';
                }
              }
            })

            // 登录按钮
            CustomButton({
              text: '登录',
              type: ButtonType.PRIMARY,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              loading: this.isLoading,
              onButtonClick: () => {
                this.handleLogin();
              }
            })

            // 分隔线
            Row() {
              Divider()
                .width('40%')
                .height(1)
                .color(Colors.BORDER)
              
              Text('或')
                .fontSize(FontSizes.SMALL)
                .fontColor(Colors.TEXT_SECONDARY)
                .margin({ left: 12, right: 12 })
              
              Divider()
                .width('40%')
                .height(1)
                .color(Colors.BORDER)
            }
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            .margin({ top: 20, bottom: 16 })

            // 华为账号一键登录按钮
            CustomButton({
              text: '华为账号一键登录',
              type: ButtonType.OUTLINE,
              buttonSize: ButtonSize.LARGE,
              fullWidth: true,
              loading: this.isHuaweiLoginLoading,
              onButtonClick: () => {
                this.handleHuaweiAccountLogin();
              }
            })

            // 注册链接
            Row() {
              Text('还没有账号？')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.TEXT_SECONDARY)

              Text('立即注册')
                .fontSize(FontSizes.NORMAL)
                .fontColor(Colors.PRIMARY)
                .fontWeight(FontWeight.Medium)
                .onClick(() => {
                  this.navigateToRegister();
                })
            }
            .justifyContent(FlexAlign.Center)
            .margin({ top: 16 })
          }
          .width('100%')
          .padding({ left: 32, right: 32 })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Colors.BACKGROUND)
      .justifyContent(FlexAlign.Start)

      // 加载对话框
      LoadingDialog({
        message: '登录中...',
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
