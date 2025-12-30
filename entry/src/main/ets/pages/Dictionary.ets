import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import promptAction from '@ohos.promptAction';

// 定义东北话词汇接口
interface DialectWord {
  word: string;
  pinyin: string;
  meaning: string;
  example: string;
}

// 定义JSON数据接口
interface DialectData {
  dialect: string;
  source: string;
  total_words: number;
  words: DialectWord[];
}

@Entry
@Component
export struct Dictionary {
  @State searchText: string = '';
  @State selectedLetter: string = '全部';
  @State dialectWords: DialectWord[] = [];
  @State filteredWords: DialectWord[] = [];
  @State isLoading: boolean = true;


  // 初始化数据
  aboutToAppear() {
    this.loadDialectData();
  }

  // 从JSON文件加载数据
  async loadDialectData() {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const rawFileContent = await resourceManager.getRawFileContent('DBHdata.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(rawFileContent);
      const data: DialectData = JSON.parse(jsonStr) as DialectData;
      
      this.dialectWords = data.words;
      this.filteredWords = data.words;
      this.isLoading = false;
    } catch (error) {
      console.error('加载数据失败:', error);
      this.isLoading = false;
    }
  }

  // 搜索功能
  onSearchTextChange(value: string) {
    this.searchText = value;
    this.filterWords();
  }



  // 筛选词汇
  filterWords() {
    let filtered = [...this.dialectWords];

    // 按搜索文本筛选
    if (this.searchText.trim() !== '') {
      const searchLower = this.searchText.toLowerCase();
      filtered = filtered.filter(word => 
        word.word.includes(this.searchText) ||
        word.pinyin.toLowerCase().includes(searchLower) ||
        word.meaning.includes(this.searchText)
      );
    }

    // 按字母筛选
    if (this.selectedLetter !== '全部') {
      filtered = filtered.filter(word => 
        word.pinyin.toLowerCase().startsWith(this.selectedLetter.toLowerCase())
      );
    }

    this.filteredWords = filtered;
  }

  // 播放发音
  // playPronunciation(word: string) {
  //   // 显示提示信息
  //   promptAction.showToast({
  //     message: `${word} 的发音功能`,
  //     duration: 1000
  //   });
  //   console.log(`用户想要播放: ${word}`);
  //   // 注意：实际语音播放需要配置TTS服务
  //   // 这里暂时显示提示信息
  // }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()

      Column(){
        // 搜索栏
        this.buildSearchBar()

        // 词汇列表
        this.buildWordList()

      }
      .padding(16)

    }

    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  @Builder
  buildHeader() {
    Row() {
      // 左侧菜单按钮
      Button('←')
        .fontSize(20)
        .fontColor($r('app.color.text_primary'))
        .backgroundColor(Color.Transparent)
        .margin({ right: 12 })
        .onClick(() => {
          // 返回
          router.back()
        })

      Text('东北话字典')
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

  @Builder
  buildSearchBar() {
    Row() {
      TextInput({ placeholder: '搜索东北话词汇...' })
        .fontSize(16)
        .backgroundColor('#F5F5F5')
        .borderRadius(20)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .flexGrow(1)
        .onChange((value: string) => {
          this.onSearchTextChange(value);
        })

    }
    .width('100%')
  }



  @Builder
  buildWordList() {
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
        ForEach(this.filteredWords, (word: DialectWord, index: number) => {
          ListItem() {
            this.buildWordItem(word)
          }
        })
      }
      .width('100%')
      // .flexGrow(1)
      .divider({ strokeWidth: 1, color: '#fff8f2f2' })
      .margin({bottom:50 })

      Blank().layoutWeight(0.5)
        .height(500)
        .margin({top:100,bottom:200 })
    }
  }

  @Builder
  buildWordItem(word: DialectWord) {
    Row() {
      Column() {
        // 东北话词汇
        Text(word.word)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
          .margin({ bottom: 4 })
          .textAlign(TextAlign.Start)

        // 拼音
        Text(word.pinyin)
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .margin({ bottom: 4 })
          .textAlign(TextAlign.Start)

        // 释义
        Text(word.meaning)
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .textAlign(TextAlign.Start)
      }
      .alignItems(HorizontalAlign.Start)
      .flexGrow(1)


    }
    .width('100%')
    .padding(20)
    .backgroundColor($r('app.color.small_card_bg'))
    .border({color : $r('app.color.text_secondary') , width :2})
    .margin({ top:10, bottom:15 })
    .borderRadius(16)
  }
}
