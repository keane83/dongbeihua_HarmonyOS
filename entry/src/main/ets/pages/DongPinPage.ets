import router from '@ohos.router';

@Component
export struct DongPinPage {
  // 生成图片资源数组 (pintu1 到 pintu31)
  private imageResources: Resource[] = [
    $r('app.media.pintu1'),
    $r('app.media.pintu2'),
    $r('app.media.pintu3'),
    $r('app.media.pintu4'),
    $r('app.media.pintu5'),
    $r('app.media.pintu6'),
    $r('app.media.pintu7'),
    $r('app.media.pintu8'),
    $r('app.media.pintu9'),
    $r('app.media.pintu10'),
    $r('app.media.pintu11'),
    $r('app.media.pintu12'),
    $r('app.media.pintu13'),
    $r('app.media.pintu14'),
    $r('app.media.pintu15'),
    $r('app.media.pintu16'),
    $r('app.media.pintu17'),
    $r('app.media.pintu18'),
    $r('app.media.pintu19'),
    $r('app.media.pintu20'),
    $r('app.media.pintu21'),
    $r('app.media.pintu22'),
    $r('app.media.pintu23'),
    $r('app.media.pintu24'),
    $r('app.media.pintu25'),
    $r('app.media.pintu26'),
    $r('app.media.pintu27'),
    $r('app.media.pintu28'),
    $r('app.media.pintu29'),
    $r('app.media.pintu30'),
    $r('app.media.pintu31')
  ];

  // 处理图片点击事件
  private onImageClick(index: number) {
    const picIndex: number = index + 1; // 图片索引从1开始（pintu1到pintu31）
    router.pushUrl({
      url: 'pages/PuzzlePage',
      params: { picIndex: picIndex }
    }).then(() => {
      console.info('跳转到拼图页面，图片索引:', picIndex);
    }).catch((error: Error) => {
      console.error('跳转失败:', String(error));
    });
  }

  build() {
    Column() {
      // 导航栏
      this.buildHeader()
      
      // 图片网格布局
      Scroll() {
        Grid() {
          ForEach(this.imageResources, (image: Resource, index: number) => {
            GridItem() {
              Column() {
                Image(image)
                  .width('100%')
                  .height('100%')
                  .objectFit(ImageFit.Cover)
                  .borderRadius(12)
              }
              .width('100%')
              .height('100%')
              .backgroundColor($r('app.color.section_bg'))
              .borderRadius(12)
              .onClick(() => {
                this.onImageClick(index);
              })
            }
            .width('100%')
            .aspectRatio(1)
          }, (image: Resource, index: number) => `pintu${index + 1}`)
        }
        .columnsTemplate('1fr 1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 16 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .expandSafeArea()
    .backgroundColor($r('app.color.section_bg'))
  }

  @Builder
  buildHeader() {
    Row() {
      // Button('←')
      //   .fontSize(20)
      //   .fontColor($r('app.color.text_primary'))
      //   .backgroundColor(Color.Transparent)
      //   .margin({ right: 12 })
      //   .onClick(() => router.back())

      Text('东北拼图')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    // .expandSafeArea()
  }
}

