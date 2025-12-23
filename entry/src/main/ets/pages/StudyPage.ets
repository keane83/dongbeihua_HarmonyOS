import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import promptAction from '@ohos.promptAction';

interface DialectWord {
  word: string;
  pinyin: string;
  meaning: string;
  example: string;
}

interface DialectData {
  dialect?: string;
  source?: string;
  total_words?: number;
  words: DialectWord[];
}

@Entry
@Component
export struct StudyPage {
  @State words: DialectWord[] = [];
  @State sessionWords: DialectWord[] = [];
  @State currentIndex: number = 0;
  @State isLoading: boolean = true;
  @State currentWord: DialectWord | null = null;

  aboutToAppear() {
    this.loadWords();
  }

  async loadWords() {
    try {
      const context = getContext(this) as Context;
      if (!context) {
        console.error('无法获取Context');
        this.isLoading = false;
        promptAction.showToast({ message: '加载词汇失败：无法获取上下文' });
        return;
      }
      
      const resourceManager = context.resourceManager;
      if (!resourceManager) {
        console.error('无法获取ResourceManager');
        this.isLoading = false;
        promptAction.showToast({ message: '加载词汇失败：无法获取资源管理器' });
        return;
      }
      
      const raw = await resourceManager.getRawFileContent('DBHdata.json');
      if (!raw) {
        console.error('读取文件内容为空');
        this.isLoading = false;
        promptAction.showToast({ message: '加载词汇失败：文件内容为空' });
        return;
      }
      
      const jsonStr = new util.TextDecoder('utf-8').decode(raw);
      const data = JSON.parse(jsonStr) as DialectData;
      
      if (!data || !data.words || !Array.isArray(data.words)) {
        console.error('数据格式错误:', data);
        this.isLoading = false;
        promptAction.showToast({ message: '加载词汇失败：数据格式错误' });
        return;
      }
      
      this.words = data.words;
      console.log(`成功加载 ${this.words.length} 个词汇`);
      this.startNewSession();
      this.isLoading = false;
    } catch (err) {
      console.error('加载词汇数据失败:', err);
      this.isLoading = false;
      promptAction.showToast({ message: '加载词汇失败，请稍后重试' });
    }
  }

  startNewSession() {
    if (this.words.length === 0) {
      console.warn('startNewSession: words数组为空');
      this.sessionWords = [];
      this.currentIndex = 0;
      this.currentWord = null;
      return;
    }

    const pool: DialectWord[] = [...this.words];
    // 简单洗牌
    for (let i = pool.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const temp = pool[i];
      pool[i] = pool[j];
      pool[j] = temp;
    }

    const count: number = Math.min(10, pool.length);
    this.sessionWords = pool.slice(0, count);
    this.currentIndex = 0;
    if (this.sessionWords.length > 0) {
      this.currentWord = this.sessionWords[0];
    } else {
      this.currentWord = null;
    }
    console.log(`startNewSession: 生成了 ${this.sessionWords.length} 个学习词汇`);
  }

  nextWord() {
    if (this.currentIndex < this.sessionWords.length - 1) {
      this.currentIndex += 1;
      if (this.currentIndex >= 0 && this.currentIndex < this.sessionWords.length) {
        this.currentWord = this.sessionWords[this.currentIndex];
      }
    } else {
      promptAction.showToast({ message: '本轮10个词已经学完啦，可以再来一轮~' });
    }
  }

  prevWord() {
    if (this.currentIndex > 0) {
      this.currentIndex -= 1;
      if (this.currentIndex >= 0 && this.currentIndex < this.sessionWords.length) {
        this.currentWord = this.sessionWords[this.currentIndex];
      }
    }
  }

  build() {
    Column() {
      this.buildHeader()

      if (this.isLoading) {
        Column() {
          Text('正在加载词汇...')
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (!this.currentWord) {
        Column() {
          Text('暂无可学习的词汇')
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 8 })

          Text(`词汇总数: ${this.words.length}, 本轮词汇: ${this.sessionWords.length}`)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 16 })

          Button('重新加载')
            .margin({ top: 16 })
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_primary'))
            .borderRadius(20)
            .padding({ left: 20, right: 20, top: 8, bottom: 8 })
            .onClick(() => {
              this.isLoading = true;
              this.loadWords();
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 学习内容
        Column() {
          // 进度条信息
          Text(`本轮学习：第 ${this.currentIndex + 1} / ${this.sessionWords.length} 个词`)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 12 })

          // 词语卡片
          this.buildWordCard()

          // 上一/下一 个
          Row() {
            Button('上一词')
              .backgroundColor($r('app.color.small_card_bg'))
              .fontColor($r('app.color.text_secondary'))
              .borderRadius(20)
              .padding({ left: 20, right: 20, top: 10, bottom: 10 })
              .enabled(this.currentIndex > 0)
              .onClick(() => this.prevWord())

            Button(this.currentIndex === this.sessionWords.length - 1 ? '再来一轮' : '下一词')
              .backgroundColor($r('app.color.bright_green'))
              .fontColor('#FFFFFF')
              .borderRadius(20)
              .padding({ left: 20, right: 20, top: 10, bottom: 10 })
              .margin({ left: 12 })
              .onClick(() => {
                if (this.currentIndex === this.sessionWords.length - 1) {
                  this.startNewSession();
                } else {
                  this.nextWord();
                }
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 20 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 16 })
        .flexGrow(1)
      }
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

      Text('词汇学习')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildWordCard() {
    Column() {
      if (this.currentWord) {
        Text(this.currentWord.word)
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 8 })

        Text(this.currentWord.pinyin)
          .fontSize(18)
          .fontColor($r('app.color.text_secondary'))
          .margin({ bottom: 12 })

        Text(this.currentWord.meaning)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .lineHeight(22)
          .margin({ bottom: 12 })

        if (this.currentWord.example && this.currentWord.example.length > 0) {
          Column() {
            Text('例句')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_secondary'))
              .margin({ bottom: 4 })

            Text(this.currentWord.example)
              .fontSize(15)
              .fontColor($r('app.color.text_secondary'))
              .lineHeight(22)
          }
          .width('100%')
          .padding(10)
          .backgroundColor($r('app.color.small_card_bg'))
          .borderRadius(12)
        }
      }
    }
    .width('100%')
    .padding(20)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .shadow({ radius: 6, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
}


