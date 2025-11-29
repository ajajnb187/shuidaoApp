// 编辑个人资料页面
import router from '@ohos.router';
import picker from '@ohos.file.picker';
import fs from '@ohos.file.fs';
import image from '@ohos.multimedia.image';
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import { common } from '@kit.AbilityKit';
import { UserManager, User, UpdateProfileRequest } from '../../models/UserModel';
import { ApiService } from '../../services/ApiService';
import { Colors, FontSizes, Spacing } from '../../constants/AppConstants';
import { CustomButton, ButtonType, ButtonSize } from '../../components/common/CustomButton';
import { Toast, ToastType } from '../../components/common/Toast';
import { ImageUtils } from '../../utils/CommonUtils';

@Entry
@Component
struct EditProfile {
  @State currentUser: User | null = UserManager.getInstance().getCurrentUser();
  @State nickname: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State address: string = '';
  @State avatarUrl: string = '';
  @State selectedImageUri: string = '';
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
      this.avatarUrl = this.currentUser.avatar || '';
    }
  }

  /**
   * 🔥 将MinIO头像URL转换为后端代理URL
   * 解决HarmonyOS模拟器无法直接访问MinIO签名URL的问题
   * 
   * MinIO URL格式: http://localhost:9000/user-avatars/xxx.jpg?签名参数
   * 代理URL格式: http://10.0.2.2:8084/api/user/avatar-proxy/xxx.jpg
   */
  private convertAvatarToProxyUrl(minioUrl: string | undefined): string | undefined {
    if (!minioUrl) return undefined;
    
    try {
      // 匹配 MinIO URL 中的对象名（user-avatars bucket）
      const match = minioUrl.match(/user-avatars\/([^?]+)/);
      if (match && match[1]) {
        const objectName = match[1];
        // 使用后端代理接口
        const proxyUrl = `http://10.0.2.2:8084/api/user/avatar-proxy/${objectName}`;
        console.info('[EditProfile] 🔄 头像URL转换 - 原始:', minioUrl);
        console.info('[EditProfile] 🔄 头像URL转换 - 代理:', proxyUrl);
        return proxyUrl;
      }
    } catch (e) {
      console.error('[EditProfile] ❌ 头像URL转换失败:', e);
    }
    
    return minioUrl; // 转换失败，返回原URL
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

  // 请求相册权限
  private async requestPermissions(): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const context = getContext(this) as common.UIAbilityContext;
      
      const permissions: Permissions[] = [
        'ohos.permission.READ_IMAGEVIDEO',
        'ohos.permission.WRITE_IMAGEVIDEO'
      ];

      for (const permission of permissions) {
        const grantStatus = await atManager.checkAccessToken(context.applicationInfo.accessTokenId, permission);
        if (grantStatus !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
          const requestResult = await atManager.requestPermissionsFromUser(context, [permission]);
          if (requestResult.authResults[0] !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
            this.showToastMessage('需要相册访问权限才能选择图片', ToastType.ERROR);
            return false;
          }
        }
      }
      
      return true;
    } catch (error) {
      console.error('请求权限失败:', JSON.stringify(error));
      this.showToastMessage('权限请求失败', ToastType.ERROR);
      return false;
    }
  }

  // 选择头像
  private async selectAvatar() {
    try {
      const hasPermission = await this.requestPermissions();
      if (!hasPermission) return;

      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      const photoPicker = new picker.PhotoViewPicker();
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      
      if (photoSelectResult && photoSelectResult.photoUris.length > 0) {
        this.selectedImageUri = photoSelectResult.photoUris[0];
        this.showToastMessage('头像选择成功', ToastType.SUCCESS);
      }
    } catch (error) {
      console.error('选择头像失败:', JSON.stringify(error));
      this.showToastMessage('选择头像失败，请重试', ToastType.ERROR);
    }
  }

  // 保存资料
  private async saveProfile() {
    if (!this.validateForm()) return;

    try {
      this.isLoading = true;
      
      // 如果选择了新头像，先上传
      let uploadedAvatarUrl = this.avatarUrl;
      if (this.selectedImageUri) {
        try {
          console.info('[EditProfile] 开始上传头像');
          const avatarUrl = await this.uploadAvatar();
          if (avatarUrl) {
            uploadedAvatarUrl = avatarUrl;
            console.info('[EditProfile] 头像上传成功:', avatarUrl);
          }
        } catch (uploadError) {
          console.error('[EditProfile] 头像上传失败:', uploadError);
          this.showToastMessage('头像上传失败，但其他信息会保存', ToastType.WARNING);
        }
      }

      const request: UpdateProfileRequest = {
        nickname: this.nickname,
        phone: this.phone || undefined,
        email: this.email || undefined,
        address: this.address || undefined,
        avatar: uploadedAvatarUrl || undefined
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
  
  // 上传头像到后端
  private async uploadAvatar(): Promise<string | null> {
    try {
      console.info('[EditProfile] 开始处理图片文件');
      
      // 1. 打开相册文件（获取fd）
      const sourceFile = fs.openSync(this.selectedImageUri, fs.OpenMode.READ_ONLY);
      console.info('[EditProfile] 相册文件打开成功，fd:', sourceFile.fd);
      
      // 2. 复制到应用目录（相册文件不能直接读取完整内容）
      const context = getContext(this) as common.UIAbilityContext;
      const tempPath = context.filesDir + '/avatar_temp_' + Date.now() + '.jpg';
      console.info('[EditProfile] 临时文件路径:', tempPath);
      
      fs.copyFileSync(sourceFile.fd, tempPath);
      fs.closeSync(sourceFile);
      console.info('[EditProfile] 文件复制完成');
      
      // 3. 读取复制后的文件
      const tempFile = fs.openSync(tempPath, fs.OpenMode.READ_ONLY);
      const fileSize = fs.statSync(tempPath).size;
      const buffer = new ArrayBuffer(fileSize);
      fs.readSync(tempFile.fd, buffer);
      fs.closeSync(tempFile);
      
      console.info('[EditProfile] 图片读取成功，大小:', fileSize, 'bytes');
      
      // 4. 删除临时文件
      try {
        fs.unlinkSync(tempPath);
        console.info('[EditProfile] 临时文件已删除');
      } catch (deleteError) {
        console.warn('[EditProfile] 删除临时文件失败:', deleteError);
      }
      
      // 5. 调用API上传头像
      const response = await this.apiService.uploadAvatar(buffer, 'avatar.jpg');
      
      if (response.success && response.data) {
        console.info('[EditProfile] 头像上传API成功:', response.data);
        return response.data;
      } else {
        const errorMsg = response.message || '上传失败';
        throw new Error(errorMsg);
      }
    } catch (error) {
      console.error('[EditProfile] 上传头像失败:', error);
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('上传头像失败');
      }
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
            // 头像选择
            Column({ space: 12 }) {
              Text('头像')
                .fontSize(FontSizes.NORMAL)
                .fontWeight(FontWeight.Medium)
                .fontColor(Colors.TEXT_PRIMARY)
              
              // 头像预览和选择按钮
              Column({ space: 12 }) {
                // 头像预览
                Image(this.selectedImageUri || this.convertAvatarToProxyUrl(this.avatarUrl) || ImageUtils.getDefaultAvatar(this.currentUser?.username || ''))
                  .width(100)
                  .height(100)
                  .borderRadius(50)
                  .backgroundColor(Colors.BACKGROUND)
                  .border({ width: 2, color: Colors.DIVIDER })
                
                // 选择头像按钮
                Button('选择头像')
                  .backgroundColor(Colors.PRIMARY)
                  .fontColor('#FFFFFF')
                  .borderRadius(8)
                  .padding({ left: 24, right: 24, top: 8, bottom: 8 })
                  .onClick(() => {
                    this.selectAvatar();
                  })
              }
              .alignItems(HorizontalAlign.Center)
              .width('100%')
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')
            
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

