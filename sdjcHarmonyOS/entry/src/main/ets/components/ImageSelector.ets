import picker from '@ohos.file.picker';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import { BusinessError } from '@ohos.base';

@Component
export struct ImageSelector {
  @State selectedImages: Array<string> = [];
  @State isLoading: boolean = false;

  // 选择图片
  selectImages() {
    this.isLoading = true;
    try {
      // 创建图片选择器配置
      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 5; // 最多选择5张图片

      // 创建图片选择器实例
      const photoPicker = new picker.PhotoViewPicker();
      
      // 启动图片选择器
      photoPicker.select(photoSelectOptions).then((photoSelectResult: picker.PhotoSelectResult) => {
        if (photoSelectResult && photoSelectResult.photoUris.length > 0) {
          this.selectedImages = photoSelectResult.photoUris;
          console.info('选择的图片URI：', JSON.stringify(photoSelectResult.photoUris));
        }
        this.isLoading = false;
      }).catch((error: BusinessError) => {
        console.error('图片选择失败：', JSON.stringify(error));
        this.isLoading = false;
      });
    } catch (error) {
      console.error('启动图片选择器失败：', JSON.stringify(error));
      this.isLoading = false;
    }
  }

  // 清空选择的图片
  clearImages() {
    this.selectedImages = [];
  }

  build() {
    Column({ space: 16 }) {
      // 标题
      Text('图片选择器')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      // 操作按钮
      Row({ space: 16 }) {消息提
        Button('选择图片')
          .fontSize(16)
          .backgroundColor('#007DFF')
          .borderRadius(8)
          .padding({ left: 20, right: 20, top: 10, bottom: 10 })
          .enabled(!this.isLoading)
          .onClick(() => {
            this.selectImages();
          })

        if (this.selectedImages.length > 0) {
          Button('清空图片')
            .fontSize(16)
            .backgroundColor('#FF4444')
            .borderRadius(8)
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .onClick(() => {
              this.clearImages();
            })
        }
      }
      .justifyContent(FlexAlign.Center)

      // 加载提示
      if (this.isLoading) {
        Row() {
          LoadingProgress()
            .width(24)
            .height(24)
            .margin({ right: 8 })
          Text('正在加载...')
            .fontSize(14)
            .fontColor('#666666')
        }
        .justifyContent(FlexAlign.Center)
        .margin({ top: 16 })
      }

      // 图片显示区域
      if (this.selectedImages.length > 0 && !this.isLoading) {
        Column({ space: 12 }) {
          Text(`已选择 ${this.selectedImages.length} 张图片`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333333')

          // 图片网格显示
          Grid() {
            ForEach(this.selectedImages, (imageUri: string, index: number) => {
              GridItem() {
                Stack() {
                  Image(imageUri)
                    .width('100%')
                    .height(120)
                    .objectFit(ImageFit.Cover)
                    .borderRadius(8)
                    .backgroundColor('#F0F0F0')

                  // 删除按钮
                  Button('×')
                    .width(24)
                    .height(24)
                    .fontSize(16)
                    .fontColor('#FFFFFF')
                    .backgroundColor('#FF4444')
                    .borderRadius(12)
                    .position({ x: '90%', y: '5%' })
                    .onClick(() => {
                      this.selectedImages.splice(index, 1);
                    })
                }
                .width('100%')
                .height(120)
              }
            }, (imageUri: string, index: number) => `${imageUri}_${index}`)
          }
          .columnsTemplate('1fr 1fr 1fr')
          .columnsGap(8)
          .rowsGap(8)
          .width('100%')
          .padding({ left: 16, right: 16 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      // 空状态提示
      if (this.selectedImages.length === 0 && !this.isLoading) {
        Column({ space: 12 }) {
          Image($r('app.media.startIcon'))
            .width(80)
            .height(80)
            .opacity(0.3)

          Text('还没有选择图片')
            .fontSize(16)
            .fontColor('#999999')

          Text('点击"选择图片"按钮从相册选择图片')
            .fontSize(14)
            .fontColor('#CCCCCC')
            .textAlign(TextAlign.Center)
        }
        .justifyContent(FlexAlign.Center)
        .margin({ top: 40, bottom: 40 })
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor('#FAFAFA')
  }
}










