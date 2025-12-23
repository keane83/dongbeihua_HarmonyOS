import router from '@ohos.router';
import webview from '@ohos.web.webview';

// 定义分类参数接口
interface FoodCategoryParam {
  name: string;
}

@Entry
@Component
export struct FoodDetail {
  @State categoryName: string = '';
  @State htmlFileName: string = '';
  controller: webview.WebviewController = new webview.WebviewController();

  aboutToAppear() {
    const params: ESObject = router.getParams() as ESObject;
    if (params && params['category']) {
      const categoryStr: string = params['category'] as string;
      const category: FoodCategoryParam = JSON.parse(categoryStr) as FoodCategoryParam;
      this.categoryName = category.name;
      
      // 根据分类名称设置对应的HTML文件名
      if (this.categoryName === '黑龙江美食') {
        this.htmlFileName = 'HLJ_food.html';
      } else if (this.categoryName === '吉林美食') {
        this.htmlFileName = 'JL_food.html';
      } else if (this.categoryName === '辽宁美食') {
        this.htmlFileName = 'LN_food.html';
      }
    }
  }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()

      // WebView显示HTML内容
      Web({ 
        src: $rawfile(this.htmlFileName), 
        controller: this.controller 
      })
      .width('100%')
      .height('100%')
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

      Text(this.categoryName || '美食详情')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
  }
}
