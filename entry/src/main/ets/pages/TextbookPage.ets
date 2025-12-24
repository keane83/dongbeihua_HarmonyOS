
import { pdfService, pdfViewManager, PdfView } from '@kit.PDFKit'
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { webview } from '@kit.ArkWeb';

@Entry
@Component
export struct TextbookPage {
  controller: webview.WebviewController = new webview.WebviewController();
  @State localProgressValue: number = 0;
  @State isHiddenLocalProgress: Boolean = true;

  @State bookCoverDismiss: boolean = false;
  @State bookCoverDismiss2: boolean = false;

  aboutToAppear(): void {
  }

  build() {
    Stack(){

      Column() {
      if (this.isHiddenLocalProgress) {
        Progress({
          value: 0,
          total: 100,
          type: ProgressType.Linear
        })
          .width('100%')
          .height(10)
          .value(this.localProgressValue)
          .color(Color.Green)
      }
      Web({ src: 'resource://rawfile/fangyancidian.pdf#toolbar=0', controller: this.controller })
        .onProgressChange((event) => {
          if (event) {
            this.localProgressValue = event.newProgress;
            if (this.localProgressValue >= 100) {
              this.isHiddenLocalProgress = false;
            }
          }
        })
        .horizontalScrollBarAccess(true)
        .domStorageAccess(true)
    }
    .width('100%')
    .height('100%')

      if (this.bookCoverDismiss2 == false) {
        Column() {
          Image($r('app.media.bookcover2'))
            .width('100%')
            .objectFit(ImageFit.Cover)
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .height('100%')
        .backgroundColor(Color.White)
        .onClick(()=>{
          this.bookCoverDismiss2 = true
        })
      }

      if (this.bookCoverDismiss == false) {
          Column() {
            Image($r('app.media.bookcover'))
              .width('100%')
              .objectFit(ImageFit.Cover)
          }
          .justifyContent(FlexAlign.Center)
          .width('100%')
          .height('100%')
          .backgroundColor('#FFFBC7')
          .onClick(()=>{
            this.bookCoverDismiss = true
          })
      }

    }
    .width('100%')
    .height('100%')
  }
}
