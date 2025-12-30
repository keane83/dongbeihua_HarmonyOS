import web_webview from '@ohos.web.webview';
import { MainPage } from  '../pages/MainPage'
import { PkArena } from '../pages/PkArena'
import { formProvider } from '@kit.FormKit';
import { JokePage } from '../pages/JokePage'
import { Culture }  from '../pages/Culture'
import { TextbookPage } from '../pages/TextbookPage'
import { MyProfile } from '../pages/MyProfile'
import { DongPinPage } from '../pages/DongPinPage'

@Entry
@Component
struct Index {
  // 犬种页面
  controller: web_webview.WebviewController = new web_webview.WebviewController(); // 创建控制器
  webcontroller: web_webview.WebviewController = new web_webview.WebviewController(); // 创建控制器
  private tabController: TabsController = new TabsController()
  @State currentIndex: number = 0
  @State fontColor: string = '#E66E2203'
  @State selectedFontColor: string = 'rgba(10, 30, 255, 1)'


  private tabData: TabItem[] = [
    { name: "首页", icon: $r('sys.symbol.house_fill'), htmlPath: "home.html" },
    { name: "东拼", icon: $r('sys.symbol.picture_on_square'), htmlPath: "dongpin.html" },
    { name: "挑战", icon: $r('sys.symbol.bolt_fill'), htmlPath: "testYourDog.html" },
    { name: "文化", icon: $r('sys.symbol.matebook_fill'), htmlPath: "dogAgeTest.html" },
    { name: "段子", icon: $r('sys.symbol.face_smiling_fill'), htmlPath: "dogAgeTest.html" },
    { name: "教科书", icon: $r('sys.symbol.ebook'), htmlPath: "textbook.html" },
    { name: "我的", icon: $r('sys.symbol.person_fill'), htmlPath: "profile.html" }
  ];


  @Builder TabBuilder(index: number) {
    Column({space:3}) {

      SymbolGlyph(this.tabData[index].icon)
        .fontColor(this.currentIndex === index ? [this.selectedFontColor] : [this.fontColor])
        .fontSize(16)
      Text(this.tabData[index].name)
        .fontColor(this.currentIndex === index ? this.selectedFontColor : this.fontColor)
        .fontSize(16)
    }.width('100%')
    .padding({top:10})
  }



  build() {
    Column() {
      Tabs({ barPosition: BarPosition.End, index: this.currentIndex ,controller: this.tabController }) {
        TabContent() {
         MainPage()
        }
        .tabBar(this.TabBuilder(0))

        TabContent() {
          DongPinPage()
            .expandSafeArea()
        }
        .tabBar(this.TabBuilder(1))
        .expandSafeArea()

        TabContent() {
          PkArena()
        }
        .tabBar(this.TabBuilder(2))

        // TabContent() {
        //   Culture()
        // }
        // .tabBar(this.TabBuilder(3))

        TabContent() {
          JokePage()
          // Web({ src : $rawfile('jokeData.html'), controller: this.webcontroller })
        }
        .tabBar(this.TabBuilder(4))

        TabContent() {
          TextbookPage()
        }
        .tabBar(this.TabBuilder(5))

        TabContent() {
          MyProfile()
        }
        .tabBar(this.TabBuilder(6))

      }
      .vertical(false)
      .scrollable(true)
      .barMode(BarMode.Fixed)
      .barWidth("100%")
      .barHeight(50)
      // .animationDuration(400)
      .animationMode(AnimationMode.NO_ANIMATION)
      // .onTabBarClick((index: number) => {
      //   if (this.currentIndex == index) {
      //     if (index == 0){
      //       this.controller.loadUrl($rawfile('mainPage.html'))
      //     }
      //     else
      //     {
      //       this.webcontroller.loadUrl($rawfile('Breedingknowledge.html'))
      //     }
      //
      //   }
      // })
      .onChange((index: number) => {
        this.currentIndex = index
        console.info(index.toString())
      })
      .width('100%')
      .expandSafeArea()
      .backgroundColor('#FFECD2B7');
    }
    .width('100%')
    .height('100%')
    .expandSafeArea()
  }
}

// 使用类型别名 (Type Alias)
interface TabItem {
  name: string;
  icon: Resource; // 使用Resource类型
  htmlPath: string;
}