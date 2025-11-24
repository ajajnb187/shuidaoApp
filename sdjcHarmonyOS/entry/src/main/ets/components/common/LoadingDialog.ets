// 加载对话框组件
import { Colors, FontSizes } from '../../constants/AppConstants';

@Component
export struct LoadingDialog {
  @Prop message: string = '加载中...';
  @Prop isVisible: boolean = false;

  build() {
    if (this.isVisible) {
      Stack() {
        // 背景遮罩
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0, 0, 0, 0.5)')

        // 加载内容
        Column({ space: 16 }) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Colors.PRIMARY)

          Text(this.message)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.TEXT_PRIMARY)
        }
        .width(120)
        .height(120)
        .backgroundColor(Colors.SURFACE)
        .borderRadius(12)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
      .zIndex(1000)
    }
  }
}





















