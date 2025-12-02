// 登录页面
import router from '@ohos.router';
import { UserManager, LoginRequest, HuaweiAccountLoginRequest } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing, Routes } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { CustomInput } from '../../components/common/CustomInput';
import { LoadingDialog } from '../../components/common/LoadingDialog';
import { Toast, ToastType } from '../../components/common/Toast';
import { StringUtils } from '../../utils/CommonUtils';
import { authentication } from '@kit.AccountKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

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
  @State isAgreementAccepted: boolean = false;

  private apiService = ApiService.getInstance();
  private userManager = UserManager.getInstance();
  private logTag: string = 'Login';
  private domainId: number = 0x0000;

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

  // 华为账号一键登录（直接调用authentication API）
  private async handleHuaweiAccountLogin() {
    if (!this.isAgreementAccepted) {
      this.showToastMessage('请先阅读并同意用户协议', ToastType.ERROR);
      return;
    }
    
    hilog.info(this.domainId, this.logTag, '开始华为账号一键登录');
    this.isHuaweiLoginLoading = true;
    
    try {
      // 创建授权请求
      const authRequest = new authentication.HuaweiIDProvider().createAuthorizationWithHuaweiIDRequest();
      authRequest.scopes = ['openid', 'profile'];
      authRequest.state = `login_${Date.now()}`;
      authRequest.forceAuthorization = false;
      
      // 执行授权请求
      const controller = new authentication.AuthenticationController();
      const response: authentication.AuthorizationWithHuaweiIDResponse = await controller.executeRequest(authRequest);
      
      if (response && response.data) {
        hilog.info(this.domainId, this.logTag, '华为账号授权成功');
        
        // 构建华为账号登录请求
        const loginRequest: HuaweiAccountLoginRequest = {
          authorizationCode: response.data.authorizationCode ?? '',
          idToken: response.data.idToken,
          openId: response.data.openID ?? '',
          unionId: response.data.unionID ?? '',
          displayName: '',  // 一键登录不提供displayName
          avatarUrl: response.data.avatarUri ?? '',  // 注意是avatarUri不是avatarURI
          email: ''  // 一键登录不提供email
        };
        
        // 调用后端华为账号登录接口
        hilog.info(this.domainId, this.logTag, '发起后端华为账号登录请求');
        const apiResponse = await this.apiService.huaweiAccountLogin(loginRequest);
        
        if (apiResponse.success && apiResponse.data) {
          hilog.info(this.domainId, this.logTag, '华为账号登录成功');
          this.showToastMessage('华为账号登录成功', ToastType.SUCCESS);
          
          // 延迟跳转到主页面
          setTimeout(() => {
            router.pushUrl({
              url: 'pages/MainTabs'
            });
          }, 1500);
        } else {
          hilog.warn(this.domainId, this.logTag, `后端华为账号登录失败: ${apiResponse.message}`);
          this.showToastMessage(apiResponse.message || '华为账号登录失败', ToastType.ERROR);
        }
      }
    } catch (error) {
      hilog.error(this.domainId, this.logTag, `华为账号登录异常: ${JSON.stringify(error)}`);
      const err = error as BusinessError;
      
      // 处理各种错误情况
      if (err.code === 1001502005) { // 网络错误
        this.showToastMessage('网络未连接，请检查网络设置', ToastType.ERROR);
      } else if (err.code === 1001502001) { // 账号未登录
        this.showToastMessage('华为账号未登录，请重试', ToastType.ERROR);
      } else if (err.code === 1001500003) { // 不支持
        this.showToastMessage('该账号不支持一键登录', ToastType.ERROR);
      } else {
        this.showToastMessage('华为账号登录失败，请重试', ToastType.ERROR);
      }
    } finally {
      this.isHuaweiLoginLoading = false;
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
            .margin({ top: 20, bottom: 20 })

            // 华为账号一键登录（自定义图标）
            Column({ space: 12 }) {
              Column({ space: 8 }) {
                Image($r('app.media.huawei'))
                  .width(56)
                  .height(56)
                  .borderRadius(28)
                  .onClick(() => {
                    this.handleHuaweiAccountLogin();
                  })
                
                Text('华为账号登录')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
              }
              .alignItems(HorizontalAlign.Center)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            
            // 用户协议勾选框
            Row({ space: 8 }) {
              Checkbox()
                .select(this.isAgreementAccepted)
                .onChange((value: boolean) => {
                  this.isAgreementAccepted = value;
                })
                .width(18)
                .height(18)
              
              Text() {
                Span('已阅读并同意')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Span('《用户协议》')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.PRIMARY)
                Span('和')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.TEXT_SECONDARY)
                Span('《隐私政策》')
                  .fontSize(FontSizes.SMALL)
                  .fontColor(Colors.PRIMARY)
              }
            }
            .justifyContent(FlexAlign.Center)
            .margin({ top: 20 })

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
