import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import promptAction from '@ohos.promptAction';

// 定义段子接口
export interface Joke {
  id: number;
  title: string;
  content: string;
  dialect: string;
  explanation: string;
  category: string;
  likes: number;
  shares: number;
  isLiked: boolean;
  icon: string;
}

// 定义JSON数据接口
interface JokeData {
  jokes: Joke[];
  categories: string[];
}

@Entry
@Component
export struct JokePage {
  @State jokes: Joke[] = [];
  @State filteredJokes: Joke[] = [];
  @State selectedCategory: string = '全部';
  @State searchText: string = '';
  @State isLoading: boolean = true;
  @State dailyJoke: Joke | null = null;
  @State showJokeList: boolean = false;

  // 初始化数据
  aboutToAppear() {
    this.loadJokeData();
  }

  // 从JSON文件加载数据
  async loadJokeData() {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const rawFileContent = await resourceManager.getRawFileContent('JokeData.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(rawFileContent);
      const data: JokeData = JSON.parse(jsonStr) as JokeData;
      
      this.jokes = data.jokes;
      this.filteredJokes = data.jokes;
      this.isLoading = false;
      this.loadDailyJoke();
    } catch (error) {
      console.error('加载段子数据失败:', error);
      this.isLoading = false;
    }
  }

  // 搜索功能
  onSearchTextChange(value: string) {
    this.searchText = value;
    this.filterJokes();
  }

  // 分类筛选
  onCategorySelect(category: string) {
    this.selectedCategory = category;
    this.filterJokes();
  }

  // 筛选段子
  filterJokes() {
    let filtered = [...this.jokes];

    // 按搜索文本筛选
    if (this.searchText.trim() !== '') {
      const searchLower = this.searchText.toLowerCase();
      filtered = filtered.filter(joke => 
        joke.title.includes(this.searchText) ||
        joke.content.includes(this.searchText) ||
        joke.dialect.includes(this.searchText)
      );
    }

    // 按分类筛选
    if (this.selectedCategory !== '全部') {
      filtered = filtered.filter(joke => joke.category === this.selectedCategory);
    }

    this.filteredJokes = filtered;
  }

  // 切换喜欢状态
  toggleLike(jokeId: number) {
    const joke = this.jokes.find(j => j.id === jokeId);
    if (joke) {
      joke.isLiked = !joke.isLiked;
      joke.likes += joke.isLiked ? 1 : -1;
      this.filterJokes();
    }
  }

  // 分享段子
  shareJoke(joke: Joke) {
    const shareText = `${joke.title}\n\n${joke.content}\n\n${joke.dialect}\n\n${joke.explanation}`;
    promptAction.showToast({ message: `已分享段子: "${joke.title}"` });
    
    // 增加分享数
    joke.shares += 1;
    this.filterJokes();
  }

  // 播放音频
  playAudio(joke: Joke) {
    // TODO: 实现语音播放功能
    promptAction.showToast({ message: `播放段子: "${joke.title}"` });
  }

  // 加载每日段子
  loadDailyJoke() {
    if (this.jokes.length > 0) {
      const randomIndex = Math.floor(Math.random() * this.jokes.length);
      this.dailyJoke = this.jokes[randomIndex];
    }
  }

  // 进入段子列表
  enterJokeList() {
    this.showJokeList = true;
  }

  // 返回主页面
  backToMain() {
    this.showJokeList = false;
  }

  build() {
    Column() {
      if (this.showJokeList) {
        // 段子列表页面
        this.buildJokeListPage()
      } else {
        // 主页面
        this.buildMainPage()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.section_bg'))
  }

  @Builder
  buildMainPage() {
    Scroll() {
      Column() {
        // 老铁逗你乐一乐卡片
        this.buildDailyJokeCard()
        
        // 更多段子按钮
        this.buildMoreJokesButton()
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildJokeListPage() {
    Column() {
      // 顶部标题栏
      this.buildListHeader()
      
      // 搜索栏
      this.buildSearchBar()
      
      // 分类筛选
      this.buildCategoryFilter()
      
      // 段子列表
      this.buildJokeList()
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildDailyJokeCard() {
    if (this.dailyJoke) {
      Column() {
        // 头部标题
        Row() {
          SymbolGlyph($r('sys.symbol.face'))
            .fontColor([$r('app.color.text_primary')])
            .fontSize(20)
            .margin(2)
          Text('老铁逗你乐一乐')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
        .margin({ bottom: 16 })
        .padding(5)
        .border({ width: 2, color: $r('app.color.text_primary') })
        .borderRadius(16)

        // 段子标题
        Text(this.dailyJoke.title)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 10 })

        // 段子内容
        Text(this.dailyJoke.content)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .lineHeight(24)
          .margin({ bottom: 20 })
          .textAlign(TextAlign.Start)

        // 东北话解释
        Column() {
          Text(this.dailyJoke.dialect)
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
            .fontWeight(FontWeight.Medium)
            .margin({ bottom: 8 })
            .textAlign(TextAlign.Start)
          
          Text(this.dailyJoke.explanation)
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
            .lineHeight(20)
            .textAlign(TextAlign.Start)
        }
        .width('100%')
        .padding(12)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(12)
        .margin({ bottom: 30 })

        // 操作按钮
        Row() {
          Button('再乐一个')
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_secondary'))
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            // .borderRadius(50)
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .flexGrow(1)
            .onClick(() => this.loadDailyJoke())

          
          // Button('分享')
          //   .backgroundColor($r('app.color.small_card_bg'))
          //   .fontColor($r('app.color.text_secondary'))
          //   .fontSize(16)
          //   .fontWeight(FontWeight.Medium)
          //   .borderRadius(20)
          //   .margin({ left: 12 })
          //   .padding({ left: 20, right: 20, top: 10, bottom: 10 })
          //   .flexGrow(1)
          //   .onClick(() => this.shareJoke(this.dailyJoke!))
        }
        .width('100%')


      }
      .backgroundColor($r('app.color.card_bg'))
      .padding(18)
      .margin({ bottom: 30 })
      .borderRadius(16)
      .shadow({ radius: 8, color: '#10000000', offsetX: 0, offsetY: 2 })
      .width('100%')
    }
  }

  @Builder
  buildMoreJokesButton() {
    Button('更多段子 →')
      .width('100%')
      .height(50)
      .fontSize(16)
      .fontWeight(FontWeight.Bold)
      .backgroundColor($r('app.color.small_card_bg'))
      .fontColor($r('app.color.text_secondary'))
      .borderRadius(25)
      .border({color : $r('app.color.text_secondary'), width : 2 })
      .onClick(() => this.enterJokeList())
  }

  @Builder
  buildListHeader() {
    Row() {
      Button('←')
        .fontSize(20)
        .fontColor($r('app.color.text_primary'))
        .backgroundColor(Color.Transparent)
        .margin({ right: 12 })
        .onClick(() => this.backToMain())

      Text('段子列表')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)

      Button('随机')
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(25)
        .border({color : $r('app.color.text_secondary'), width : 2 })
        .onClick(() => {
          // 随机打乱段子顺序
          this.filteredJokes = [...this.filteredJokes].sort(() => 0.5 - Math.random());
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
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

      Text('东北段子铺')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)

      Button('随机')
        .fontSize(20)
        .fontColor($r('app.color.text_primary'))
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          // 随机打乱段子顺序
          this.filteredJokes = [...this.filteredJokes].sort(() => 0.5 - Math.random());
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildSearchBar() {
    Row() {
      TextInput({ placeholder: '搜搜有啥乐呵段子...' })
        .fontSize(14)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(20)
        .border({color : $r('app.color.text_secondary'), width : 2 })
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .flexGrow(1)
        .onChange((value: string) => {
          this.onSearchTextChange(value);
        })

      Button('搜索')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .backgroundColor(Color.Transparent)
        .margin({ left: 8 })
    }
    .width('100%')
    .padding(10)
  }

  @Builder
  buildCategoryFilter() {
    Column() {
      Row() {
        ForEach(['全部', '日常生活', '幽默对话', '特色词汇'], (category: string) => {
          Button(category)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(
              this.selectedCategory === category 
                ? $r('app.color.card_bg')
                : $r('app.color.small_card_bg')
            )
            .fontColor(
              this.selectedCategory === category 
                ? $r('app.color.text_primary')
                : $r('app.color.text_secondary')
            )
            .borderRadius(20)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .margin({ right: 12 })
            .onClick(() => {
              this.onCategorySelect(category);
            })
        })
      }
      .padding({ left: 16, right: 16 })
    }
    .margin({ bottom: 10 })
  }

  @Builder
  buildJokeList() {
    if (this.isLoading) {
      Column() {
        Text('加载中...')
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      List() {
        ForEach(this.filteredJokes, (joke: Joke) => {
          ListItem() {
            this.buildJokeCard(joke)
          }
        })
      }
      .width('100%')
      // .flexGrow(1)
      .padding(15)

      // .divider({ strokeWidth: 1, color: '#E0E0E0' })
    }
  }

  @Builder
  buildJokeCard(joke: Joke) {
    Column() {
      //段子头部
      Row() {
        Row() {
          Text(joke.icon)
            .fontSize(20)
            .margin({ right: 8 })
          Text(joke.title)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
        }
        .alignItems(VerticalAlign.Center)

        Text(joke.category)
          .fontSize(12)
          .fontColor($r('app.color.small_card_bg'))
          .backgroundColor($r('app.color.text_secondary'))
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(12)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ bottom: 12 })

      // 段子内容
      Text(joke.content)
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .lineHeight(24)
        .margin({ bottom: 12 })
        .textAlign(TextAlign.Start)

      // 东北话解释
      Column() {
        Text(joke.dialect)
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 8 })
          .textAlign(TextAlign.Start)

        Text(joke.explanation)
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .lineHeight(20)
          .textAlign(TextAlign.Start)
      }
      .width('100%')
      .padding(12)
      .backgroundColor($r('app.color.small_card_bg'))
      .borderRadius(12)
      .margin(15)

    }
    .width('100%')
    .padding(20)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({  right: 16, bottom: 16 })
    // .shadow({ radius: 8, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
}
