import router from '@ohos.router';
import { util } from '@kit.ArkTS';

// 定义题目接口
interface Question {
  question: string;
  options: string[];
  correct: number;
  explanation: string;
}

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
export struct PkArena {
  @State currentQuestion: number = 0;
  @State score: number = 0;
  // 去掉计时功能
  @State timeLeft: number = 0;
  @State isGameStarted: boolean = false;
  @State isGameEnded: boolean = false;
  @State selectedAnswer: number = -1;
  @State showResult: boolean = false;
  @State timer: number = 0;
  @State questions: Question[] = [];
  @State isLoading: boolean = true;
  @State progress: number = 0;

  // 从JSON文件加载数据并生成题目
  async loadQuestions() {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const rawFileContent = await resourceManager.getRawFileContent('DBHdata.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(rawFileContent);
      const data: DialectData = JSON.parse(jsonStr) as DialectData;
      
      // 从数据中随机选择10个词汇生成题目
      const selectedWords = this.getRandomWords(data.words, 10);
      this.questions = this.generateQuestions(selectedWords);
      this.isLoading = false;
    } catch (error) {
      console.error('加载数据失败:', error);
      this.isLoading = false;
    }
  }

  // 随机选择词汇
  getRandomWords(words: DialectWord[], count: number): DialectWord[] {
    const shuffled = [...words].sort(() => 0.5 - Math.random());
    return shuffled.slice(0, count);
  }

  // 生成题目
  generateQuestions(words: DialectWord[]): Question[] {
    return words.map((word, index) => {
      // 生成错误选项（从其他词汇中随机选择）
      const wrongOptions = words
        .filter((_, i) => i !== index)
        .sort(() => 0.5 - Math.random())
        .slice(0, 3)
        .map(w => w.meaning);
      
      // 添加正确答案
      const options = [...wrongOptions, word.meaning].sort(() => 0.5 - Math.random());
      const correctIndex = options.indexOf(word.meaning);
      
      return {
        question: `"${word.word}" 的意思是？`,
        options: options,
        correct: correctIndex,
        explanation: `${word.word}（${word.pinyin}）的意思是"${word.meaning}"。例句：${word.example}`
      } as Question;
    });
  }

  // 开始游戏
  startGame() {
    this.isGameStarted = true;
    this.isGameEnded = false;
    this.currentQuestion = 0;
    this.score = 0;
    this.timeLeft = 0;
    this.progress = 0;
  }

  // 删除计时器逻辑（保留空实现以兼容调用）
  startTimer() {}
  stopTimer() {}

  // 选择答案
  selectAnswer(index: number) {
    if (this.showResult) return;
    
    this.selectedAnswer = index;
    this.showResult = true;
    
    if (index === this.questions[this.currentQuestion].correct) {
      this.score += 10;
    }
  }

  // 下一题
  nextQuestion() {
    this.showResult = false;
    this.selectedAnswer = -1;
    this.progress = ((this.currentQuestion + 1) / this.questions.length) * 100;
    
    if (this.currentQuestion < this.questions.length - 1) {
      this.currentQuestion++;
      this.timeLeft = 0;
    } else {
      this.endGame();
    }
  }

  // 上一题
  prevQuestion() {
    if (this.currentQuestion > 0) {
      this.currentQuestion--;
      this.showResult = false;
      this.selectedAnswer = -1;
      this.progress = (this.currentQuestion / this.questions.length) * 100;
    }
  }

  // 结束游戏
  endGame() {
    this.stopTimer();
    this.isGameEnded = true;
    this.isGameStarted = false;
    this.progress = 100;
  }

  // 重新开始
  restartGame() {
    this.isGameStarted = false;
    this.isGameEnded = false;
    this.currentQuestion = 0;
    this.score = 0;
    this.timeLeft = 30;
    this.selectedAnswer = -1;
    this.showResult = false;
    this.progress = 0;
    this.stopTimer();
  }

  aboutToAppear() {
    this.loadQuestions();
  }

  build() {
    Column() {
      if (this.isLoading) {
        this.loadingScreen()
      } else if (!this.isGameStarted && !this.isGameEnded) {
        // 开始界面 - 参考图片样式
        this.startScreen()
      } else if (this.isGameStarted && !this.isGameEnded) {
        // 游戏界面
        this.gameScreen()
      } else if (this.isGameEnded) {
        // 结束界面
        this.endScreen()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.section_bg'))
    .expandSafeArea()
  }

  @Builder
  loadingScreen() {
    Column() {
      Text('加载中...')
        .fontSize(18)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  startScreen() {
    Column() {
      // 主卡片容器
      Column() {
        // 大脑图标
        Column() {
          SymbolGlyph($r('sys.symbol.square_and_pencil_fill'))
            .fontSize(60)
            .fontColor([$r('app.color.text_primary')])
        }
        .margin({ bottom: 20 })

        // 标题
        Text('东北话水平测试')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 12 })

        // 描述
        Text('测试你对东北话的理解程度,挑战你的东北话知识,看看你能得多少分!')
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .textAlign(TextAlign.Center)
          .lineHeight(20)
          .margin({ bottom: 32 })

        // 统计信息
        Row() {
          // 题目数量
          Column() {
            Text('10')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 4 })
            Text('题目数量')
              .fontSize(12)
              .fontColor($r('app.color.text_primary'))
          }
          .flexGrow(1)
          .alignItems(HorizontalAlign.Center)

          // 满分
          Column() {
            Text('100')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 4 })
            Text('满分')
              .fontSize(12)
              .fontColor($r('app.color.text_primary'))
          }
          .flexGrow(1)
          .alignItems(HorizontalAlign.Center)

          // 难度
          Column() {
            Text('中级')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 4 })
            Text('难度')
              .fontSize(12)
              .fontColor($r('app.color.text_primary'))
          }
          .flexGrow(1)
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .margin({ bottom: 24 })

        // 进度条
        Column() {
          Row() {
            Text('完成进度')
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
            Text(`${this.progress}%`)
              .fontSize(14)
              .fontColor($r('app.color.text_secondary'))
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .margin({ bottom: 8 })

          Progress({ value: this.progress })
            .width('100%')
            .height(8)
            .color($r('app.color.text_primary'))
            .backgroundColor($r('app.color.text_primary'))
        }
        .width('100%')
        .margin({ bottom: 32 })

        // 开始挑战按钮
        Button() {
          Row() {
            // Text('▶')
            //   .fontSize(16)
            //   .fontColor($r('app.color.text_primary'))
            //   .margin({ right: 8 })
            Text('开始挑战')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_secondary'))
          }
        }
        .width('100%')
        .height(50)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(25)
        .onClick(() => this.startGame())
      }
      .backgroundColor($r('app.color.CultureCard_bg'))
      .padding(32)
      .borderRadius(20)
      .margin({ left: 20, right: 20 })
      .shadow({ radius: 12, color: '#20000000', offsetX: 0, offsetY: 4 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  gameScreen() {
    Column() {
      // 顶部信息栏
      Row() {
        Text(`题目 ${this.currentQuestion + 1}/10`)
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
          .fontWeight(FontWeight.Medium)
        Text(`得分: ${this.score}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ bottom: 32 })

      // 题目
      Text(this.questions[this.currentQuestion].question)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
        .lineHeight(28)
        .margin({ bottom: 32 })

      // 选项
      Column() {
        ForEach(this.questions[this.currentQuestion].options, (option: string, index: number) => {
          Button(option)
            .width('100%')
            .height(56)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(
              this.showResult 
                ? (index === this.questions[this.currentQuestion].correct 
                    ? $r('app.color.bg_third')
                    : (index === this.selectedAnswer ? $r('app.color.bg_forth') : $r('app.color.card_bg')))
                : $r('app.color.card_bg')
            )
            .fontColor($r('app.color.text_primary'))
            .borderColor(
              this.showResult
                ? (index === this.questions[this.currentQuestion].correct
                    ? $r('app.color.bright_green')
                    : (index === this.selectedAnswer ? $r('app.color.brand_red') : $r('app.color.text_secondary')))
                : $r('app.color.text_secondary')
            )
            .borderWidth(2)
            .borderRadius(12)
            .margin({ bottom: 16 })
            .onClick(() => this.selectAnswer(index))
        })
      }
      .width('100%')
      .margin({ bottom: 24 })

      // 错误提示（显示结果时且答错）
      if (this.showResult && this.selectedAnswer !== this.questions[this.currentQuestion].correct) {
        Row() {
          Text('✗')
            .fontSize(20)
            .fontColor($r('app.color.brand_red'))
            .margin({ right: 8 })
          Text('回答错误!')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.brand_red'))
        }
        .backgroundColor($r('app.color.small_card_bg'))
        .padding(16)
        .borderRadius(12)
        .border({color : $r('app.color.text_secondary'), width : 2})
        .margin({ bottom: 32 })
        .width('100%')
        .justifyContent(FlexAlign.Center)
      }

      // 底部操作按钮
      Row() {
        Button('← 上一题')
          .backgroundColor($r('app.color.small_card_bg'))
          .fontColor($r('app.color.text_secondary'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .borderRadius(25)
          .borderColor($r('app.color.text_secondary'))
          .borderWidth(2)
          .padding({ left: 24, right: 24, top: 12, bottom: 12 })
          .onClick(() => this.prevQuestion())

        Button('→ 下一题')
          .backgroundColor($r('app.color.small_card_bg'))
          .fontColor($r('app.color.text_secondary'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .borderRadius(25)
          .borderColor($r('app.color.text_secondary'))
          .borderWidth(2)
          .margin({ left: 16 })
          .padding({ left: 24, right: 24, top: 12, bottom: 12 })
          .onClick(() => this.nextQuestion())
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .height('100%')
    .padding(20)
    .backgroundColor($r('app.color.small_card_bg'))
  }

  @Builder
  endScreen() {
    Column() {
      Column() {
        Text(' 测试完成！')
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .border({width : {bottom :2 } , color : $r('app.color.text_primary')} )
          .margin({ bottom: 16 })

        Text(`最终得分: ${this.score}`)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 32 })

        // 评级
        Column() {
          if (this.score >= 80) {
            Text('🏆 东北话大师')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_secondary'))
              .margin({ bottom: 8 })
            Text('杠杠滴！你已经是东北话专家了！')
              .fontSize(20)
              .fontColor($r('app.color.text_secondary'))
          } else if (this.score >= 60) {
            Text('👍 东北话达人')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_secondary'))
              .margin({ bottom: 8 })
            Text('不错不错，继续加油！')
              .fontSize(20)
              .fontColor($r('app.color.text_secondary'))
          } else {
            Text('💪 继续努力')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_secondary'))
              .margin({ bottom: 8 })
            Text('多练习，你也能成为东北话高手！')
              .fontSize(20)
              .fontColor($r('app.color.text_secondary'))
          }
        }
        .backgroundColor($r('app.color.small_card_bg'))
        .padding(20)
        .borderRadius(16)
        .margin({ bottom: 32 })
        .width('100%')

        Row() {
          Button('再来一次')
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_secondary'))
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .borderRadius(25)
            .padding({
              left: 24,
              right: 24,
              top: 12,
              bottom: 12
            })
            .onClick(() => this.restartGame())

          Button('返回')
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_secondary'))
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            // .borderColor($r('app.color.text_secondary'))
            // .borderWidth(1)
            .borderRadius(25)
            .margin({ left: 16 })
            .padding({
              left: 24,
              right: 24,
              top: 12,
              bottom: 12
            })
            .onClick(() => this.restartGame())
        }
      }
      .backgroundColor($r('app.color.CultureCard_bg'))
      .padding(32)
      .borderRadius(20)
      .margin({ left: 20, right: 20 })
      .shadow({ radius: 12, color: '#20000000', offsetX: 0, offsetY: 4 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)


  }
}