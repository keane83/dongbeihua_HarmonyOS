import router from '@ohos.router';


// 定义文化内容接口
interface CultureItem {
  id: string;
  title: string;
  description: string;
  category: string;
  icon: string;
  likes: number;
  views: number;
  shares: number;
  background: string;
  tag?: string;
}

// 定义时间轴事件接口
interface TimelineEvent {
  id: string;
  title: string;
  date: string;
  description: string;
  icon: string;
}

@Entry
@Component
export struct Culture {
  @State selectedCategory: string = '全部';
  @State cultureItems: CultureItem[] = [];
  @State timelineEvents: TimelineEvent[] = [];
  @State dailyDialect: string = '';


  // 文化分类
  private categories = ['全部', '饮食文化', '民俗活动', '艺术表演', '节庆活动'];

  // 初始化数据
  aboutToAppear() {
    this.initCultureData();
  }

  // 初始化文化数据
  initCultureData() {
    this.cultureItems = [
      {
        id: '1',
        title: '东北大秧歌',
        description: '东北大秧歌是流行于中国东北地区的传统舞蹈,节奏明快,动作夸张,体现了东北人豪爽开朗的性格特点。',
        category: '民俗活动',
        icon: '👥',
        likes: 1200,
        views: 5600,
        shares: 328,
        background: 'linear-gradient(135deg, #2D5016 0%, #4A7C59 100%)',
        tag: '民俗活动'
      },
      {
        id: '2',
        title: '东北酸菜文化',
        description: '酸菜是东北饮食文化的代表之一,通过独特的腌制工艺制成,酸菜炖粉条、酸菜饺子等都是东北经典菜肴。',
        category: '饮食文化',
        icon: '🍽️',
        likes: 2400,
        views: 8900,
        shares: 567,
        background: 'linear-gradient(135deg, #FF8C42 0%, #FF6B35 100%)',
        tag: '饮食文化'
      },
      {
        id: '3',
        title: '锅包肉制作工艺',
        description: '锅包肉是东北传统名菜,选用猪里脊肉,经过腌制、挂糊、炸制等工序,外酥内嫩,酸甜可口。',
        category: '饮食文化',
        icon: '🥩',
        likes: 1800,
        views: 7200,
        shares: 456,
        background: 'linear-gradient(135deg, #FF6B6B 0%, #FF8E53 100%)',
        tag: '饮食文化'
      },
    ];
  }



  // 筛选文化内容
  getFilteredItems(): CultureItem[] {
    if (this.selectedCategory === '全部') {
      return this.cultureItems;
    }
    return this.cultureItems.filter(item => item.category === this.selectedCategory);
  }

  build() {
    Scroll() {
      Column() {
        Column(){
          // 顶部标题
          this.buildHeader()

          // 东北文化精髓
          this.buildEssenceSection()
        }
        .backgroundColor($r('app.color.card_bg'))
        .borderRadius(16)
        .padding(16)

      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
    .expandSafeArea()

  }

  @Builder
  buildHeader() {
    Column() {
      Row() {
        Text('东北文化精髓')
          .fontSize(25)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .margin({ top : 24 ,bottom: 24 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildEssenceSection() {
    Column() {
      this.buildEssenceCard($r('sys.symbol.fork_knife'), '饮食文化', '')
      Grid() {
        // GridItem(){ this.buildEssenceCard($r('sys.symbol.fork_knife'), '饮食文化', '')}
        GridItem(){ this.buildEssenceCard($r('sys.symbol.camp'), '二人转艺术', '地方戏曲,幽默诙谐,贴近生活')}
        GridItem(){ this.buildEssenceCard($r('sys.symbol.calendar_18'), '冰雪文化', '冰雕、雪雕、冰雪节等特色活动')}
        GridItem(){ this.buildEssenceCard($r('sys.symbol.fork_knife'), '地理风貌', '山环水绕，平原居中，优美辽阔')}
        GridItem(){ this.buildEssenceCard($r('sys.symbol.fork_knife'), '旅游景点', '自然风光，历史文化，风土人情')}


      }
      .columnsTemplate('1fr 1fr')
      // .rowsTemplate('1fr 1fr 1fr')
      .columnsGap(16)

    }
    .width('100%')
    .margin({ bottom: 32 })
    .padding({ left : 18, right : 18 })
  }


  @Builder
  buildEssenceCard(icon: Resource, title: string, description: string) {

    Column() {
      SymbolGlyph(icon)
        .fontSize(24)
        .margin({ bottom: 8 })
        .fontColor([$r('app.color.text_secondary')])
      
      Column() {
        Text(title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
          .margin({ bottom: 4 })
        Text(description)
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .lineHeight(20)
      }

      .alignItems(HorizontalAlign.Center)
      .flexGrow(1)

    }
    .width(120)
    .width(130)
    .padding(16)
    .backgroundColor($r('app.color.small_card_bg'))
    .borderRadius(60)
    .margin({ bottom: 12 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
    .onClick(() => {
      // 饮食文化跳转到美食页面
      if (title === '饮食文化') {
        router.pushUrl({ url: 'pages/Foods' });
      }else if(title === '冰雪文化'){
        router.pushUrl({ url: 'pages/IceSnow' });
      }else if(title === '二人转艺术'){
        router.pushUrl({ url: 'pages/TwoArtPage' });
      }else if(title === '地理风貌'){
        router.pushUrl({ url: 'pages/Geography' });
      }else
      {
        router.pushUrl({ url: 'pages/TouristPage' });
      }
    })
  }




}