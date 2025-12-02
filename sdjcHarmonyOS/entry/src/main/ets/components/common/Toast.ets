// Toast 提示组件
import { Colors, FontSizes, AnimationDuration } from '../../constants/AppConstants';

export enum ToastType {
  SUCCESS = 'success',
  ERROR = 'error',
  WARNING = 'warning',
  INFO = 'info'
}

@Component
export struct Toast {
  @Prop message: string = '';
  @Prop type: ToastType = ToastType.INFO;
  @Prop isVisible: boolean = false;
  @Prop duration: number = 3000;

  private getBackgroundColor(): string {
    switch (this.type) {
      case ToastType.SUCCESS:
        return Colors.SUCCESS;
      case ToastType.ERROR:
        return Colors.ERROR;
      case ToastType.WARNING:
        return Colors.WARNING;
      default:
        return Colors.INFO;
    }
  }

  private getIcon(): string {
    switch (this.type) {
      case ToastType.SUCCESS:
        return '✓';
      case ToastType.ERROR:
        return '✗';
      case ToastType.WARNING:
        return '⚠';
      default:
        return 'ℹ';
    }
  }

  build() {
    if (this.isVisible) {
      Stack() {
        Row({ space: 8 }) {
          Text(this.getIcon())
            .fontSize(FontSizes.MEDIUM)
            .fontColor(Colors.SURFACE)

          Text(this.message)
            .fontSize(FontSizes.NORMAL)
            .fontColor(Colors.SURFACE)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor(this.getBackgroundColor())
        .borderRadius(8)
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
        .shadow({
          radius: 8,
          color: 'rgba(0, 0, 0, 0.2)',
          offsetX: 0,
          offsetY: 2
        })
      }
      .width('80%')
      .position({ x: '10%', y: '45%' })
      .zIndex(2000)
    }
  }
}





















