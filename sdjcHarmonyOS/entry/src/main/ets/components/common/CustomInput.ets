// 自定义输入框组件
import { Colors, FontSizes, BorderRadius, Spacing } from '../../constants/AppConstants';

@Component
export struct CustomInput {
  @Prop placeholder: string = '';
  @Prop value: string = '';
  @Prop inputType: InputType = InputType.Normal;
  @Prop maxLength: number = 100;
  @Prop inputEnabled: boolean = true;
  @Prop showError: boolean = false;
  @Prop errorMessage: string = '';
  @State private isFocused: boolean = false;
  onInputChange?: (value: string) => void;

  build() {
    Column({ space: 4 }) {
      // 输入框
      Stack() {
        TextInput({
          placeholder: this.placeholder,
          text: this.value
        })
          .type(this.inputType)
          .maxLength(this.maxLength)
          .enabled(this.inputEnabled)
          .placeholderColor(Colors.TEXT_DISABLED)
          .fontSize(FontSizes.NORMAL)
          .fontColor(Colors.TEXT_PRIMARY)
          .backgroundColor('transparent')
          .borderRadius(0)
          .padding({ left: Spacing.MEDIUM, right: Spacing.MEDIUM })
          .onChange((value: string) => {
            if (this.onInputChange) {
              this.onInputChange(value);
            }
          })
          .onFocus(() => {
            this.isFocused = true;
          })
          .onBlur(() => {
            this.isFocused = false;
          })
      }
      .width('100%')
      .height(48)
      .backgroundColor(Colors.SURFACE)
      .borderColor(this.getBorderColor())
      .borderWidth(1)
      .borderRadius(BorderRadius.NORMAL)

      // 错误提示
      if (this.showError && this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(FontSizes.SMALL)
          .fontColor(Colors.ERROR)
          .margin({ left: Spacing.SMALL })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private getBorderColor(): string {
    if (this.showError) return Colors.ERROR;
    if (this.isFocused) return Colors.PRIMARY;
    return Colors.DIVIDER;
  }
}