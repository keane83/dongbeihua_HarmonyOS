import router from '@ohos.router';
import web_webview from '@ohos.web.webview';

@Entry
@Component
export struct HistoryPage {
  controller: web_webview.WebviewController = new web_webview.WebviewController();

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()
      
      // Web组件展示HTML内容
      this.buildWebContent()
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.section_bg'))

  }

  @Builder
  buildHeader() {
    Row() {
      Button('←')
        .fontSize(20)
        .fontColor($r('app.color.text_primary'))
        .backgroundColor(Color.Transparent)
        .margin({ right: 12 })
        .onClick(() => router.back())


    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildWebContent() {
    Web({ src: $rawfile('history.html'), controller: this.controller })
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.section_bg'))
      .onPageBegin((event) => {
        console.info('Web页面开始加载');
      })
      .onPageEnd((event) => {
        console.info('Web页面加载完成');
      })
      .onErrorReceive((event) => {
        console.error('Web页面加载错误:', event.error);
      })
  }
}
