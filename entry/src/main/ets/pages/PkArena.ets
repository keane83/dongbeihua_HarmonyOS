import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import preferences from '@ohos.data.preferences';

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

// 定义级别接口
interface Level {
  id: number;
  name: string;
  wordCount: number;
  timeLimit: number; // 秒
  unlocked: boolean;
  completed: boolean;
  rating: string; // SSS, SS, S, A, B, C
}
@Entry
@Component
export struct PkArena {
  @State currentQuestion: number = 0;
  @State score: number = 0;
  @State timeLeft: number = 0;
  @State isGameStarted: boolean = false;
  @State isGameEnded: boolean = false;
  @State selectedAnswer: number = -1;
  @State showResult: boolean = false;
  @State timer: number = 0;
  @State questions: Question[] = [];
  @State isLoading: boolean = true;
  @State progress: number = 0;
  @State selectedLevel: number = -1; // 选中的级别
  @State showLevelSelection: boolean = true; // 显示级别选择界面
  
  // 级别数据
  @State levels: Level[] = [
    { id: 1, name: '5词', wordCount: 5, timeLimit: 30, unlocked: true, completed: false, rating: '' },
    { id: 2, name: '10词', wordCount: 10, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 3, name: '15词', wordCount: 15, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 4, name: '20词', wordCount: 20, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 5, name: '25词', wordCount: 25, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 6, name: '30词', wordCount: 30, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 7, name: '35词', wordCount: 35, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 8, name: '40词', wordCount: 40, timeLimit: 30, unlocked: false, completed: false, rating: '' },
    { id: 9, name: '45词', wordCount: 45, timeLimit: 30, unlocked: false, completed: false, rating: '' }
  ];
  
  private dataPreferences: preferences.Preferences | null = null;

  // 从JSON文件加载数据并生成题目
  async loadQuestions(wordCount: number) {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const rawFileContent = await resourceManager.getRawFileContent('DBHdata.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(rawFileContent);
      const data: DialectData = JSON.parse(jsonStr) as DialectData;
      
      // 根据级别选择对应数量的词汇生成题目
      const selectedWords = this.getRandomWords(data.words, wordCount);
      this.questions = this.generateQuestions(selectedWords);
      this.isLoading = false;
    } catch (error) {
      console.error('加载数据失败:', error);
      this.isLoading = false;
    }
  }
  
  // 初始化级别解锁状态
  async initLevels() {
    try {
      const context = getContext(this) as Context;
      this.dataPreferences = await preferences.getPreferences(context, 'pk_arena_data');
      
      // 加载已完成的级别
      const completedLevels = await this.dataPreferences.get('completedLevels', '[]') as string;
      const completedIds = JSON.parse(completedLevels) as number[];
      
      // 加载评级
      const ratings = await this.dataPreferences.get('levelRatings', '{}') as string;
      const ratingMap = JSON.parse(ratings) as Record<string, string>;
      
      // 更新级别状态
      this.levels.forEach((level, index) => {
        // 第一个级别默认解锁
        if (index === 0) {
          level.unlocked = true;
        } else {
          // 如果前一个级别已完成，则解锁当前级别
          level.unlocked = completedIds.includes(this.levels[index - 1].id);
        }
        
        level.completed = completedIds.includes(level.id);
        level.rating = ratingMap[level.id.toString()] || '';
      });
      
      // 默认选中第一个解锁的级别
      const firstUnlockedLevel = this.levels.find(level => level.unlocked);
      if (firstUnlockedLevel) {
        this.selectedLevel = firstUnlockedLevel.id;
      }
    } catch (error) {
      console.error('初始化级别失败:', error);
      // 默认第一个级别解锁
      this.levels[0].unlocked = true;
      // 默认选中第一个级别
      this.selectedLevel = this.levels[0].id;
    }
  }
  
  // 完成级别
  async completeLevel(levelId: number, score: number) {
    if (!this.dataPreferences) return;
    
    try {
      const completedLevels = await this.dataPreferences.get('completedLevels', '[]') as string;
      const completedIds = JSON.parse(completedLevels) as number[];
      
      if (!completedIds.includes(levelId)) {
        completedIds.push(levelId);
        await this.dataPreferences.put('completedLevels', JSON.stringify(completedIds));
      }
      
      // 计算评级
      const level = this.levels.find(l => l.id === levelId);
      if (level) {
        const accuracy = (score / (level.wordCount * 10)) * 100;
        let rating = 'C';
        if (accuracy >= 95) rating = 'SSS';
        else if (accuracy >= 90) rating = 'SS';
        else if (accuracy >= 85) rating = 'S';
        else if (accuracy >= 80) rating = 'A';
        else if (accuracy >= 70) rating = 'B';
        
        // 保存评级
        const ratings = await this.dataPreferences.get('levelRatings', '{}') as string;
        const ratingMap = JSON.parse(ratings) as Record<string, string>;
        ratingMap[levelId.toString()] = rating;
        await this.dataPreferences.put('levelRatings', JSON.stringify(ratingMap));
        
        // 更新级别状态
        level.completed = true;
        level.rating = rating;
        
        // 解锁下一个级别
        const nextLevelIndex = this.levels.findIndex(l => l.id === levelId) + 1;
        if (nextLevelIndex < this.levels.length) {
          this.levels[nextLevelIndex].unlocked = true;
        }
      }
    } catch (error) {
      console.error('完成级别失败:', error);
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
  async startGame(levelId: number) {
    const level = this.levels.find(l => l.id === levelId);
    if (!level || !level.unlocked) {
      return;
    }
    
    this.selectedLevel = levelId;
    this.isLoading = true;
    await this.loadQuestions(level.wordCount);
    this.isGameStarted = true;
    this.isGameEnded = false;
    this.showLevelSelection = false;
    this.currentQuestion = 0;
    this.score = 0;
    this.timeLeft = level.timeLimit;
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
  async endGame() {
    this.stopTimer();
    this.isGameEnded = true;
    this.isGameStarted = false;
    this.progress = 100;
    
    // 完成级别
    if (this.selectedLevel > 0) {
      await this.completeLevel(this.selectedLevel, this.score);
    }
  }

  // 重新开始
  restartGame() {
    this.isGameStarted = false;
    this.isGameEnded = false;
    this.showLevelSelection = true;
    this.currentQuestion = 0;
    this.score = 0;
    this.timeLeft = 0;
    this.selectedAnswer = -1;
    this.showResult = false;
    this.progress = 0;
    this.selectedLevel = -1;
    this.stopTimer();
  }

  aboutToAppear() {
    this.initLevels();
  }

  build() {
    Column() {
      if (this.isLoading && !this.showLevelSelection) {
        this.loadingScreen()
      } else if (this.showLevelSelection) {
        // 级别选择界面
        this.levelSelectionScreen()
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
  levelSelectionScreen() {
    Column() {
      // 导航栏
      Row() {
        // Button('←')
        //   .fontSize(20)
        //   .fontColor($r('app.color.text_primary'))
        //   .backgroundColor(Color.Transparent)
        //   .margin({ right: 12 })
        //   .onClick(() => router.back())

        Text('挑战竞技场')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .flexGrow(1)
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .backgroundColor($r('app.color.card_bg'))
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)

      Row(){
        Image($r('app.media.gametitle'))
          // .height(150)
          .width('100%')
          .borderRadius(16)
      }
      .justifyContent(FlexAlign.Center)
      .padding(16)
      .borderRadius(16)


      Scroll() {
        Column() {
          // 级别网格 - 3x3布局
          Grid() {
            ForEach(this.levels, (level: Level) => {
              GridItem() {
                this.buildLevelCard(level)
              }
            }, (level: Level) => level.id.toString())
          }
          .columnsTemplate('1fr 1fr 1fr')
          // .rowsTemplate('1fr 1fr 1fr')
          .columnsGap(16)
          .rowsGap(16)
          .width('100%')
          .padding({ left: 16, right: 16, top: 15, bottom: 15 })

          // 开始挑战按钮 - 始终显示
          Button() {
            Row() {
              Text('开始挑战')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
              Text('50')
                .fontSize(14)
                .fontColor(Color.White)
                .margin({ left: 8 })
            }
          }
          .width('85%')
          .height(45)
          .backgroundColor(
            this.selectedLevel > 0
              ? $r('app.color.warm_coral')
              : $r('app.color.forbid')
          )
          .borderRadius(25)
          .margin({ top: 15, bottom: 15 })
          .enabled(this.selectedLevel > 0)
          .opacity(this.selectedLevel > 0 ? 1 : 0.6)
          .onClick(() => {
            if (this.selectedLevel > 0) {
              this.startGame(this.selectedLevel);
            }
          })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildLevelCard(level: Level) {
    Column() {
      // 圆形卡片
      Stack() {
        // 圆形背景
        Column() {
          Blank()
        }
        .width(100)
        .height(100)
        .backgroundColor(
          this.selectedLevel === level.id
            ? $r('app.color.card_bg')
            : level.unlocked
              ? $r('app.color.bg_forth')
              : $r('app.color.bg_forth')
        )
        .borderRadius(50)
        .border({
          width: this.selectedLevel === level.id ? 4 : 0,
          color: this.selectedLevel === level.id ? $r('app.color.bright_green') : Color.Transparent,
          style: BorderStyle.Solid
        })

        // 内容
        Column() {
          if (level.rating && level.rating.length > 0) {
            // 评级徽章 - 显示在圆形上方
            Text(level.rating)
              .fontSize(11)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .backgroundColor($r('app.color.warm_coral'))
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .borderRadius(10)
              .margin({ bottom: 8 })
          }

          // 级别名称
          Text(level.name)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(
              this.selectedLevel === level.id || level.unlocked
                ? Color.White
                : $r('app.color.text_secondary')
            )

          // 锁定图标
          if (!level.unlocked) {
            Text('🔒')
              .fontSize(18)
              .margin({ top: 6 })
          }
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width(100)
      .height(100)
      .onClick(() => {
        if (level.unlocked) {
          this.selectedLevel = this.selectedLevel === level.id ? -1 : level.id;
        }
      })

    }
    .alignItems(HorizontalAlign.Center)
    .width('100%')
  }

  @Builder
  gameScreen() {
    Column() {
      // 顶部信息栏
      Row() {
        Text(`题目 ${this.currentQuestion + 1}/${this.questions.length}`)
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