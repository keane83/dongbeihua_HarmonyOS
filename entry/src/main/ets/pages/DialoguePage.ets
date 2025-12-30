import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import promptAction from '@ohos.promptAction';

// 定义对话接口
interface Dialogue {
  id: number;
  title: string;
  speaker: string;
  dialect: string;
  translation: string;
  keyWords: KeyWord[];
  question: Question;
}

// 定义关键词接口
interface KeyWord {
  word: string;
  definition: string;
}

// 定义问题接口
interface Question {
  question: string;
  options: string[];
  correct: number;
  explanation: string;
}

// 定义JSON数据接口
interface DialogueData {
  dialogues: Dialogue[];
  total_count: number;
}

@Entry
@Component
export struct DialoguePage {
  @State dialogues: Dialogue[] = [];
  @State currentDialogue: Dialogue | null = null;
  @State selectedAnswer: number = -1;
  @State showResult: boolean = false;
  @State isLoading: boolean = true;

  // 初始化数据
  aboutToAppear() {
    this.loadDialogueData();
  }

  // 加载对话数据
  async loadDialogueData() {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const rawFileContent = await resourceManager.getRawFileContent('DialogueData.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(rawFileContent);
      const data: DialogueData = JSON.parse(jsonStr) as DialogueData;
      
      this.dialogues = data.dialogues;
      this.isLoading = false;
      this.loadRandomDialogue();
    } catch (error) {
      console.error('加载对话数据失败:', error);
      this.isLoading = false;
    }
  }

  // 加载随机对话
  loadRandomDialogue() {
    if (this.dialogues.length > 0) {
      const randomIndex = Math.floor(Math.random() * this.dialogues.length);
      this.currentDialogue = this.dialogues[randomIndex];
      this.selectedAnswer = -1;
      this.showResult = false;
    }
  }

  // 选择答案
  selectAnswer(index: number) {
    if (this.showResult) return;
    
    this.selectedAnswer = index;
    this.showResult = true;
    
    if (index === this.currentDialogue?.question.correct) {
      promptAction.showToast({ message: '答对了！' });
    } else {
      promptAction.showToast({ message: '答错了，再想想吧！' });
    }
  }

  // 重新开始
  restart() {
    this.selectedAnswer = -1;
    this.showResult = false;
  }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()

      Scroll(){
        if (this.isLoading) {
          this.buildLoadingScreen()
        } else if (this.currentDialogue) {
          this.buildDialogueContent()
        }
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

      Text('场景对话')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)

      // 换场景按钮
      Button('换一个场景')
        // .width('100%')
        .height(40)
        .fontSize(15)
        .backgroundColor(Color.Transparent)
        .fontColor('app.color.text_primary')
        .border({color : $r('app.color.text_primary'), width :2})
        .borderRadius(20)
        .onClick(() => {
          this.loadRandomDialogue();
          this.restart();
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
  buildLoadingScreen() {
    Column() {
      Text('加载对话中...')
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .height(200)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildDialogueContent() {
    Column() {
      Column() {
        // 场景对话卡片
        this.buildDialogueCard()
        
        // 重点词汇卡片
        this.buildKeyWordsCard()
        
        // 测试卡片
        this.buildTestCard()
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.small_card_bg'))

      Blank().height(100)

    }
    .width('100%')

  }

  @Builder
  buildDialogueCard() {
    Column() {
      // 标题
      Row() {
        Circle()
          .width(20)
          .height(20)
          .fill($r('app.color.text_primary'))
          .margin({ right: 8 })
        
        Text(this.currentDialogue?.title || '场景对话')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .margin({ bottom: 10 })

      // 对话内容
      Column() {

        Column() {
          Text(this.currentDialogue?.dialect || '')
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
            .lineHeight(24)
            .margin({ bottom: 8 })
        }
        .width('100%')
        .padding(8)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(8)
        .margin({ bottom: 8 })

        // 普通话翻译
        Column() {
          Text(this.currentDialogue?.translation || '')
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .lineHeight(20)
        }
        .width('100%')
        .padding(8)
        .border({color : $r('app.color.text_primary'), width : 2})
        .borderRadius(8)
      }
      .width('100%')
      .padding(8)
      .borderRadius(12)
      .margin({ bottom: 10 })
    }
    .width('100%')
    .border({color : $r('app.color.text_secondary'), width : 2})
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .padding(8)
    .margin({ bottom: 30 })
  }

  @Builder
  buildKeyWordsCard() {
    Column() {
      // 标题
      Row() {
        Circle()
          .width(20)
          .height(20)
          .fill($r('app.color.text_secondary'))
          .margin({ right: 8 })
        
        Text('重点词汇')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 词汇列表
      Column() {
        ForEach(this.currentDialogue?.keyWords || [], (keyWord: KeyWord, index: number) => {
          Row() {
            Column() {
              Text(keyWord.word)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .margin({ bottom: 4 })
              
              Text(keyWord.definition)
                .fontSize(14)
                .fontColor($r('app.color.text_primary'))
                .lineHeight(18)
            }
            .flexGrow(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(8)
          .backgroundColor($r('app.color.card_bg'))
          .borderRadius(8)
          .margin({ bottom: index < (this.currentDialogue?.keyWords.length || 0) - 1 ? 8 : 0 })
        })
      }
      .width('100%')
    }
    .width('100%')
    // .backgroundColor($r('app.color.small_card_bg'))
    .border({color : $r('app.color.text_secondary'), width : 2})
    .borderRadius(16)
    .padding(8)
    .borderRadius(12)
    .margin({ bottom: 30 })
  }

  @Builder
  buildTestCard() {
    Column() {
      // 标题
      Row() {
        Circle()
          .width(20)
          .height(20)
          .fill($r('app.color.text_secondary'))
          .margin({ right: 8 })
        
        Text('测测你学得咋样')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 问题内容
      Column() {
        Text(this.currentDialogue?.question.question || '')
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .lineHeight(22)
          .margin({ bottom: 16 })

        // 选项
        Column() {
          ForEach(this.currentDialogue?.question.options || [], (option: string, index: number) => {
            Button(option)
              .width('100%')
              .height(48)
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
              .backgroundColor(
                this.selectedAnswer === index
                  ? (this.showResult && index === this.currentDialogue?.question.correct
                      ? $r('app.color.bright_green')
                      : this.showResult && this.selectedAnswer === index
                        ? $r('app.color.warm_coral')
                        : $r('app.color.small_card_bg'))
                  : $r('app.color.small_card_bg')
              )
              .borderRadius(24)
              .margin({ bottom: 8 })
              .onClick(() => this.selectAnswer(index))
          })
        }
        .width('100%')

      }
      .width('100%')
      .padding(8)
      .backgroundColor($r('app.color.card_bg'))
      .borderRadius(12)
    }
    .width('100%')
    .padding(8)
    // .backgroundColor($r('app.color.small_card_bg'))
    .border({color : $r('app.color.text_secondary'), width : 2})
    .borderRadius(16)
    // .padding(10)
    .borderRadius(12)
    .margin({ bottom: 30 })
  }

}
