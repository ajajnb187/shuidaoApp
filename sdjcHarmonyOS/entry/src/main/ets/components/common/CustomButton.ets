// 自定义按钮组件
import { Colors, FontSizes, BorderRadius, Spacing } from '../../constants/AppConstants';

export enum ButtonType {
  PRIMARY = 'primary',
  SECONDARY = 'secondary',
  OUTLINE = 'outline',
  TEXT = 'text'
}

export enum ButtonSize {
  SMALL = 'small',
  MEDIUM = 'medium',
  LARGE = 'large'
}

@Component
export struct CustomButton {
  @Prop text: string = '';
  @Prop type: ButtonType = ButtonType.PRIMARY;
  @Prop buttonSize: ButtonSize = ButtonSize.MEDIUM;
  @Prop disabled: boolean = false;
  @Prop loading: boolean = false;
  @Prop fullWidth: boolean = false;
  onButtonClick?: () => void;

  private getBackgroundColor(): string {
    if (this.disabled || this.loading) return Colors.TEXT_DISABLED;
    
    switch (this.type) {
      case ButtonType.PRIMARY:
        return Colors.PRIMARY;
      case ButtonType.SECONDARY:
        return Colors.SECONDARY;
      case ButtonType.OUTLINE:
        return Colors.SURFACE;
      case ButtonType.TEXT:
        return 'transparent';
      default:
        return Colors.PRIMARY;
    }
  }

  private getTextColor(): string {
    if (this.disabled || this.loading) return Colors.TEXT_DISABLED;
    
    switch (this.type) {
      case ButtonType.PRIMARY:
      case ButtonType.SECONDARY:
        return Colors.SURFACE;
      case ButtonType.OUTLINE:
        return Colors.PRIMARY;
      case ButtonType.TEXT:
        return Colors.PRIMARY;
      default:
        return Colors.SURFACE;
    }
  }

  private getBorderColor(): string {
    if (this.type === ButtonType.OUTLINE) {
      return this.disabled ? Colors.TEXT_DISABLED : Colors.PRIMARY;
    }
    return 'transparent';
  }

  private getButtonHeight(): number {
    switch (this.buttonSize) {
      case ButtonSize.SMALL:
        return 32;
      case ButtonSize.MEDIUM:
        return 40;
      case ButtonSize.LARGE:
        return 48;
      default:
        return 40;
    }
  }

  private getFontSize(): number {
    switch (this.buttonSize) {
      case ButtonSize.SMALL:
        return FontSizes.SMALL;
      case ButtonSize.MEDIUM:
        return FontSizes.NORMAL;
      case ButtonSize.LARGE:
        return FontSizes.MEDIUM;
      default:
        return FontSizes.NORMAL;
    }
  }

  build() {
    Button() {
      Row({ space: 8 }) {
        if (this.loading) {
          LoadingProgress()
            .width(16)
            .height(16)
            .color(this.getTextColor())
        }
        
        Text(this.text)
          .fontSize(this.getFontSize())
          .fontColor(this.getTextColor())
          .fontWeight(FontWeight.Medium)
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
    }
    .width(this.fullWidth ? '100%' : undefined)
    .height(this.getButtonHeight())
    .backgroundColor(this.getBackgroundColor())
    .borderColor(this.getBorderColor())
    .borderWidth(this.type === ButtonType.OUTLINE ? 1 : 0)
    .borderRadius(BorderRadius.NORMAL)
    .enabled(!this.disabled && !this.loading)
    .onClick(() => {
      if (this.onButtonClick && !this.disabled && !this.loading) {
        this.onButtonClick();
      }
    })
  }
}