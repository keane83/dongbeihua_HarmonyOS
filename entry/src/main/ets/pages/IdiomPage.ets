import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import promptAction from '@ohos.promptAction';

// 定义歇后语接口
interface Idiom {
  id: number;
  front: string; // 前半句
  back: string; // 后半句
  explanation: string; // 解释
  category: string; // 分类
  difficulty: number; // 难度 1-5
  isGuessed: boolean; // 是否已猜出
  hint: string; // 提示
}

// 定义连连看卡片接口
interface MatchCard {
  id: string;
  text: string;
  type: 'front' | 'back'; // 前半句或后半句
  idiomId: number; // 对应的歇后语ID
  isMatched: boolean; // 是否已匹配
  isSelected: boolean; // 是否被选中
}


// 定义JSON数据接口
interface IdiomData {
  idioms: Idiom[];
  categories: string[];
  total_count: number;
}

@Entry
@Component
export struct IdiomPage {
  @State idioms: Idiom[] = [];
  @State filteredIdioms: Idiom[] = [];
  @State searchKeyword: string = '';
  @State currentIdiom: Idiom | null = null;
  @State showAnswer: boolean = false;
  @State userAnswer: string = '';
  @State score: number = 0;
  @State gameMode: 'browse' | 'match' = 'browse';
  @State isLoading: boolean = true;
  @State showHint: boolean = false;
  
  // 连连看游戏相关状态
  @State matchCards: MatchCard[] = [];
  @State selectedCards: MatchCard[] = [];
  @State gameScore: number = 0;
  @State gameStarted: boolean = false;
  @State gameCompleted: boolean = false;


  // 初始化数据
  aboutToAppear() {
    this.loadIdiomData();
  }

  // 加载歇后语数据
  async loadIdiomData() {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const rawFileContent = await resourceManager.getRawFileContent('IdiomData.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(rawFileContent);
      const data: IdiomData = JSON.parse(jsonStr) as IdiomData;
      
      // 为每个歇后语添加isGuessed属性
      this.idioms = data.idioms.map(idiom => {
        const newIdiom: Idiom = {
          id: idiom.id,
          front: idiom.front,
          back: idiom.back,
          explanation: idiom.explanation,
          category: idiom.category,
          difficulty: idiom.difficulty,
          isGuessed: false,
          hint: idiom.hint
        };
        return newIdiom;
      });
      
      this.filteredIdioms = this.idioms;
      this.isLoading = false;
    } catch (error) {
      console.error('加载歇后语数据失败:', error);
      this.isLoading = false;
    }
  }

  // 搜索功能
  searchIdioms(keyword: string) {
    this.searchKeyword = keyword;
    if (!keyword.trim()) {
      this.filteredIdioms = this.idioms;
    } else {
      this.filteredIdioms = this.idioms.filter(idiom => 
        idiom.front.toLowerCase().includes(keyword.toLowerCase()) ||
        idiom.back.toLowerCase().includes(keyword.toLowerCase()) ||
        idiom.explanation.toLowerCase().includes(keyword.toLowerCase())
      );
    }
  }

  // 开始连连看游戏
  startMatchGame() {
    this.gameMode = 'match';
    this.gameScore = 0;
    this.gameStarted = true;
    this.gameCompleted = false;
    this.generateMatchCards();
  }

  // 生成连连看卡片
  generateMatchCards() {
    // 随机选择5个歇后语
    const shuffledIdioms = this.shuffleIdioms(this.filteredIdioms);
    const gameIdioms = shuffledIdioms.slice(0, 5);
    
    this.matchCards = [];
    
    gameIdioms.forEach(idiom => {
      // 添加前半句卡片
      this.matchCards.push({
        id: `front_${idiom.id}`,
        text: idiom.front,
        type: 'front',
        idiomId: idiom.id,
        isMatched: false,
        isSelected: false
      });
      
      // 添加后半句卡片
      this.matchCards.push({
        id: `back_${idiom.id}`,
        text: idiom.back,
        type: 'back',
        idiomId: idiom.id,
        isMatched: false,
        isSelected: false
      });
    });
    
    // 分离前半句和后半句
    const frontCards = this.matchCards.filter(card => card.type === 'front');
    const backCards = this.matchCards.filter(card => card.type === 'back');
    
    // 分别打乱顺序
    this.matchCards = [...this.shuffleCards(frontCards), ...this.shuffleCards(backCards)];
  }
  
  // 打乱数组 - Idiom类型
  shuffleIdioms(array: Idiom[]): Idiom[] {
    const shuffled = [...array];
    for (let i = shuffled.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const temp = shuffled[i];
      shuffled[i] = shuffled[j];
      shuffled[j] = temp;
    }
    return shuffled;
  }
  
  // 打乱数组 - MatchCard类型
  shuffleCards(array: MatchCard[]): MatchCard[] {
    const shuffled = [...array];
    for (let i = shuffled.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const temp = shuffled[i];
      shuffled[i] = shuffled[j];
      shuffled[j] = temp;
    }
    return shuffled;
  }
  
  
  // 选择卡片
  selectCard(card: MatchCard) {
    if (card.isMatched) {
      return;
    }
    
    // 如果已经选中了这张卡片，取消选中
    if (card.isSelected) {
      card.isSelected = false;
      this.selectedCards = this.selectedCards.filter(c => c.id !== card.id);
      this.updateMatchCards();
      return;
    }
    
    // 清除同一边的其他选中状态
    this.matchCards.forEach(c => {
      if (c.type === card.type && c.id !== card.id) {
        c.isSelected = false;
      }
    });
    
    // 选中当前卡片
    card.isSelected = true;
    this.selectedCards = this.selectedCards.filter(c => c.type !== card.type);
    this.selectedCards.push(card);
    
    // 更新状态以触发UI重新渲染
    this.updateMatchCards();
    
    // 如果选中了两张卡片（一边一张），检查是否匹配
    if (this.selectedCards.length === 2) {
      setTimeout(() => {
        this.checkMatch();
      }, 800); // 增加延迟时间，让用户看到绿色背景
    }
  }
  
  // 更新卡片状态以触发UI重新渲染
  updateMatchCards() {
    // 创建新的数组来触发状态更新
    this.matchCards = [...this.matchCards];
  }
  
  // 检查匹配
  checkMatch() {
    const card1 = this.selectedCards[0];
    const card2 = this.selectedCards[1];
    
    // 检查是否是同一歇后语的前半句和后半句
    if (card1.idiomId === card2.idiomId && card1.type !== card2.type) {
      // 匹配成功 - 卡片消失
      card1.isMatched = true;
      card2.isMatched = true;
      this.gameScore += 10;
      promptAction.showToast({ message: '匹配成功！+10分' });
      
      // 更新状态以触发UI重新渲染
      this.updateMatchCards();
      
      // 检查游戏是否完成
      if (this.matchCards.every(card => card.isMatched)) {
        this.gameCompleted = true;
        promptAction.showToast({ message: '恭喜！游戏完成！' });
      }
    } else {
      // 匹配失败 - 恢复原状态
      card1.isSelected = false;
      card2.isSelected = false;
      promptAction.showToast({ message: '匹配失败，再试试吧！' });
      
      // 更新状态以触发UI重新渲染
      this.updateMatchCards();
    }
    
    // 清除选中状态
    this.selectedCards = [];
  }
  
  // 结束游戏
  endGame() {
    this.gameStarted = false;
    this.gameCompleted = true;
    promptAction.showToast({ message: `游戏完成！最终得分：${this.gameScore}` });
  }


  // 返回浏览模式
  backToBrowse() {
    this.gameMode = 'browse';
    this.currentIdiom = null;
    this.showAnswer = false;
    this.userAnswer = '';
    this.gameStarted = false;
    this.gameCompleted = false;
    this.matchCards = [];
    this.selectedCards = [];
  }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()

      // 搜索栏
      this.buildSearchBar()

      Column(){
        if (this.isLoading) {
          this.buildLoadingScreen()
        } else if (this.gameMode === 'match') {
          this.buildMatchGame()
        } else {
          this.buildBrowseMode()
        }
        Blank()
          .height(500)
          .margin(100)
      }
      .padding({bottom:60})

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

      Text('东北歇后语')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)

      // 模式切换按钮
      Row() {
        Button(this.gameMode === 'browse' ? '歇后语连连看' : '返回列表')
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            if (this.gameMode === 'browse') {
              this.startMatchGame();
            } else {
              this.backToBrowse();
            }
          })
          .border({color : $r('app.color.text_primary'), width :2})
      }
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
      Text('加载歇后语中...')
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .height(200)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildBrowseMode() {
    Scroll() {
      Column() {
        
        // 歇后语列表
        this.buildIdiomList()
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildSearchBar() {
    Column() {

      Row() {
        TextInput({ placeholder: '输入关键字搜索...' })
          .fontSize(16)
          .backgroundColor('#F5F5F5')
          .padding({ left: 16, right: 16, top: 5, bottom: 5 })
          .borderRadius(12)
          .flexGrow(1)
          .onChange((value: string) => {
            this.searchIdioms(value);
          })
      }
      .width('100%')
      .padding(10)

    }
    .width('100%')
    .margin({ bottom: 5 })
  }

  @Builder
  buildIdiomList() {
    Column() {
      ForEach(this.filteredIdioms, (idiom: Idiom) => {
        this.buildIdiomCard(idiom)
      })
    }
    .width('100%')
  }

  @Builder
  buildIdiomCard(idiom: Idiom) {
    Column() {
      // 歇后语内容
      Column() {
        Text(idiom.front)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
          .textAlign(TextAlign.Center)
          .margin({ bottom: 20 })
          .border({color : $r('app.color.text_secondary') , width : 2})

        Text('——————————')
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
          .margin({ bottom: 20 })

        Text(idiom.back)
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Center)
          .margin({ bottom: 20 })
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.small_card_bg'))
      .borderRadius(12)
      .margin({ bottom: 20 })

      // 解释
      Column() {
        Text(idiom.explanation)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .lineHeight(20)
      }
      .width('100%')
      .margin({ bottom: 15 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 30 })
  }

  @Builder
  buildMatchGame() {
    // Scroll() {
      Column() {
        // 游戏信息栏
        this.buildGameInfo()
        
        // 连连看游戏区域
        this.buildMatchGameArea()

      }
      .width('100%')
      .height('100%')
      .padding(16)
    }

  
  @Builder
  buildGameInfo() {
    Column() {

        Text(`得分: ${this.gameScore}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))

        Text(`进度: ${this.matchCards.filter(card => card.isMatched).length / 2}/${this.matchCards.length / 2}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 'auto' })

    }
    .width(100)
    .height(100)
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(50)
    .margin({ bottom: 20 })
    .justifyContent(FlexAlign.Center)
  }
  
  @Builder
  buildMatchGameArea() {
    if (this.gameCompleted) {
      this.buildGameResult()
    } else {
      this.buildMatchCards()
    }
  }
  
  @Builder
  buildGameResult() {
    Column() {
      Text('🎉 游戏完成！')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.bg_third'))
        .margin({ bottom: 26 })
      
      Text(`最终得分: ${this.gameScore}`)
        .fontSize(18)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 20 })
      
      Button('重新开始')
        .backgroundColor($r('app.color.small_card_bg'))
        .fontColor($r('app.color.text_secondary'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .borderRadius(25)
        .padding({ left: 24, right: 24, top: 12, bottom: 12 })
        .onClick(() => this.startMatchGame())
    }
    .width('100%')
    .padding(20)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
  
  @Builder
  buildMatchCards() {
    Column() {
      Text('连连看游戏')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_secondary'))
        .margin({ bottom: 16 })
      
      Text('点击左边的前半句和右边对应的后半句进行匹配')
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
        .margin({ bottom: 5 })
      
      // 左右两边布局
      Row() {
        // 左边：前半句卡片
        Column() {
          Text('前半句')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 12 })
          
          Column() {
            ForEach(this.matchCards.filter(card => card.type === 'front'), (card: MatchCard) => {
              this.buildMatchCard(card)
            })
          }
          .width('100%')
        }
        .width('50%')
        .padding({ right: 8 })
        
        // 右边：后半句卡片
        Column() {
          Text('后半句')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 12 })
          
          Column() {
            ForEach(this.matchCards.filter(card => card.type === 'back'), (card: MatchCard) => {
              this.buildMatchCard(card)
            })
          }
          .width('100%')
        }
        .width('50%')
        .padding({ left: 8 })
      }
      .width('100%')
      .height(400)
    }
    .width('100%')
    .height('100%')
  }
  
  @Builder
  buildMatchCard(card: MatchCard) {
    Button(card.text)
      .fontSize(16)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
      .backgroundColor(
        card.isSelected 
          ? $r('app.color.bg_third')  // 选中时使用绿色背景
          : $r('app.color.card_bg')
      )
      .borderRadius(12)
      .padding(12)
      .width('100%')
      .height(60)
      .margin({ bottom: 8 })
      .border({
        width: 1,
        color: $r('app.color.small_card_bg')
      })
      .onClick(() => {
        this.selectCard(card);
      })
      .visibility(card.isMatched ? Visibility.None : Visibility.Visible)
  }
}
