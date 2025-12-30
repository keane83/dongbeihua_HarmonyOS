import router from '@ohos.router';
import { util } from '@kit.ArkTS';
import promptAction from '@ohos.promptAction';
import preferences from '@ohos.data.preferences';

interface DialectWord {
  word: string;
  pinyin: string;
  meaning: string;
  example: string;
}

interface DialectData {
  words: DialectWord[];
}

// 学习进度接口
interface LearningProgress {
  studyDays: number; // 本周学习天数
  masteredWords: number; // 已掌握词汇数
  completedModules: number; // 已通关模块数
  lastModule: string; // 上次学习的模块
  lastModuleName: string; // 上次学习的模块名称
  lastModuleProgress: string; // 上次学习进度描述
}

// 学习路线节点状态
interface LearningNode {
  name: string;
  url: string;
  status: 'not_started' | 'in_progress' | 'completed';
  icon: Resource;
}

// 成就徽章接口
interface Achievement {
  id: string;
  name: string;
  desc: string;
  icon: string;
  unlocked: boolean;
}

// 热门话题接口
interface HotTopic {
  id: string;
  title: string;
  desc: string;
  icon: string;
  views: number;
}

// 测试题目接口
interface TestQuestion {
  id: string;
  question: string;
  options: string[];
  answer: number;
}

@Component
export struct MainPage {
  @State dailyWord: string = '';
  @State dailyPinyin: string = '';
  @State dailyMeaning: string = '';
  @State dailyExample: string = '';
  @State showSharePanel: boolean = false;
  
  // 学习数据
  @State learningProgress: LearningProgress = {
    studyDays: 0,
    masteredWords: 0,
    completedModules: 0,
    lastModule: '',
    lastModuleName: '',
    lastModuleProgress: ''
  };
  
  @State learningNodes: LearningNode[] = [
    { name: '词典', url: 'pages/Dictionary', status: 'not_started', icon: $r('sys.symbol.doc_text_badge_magnifyingglass') },
    { name: '场景对话', url: 'pages/DialoguePage', status: 'not_started', icon: $r('sys.symbol.person_2_fill') },
    { name: '歇后语', url: 'pages/IdiomPage', status: 'not_started', icon: $r('sys.symbol.book') },
    { name: '段子', url: 'pages/JokePage', status: 'not_started', icon: $r('sys.symbol.face_smiling_fill') }
  ];
  
  // 签到相关
  @State consecutiveCheckInDays: number = 0;
  @State hasCheckedInToday: boolean = false;
  
  // 成就徽章
  @State achievements: Achievement[] = [
    { id: '1', name: '初来乍到', desc: '完成首次学习', icon: '🌟', unlocked: true },
    { id: '2', name: '词汇达人', desc: '掌握100个词汇', icon: '📚', unlocked: false },
    { id: '3', name: '连签达人', desc: '连续签到7天', icon: '🔥', unlocked: false },
    { id: '4', name: '文化使者', desc: '完成所有文化模块', icon: '🎭', unlocked: false }
  ];
  
  // 东北话热门话题
  @State hotTopics: HotTopic[] = [
    { id: '1', title: '"整"字的100种用法', desc: '东北话里的万能动词', icon: '💬', views: 1280 },
    { id: '2', title: '东北话VS普通话', desc: '一句话两种表达', icon: '🔄', views: 856 },
    { id: '3', title: '最搞笑的东北话', desc: '笑到肚子疼的段子', icon: '😂', views: 2156 }
  ];
  
  // 东北话趣味测试
  @State testQuestions: TestQuestion[] = [
    { id: '1', question: '"你瞅啥"的正确回答是？', options: ['瞅你咋地', '没瞅啥', '看你好看'], answer: 0 },
    { id: '2', question: '"这疙瘩"指的是？', options: ['这个地方', '这个疙瘩', '这个人'], answer: 0 }
  ];
  
  private dataPreferences: preferences.Preferences | null = null;

  aboutToAppear() {
    this.loadDailyDialectFromJson();
    this.initLearningData();
    this.loadCheckInData();
  }
  
  // 加载签到数据
  async loadCheckInData() {
    if (!this.dataPreferences) return;
    
    try {
      const consecutiveDays = await this.dataPreferences.get('consecutiveCheckInDays', 0) as number;
      const today = new Date();
      const todayKey = `checkIn_${today.getFullYear()}_${today.getMonth()}_${today.getDate()}`;
      const checkedIn = await this.dataPreferences.get(todayKey, false) as boolean;
      
      this.consecutiveCheckInDays = consecutiveDays;
      this.hasCheckedInToday = checkedIn;
    } catch (error) {
      console.error('加载签到数据失败:', error);
    }
  }
  
  // 处理签到
  async handleCheckIn() {
    if (this.hasCheckedInToday) {
      promptAction.showToast({ message: '今天已经签到过了！' });
      return;
    }
    
    if (!this.dataPreferences) {
      await this.initLearningData();
    }
    
    try {
      const today = new Date();
      const todayKey = `checkIn_${today.getFullYear()}_${today.getMonth()}_${today.getDate()}`;
      const yesterday = new Date(today);
      yesterday.setDate(today.getDate() - 1);
      const yesterdayKey = `checkIn_${yesterday.getFullYear()}_${yesterday.getMonth()}_${yesterday.getDate()}`;
      
      // 检查昨天是否签到
      const checkedInYesterday = await this.dataPreferences?.get(yesterdayKey, false) as boolean;
      let consecutiveDays = this.consecutiveCheckInDays;
      
      if (checkedInYesterday || consecutiveDays === 0) {
        consecutiveDays += 1;
      } else {
        consecutiveDays = 1;
      }
      
      await this.dataPreferences?.put(todayKey, true);
      await this.dataPreferences?.put('consecutiveCheckInDays', consecutiveDays);
      
      this.hasCheckedInToday = true;
      this.consecutiveCheckInDays = consecutiveDays;
      
      promptAction.showToast({ message: `签到成功！已连续签到${consecutiveDays}天` });
    } catch (error) {
      console.error('签到失败:', error);
      promptAction.showToast({ message: '签到失败，请稍后重试' });
    }
  }
  
  // 初始化学习数据
  async initLearningData() {
    try {
      const context = getContext(this) as Context;
      this.dataPreferences = await preferences.getPreferences(context, 'learning_data');
      await this.loadLearningProgress();
    } catch (error) {
      console.error('初始化学习数据失败:', error);
    }
  }
  
  // 加载学习进度
  async loadLearningProgress() {
    if (!this.dataPreferences) return;
    
    try {
      // 加载本周学习天数
      const today = new Date();
      const weekStart = new Date(today);
      weekStart.setDate(today.getDate() - today.getDay());
      const weekKey = `week_${weekStart.getFullYear()}_${weekStart.getMonth()}_${weekStart.getDate()}`;
      const studyDays = await this.dataPreferences.get('studyDays_' + weekKey, 0) as number;
      
      // 加载已掌握词汇数
      const masteredWords = await this.dataPreferences.get('masteredWords', 0) as number;
      
      // 加载已通关模块数
      const completedModules = await this.dataPreferences.get('completedModules', 0) as number;
      
      // 加载上次学习模块
      const lastModule = await this.dataPreferences.get('lastModule', '') as string;
      const lastModuleName = await this.dataPreferences.get('lastModuleName', '') as string;
      const lastModuleProgress = await this.dataPreferences.get('lastModuleProgress', '') as string;
      
      this.learningProgress = {
        studyDays: studyDays,
        masteredWords: masteredWords,
        completedModules: completedModules,
        lastModule: lastModule,
        lastModuleName: lastModuleName,
        lastModuleProgress: lastModuleProgress
      };
      
      // 更新今日学习天数（如果今天还没记录）
      const todayKey = `day_${today.getFullYear()}_${today.getMonth()}_${today.getDate()}`;
      const todayStudied = await this.dataPreferences.get(todayKey, false) as boolean;
      if (!todayStudied) {
        await this.dataPreferences.put(todayKey, true);
        await this.dataPreferences.put('studyDays_' + weekKey, studyDays + 1);
        this.learningProgress.studyDays = studyDays + 1;
      }
      
      // 加载学习路线状态
      await this.loadLearningNodesStatus();
    } catch (error) {
      console.error('加载学习进度失败:', error);
    }
  }
  
  // 加载学习路线节点状态
  async loadLearningNodesStatus() {
    if (!this.dataPreferences) return;
    
    try {
      const nodeStatuses = await this.dataPreferences.get('learningNodesStatus', '{}') as string;
      const statusMap = JSON.parse(nodeStatuses) as Record<string, string>;
      
      this.learningNodes.forEach((node, index) => {
        const status = statusMap[node.url] || 'not_started';
        if (status === 'not_started' && index > 0) {
          // 如果前一个节点已完成，当前节点可以开始
          const prevStatus = statusMap[this.learningNodes[index - 1].url] || 'not_started';
          if (prevStatus === 'completed') {
            node.status = 'in_progress';
          }
        } else {
          node.status = status as 'not_started' | 'in_progress' | 'completed';
        }
      });
    } catch (error) {
      console.error('加载学习路线状态失败:', error);
    }
  }
  
  // 更新模块完成状态
  async updateModuleStatus(moduleUrl: string, status: 'in_progress' | 'completed') {
    if (!this.dataPreferences) return;
    
    try {
      const nodeStatuses = await this.dataPreferences.get('learningNodesStatus', '{}') as string;
      const statusMap = JSON.parse(nodeStatuses) as Record<string, string>;
      statusMap[moduleUrl] = status;
      
      await this.dataPreferences.put('learningNodesStatus', JSON.stringify(statusMap));
      
      // 更新上次学习模块
      const moduleNames: Record<string, string> = {
        'pages/Dictionary': '方言词典',
        'pages/DialoguePage': '场景对话',
        'pages/IdiomPage': '歇后语乐园',
        'pages/JokePage': '东北段子'
      };
      
      await this.dataPreferences.put('lastModule', moduleUrl);
      await this.dataPreferences.put('lastModuleName', moduleNames[moduleUrl] || '');
      await this.dataPreferences.put('lastModuleProgress', status === 'completed' ? '已完成' : '进行中');
      
      // 如果完成，更新完成模块数
      if (status === 'completed') {
        const completedModules = await this.dataPreferences.get('completedModules', 0) as number;
        await this.dataPreferences.put('completedModules', completedModules + 1);
        this.learningProgress.completedModules = completedModules + 1;
      }
      
      // 更新学习路线节点状态（同步更新内存和本地存储）
      this.learningNodes.forEach((node: LearningNode) => {
        if (node.url === moduleUrl) {
          node.status = status;
        }
      });

      // 如果当前节点完成，检查下一个节点是否可以开始
      if (status === 'completed') {
        const currentIndex = this.learningNodes.findIndex((n: LearningNode): boolean => n.url === moduleUrl);
        const nextIndex = currentIndex + 1;
        if (nextIndex >= 0 && nextIndex < this.learningNodes.length) {
          const nextNode: LearningNode = this.learningNodes[nextIndex];
          if (nextNode.status === 'not_started') {
            nextNode.status = 'in_progress';
            statusMap[nextNode.url] = 'in_progress';
          }
        }
      }

      await this.dataPreferences.put('learningNodesStatus', JSON.stringify(statusMap));
      await this.loadLearningProgress();
    } catch (error) {
      console.error('更新模块状态失败:', error);
    }
  }

  async loadDailyDialectFromJson() {
    try {
      const context = getContext(this) as Context;
      const resourceManager = context.resourceManager;
      const raw = await resourceManager.getRawFileContent('DBHdata.json');
      const jsonStr = new util.TextDecoder('utf-8').decode(raw);
      const data = JSON.parse(jsonStr) as DialectData;
      const words: DialectWord[] = data?.words ?? [];
      if (words.length > 0) {
        const index = Math.floor(Math.random() * words.length);
        const item = words[index];
        this.dailyWord = item.word;
        this.dailyPinyin = item.pinyin;
        this.dailyMeaning = item.meaning;
        this.dailyExample = item.example;
      }
    } catch (err) {
      console.error('Load daily dialect failed:', err);
    }
  }

  private shareTo(scene: string) {
    const shareText = `今日东北话：${this.dailyWord} (${this.dailyPinyin}) - ${this.dailyMeaning}${this.dailyExample ? '。例句：' + this.dailyExample : ''}`;
    // 这里预留微信分享能力接入，目前以提示为主
    promptAction.showToast({ message: `已准备分享至${scene}：${shareText}` });
    this.showSharePanel = false;
  }
  
  @Builder
  buildLearningOverview() {
    Column() {
      Row() {
        Text('📊')
          .fontSize(20)
          .margin({ right: 8 })
        Text('学习概览')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .margin({ bottom: 16 })
      
      // 统计数据
      Row() {
        Column() {
          Text(`${this.learningProgress.studyDays}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.bright_green'))
            .margin({ bottom: 4 })
          Text('本周学习天数')
            .fontSize(12)
            .fontColor($r('app.color.text_primary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        
        Divider()
          .vertical(true)
          .height(40)
          .color($r('app.color.small_card_bg'))
        
        Column() {
          Text(`${this.learningProgress.masteredWords}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.warm_coral'))
            .margin({ bottom: 4 })
          Text('已掌握词汇')
            .fontSize(12)
            .fontColor($r('app.color.text_primary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        
        Divider()
          .vertical(true)
          .height(40)
          .color($r('app.color.small_card_bg'))
        
        Column() {
          Text(`${this.learningProgress.completedModules}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.vibrant_purple'))
            .margin({ bottom: 4 })
          Text('已通关模块')
            .fontSize(12)
            .fontColor($r('app.color.text_primary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 16 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
  
  @Builder
  buildContinueLearning() {
    Column() {
      Row() {
        Column() {
          Text('继续学习')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: 4 })
          Text(`${this.learningProgress.lastModuleName} - ${this.learningProgress.lastModuleProgress}`)
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Start)
        
        Button('继续')
          .backgroundColor($r('app.color.bright_green'))
          .fontColor('#FFFFFF')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .borderRadius(20)
          .padding({ left: 20, right: 20, top: 8, bottom: 8 })
          .onClick(() => {
            if (this.learningProgress.lastModule) {
              router.pushUrl({ url: this.learningProgress.lastModule });
            }
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 16 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
  
  @Builder
  buildCoreFeatures() {
    Column() {
      Row() {
        Text('⭐')
          .fontSize(18)
          .margin({ right: 8 })
        Text('核心功能')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Grid() {
        GridItem() { FeatureCard({ title: '方言词典',  targetUrl: 'pages/Dictionary',  icon: $r('sys.symbol.doc_text_badge_magnifyingglass') }) }
        GridItem() { FeatureCard({ title: '场景对话',  targetUrl: 'pages/DialoguePage', icon: $r('sys.symbol.person_2_fill') }) }
        GridItem() { FeatureCard({ title: '歇后语乐园', targetUrl: 'pages/IdiomPage',    icon: $r('sys.symbol.book') }) }
        // GridItem() { FeatureCard({ title: '东北美食',  targetUrl: 'pages/Foods',       icon: $r('sys.symbol.fork_knife') }) }
        // GridItem() { FeatureCard({ title: '文化长廊',  targetUrl: 'pages/Culture',     icon: $r('sys.symbol.flower') }) }
        GridItem() { FeatureCard({ title: '方言墙',  targetUrl: 'pages/DialectWall',    icon: $r('sys.symbol.flower') }) }
      }
      .columnsTemplate('1fr 1fr')
      // .rowsTemplate('1fr 1fr 1fr')
      .columnsGap(8)
      .rowsGap(8)
    }
    .width('100%')
    .padding({ bottom: 20 })
  }

  @Builder
  buildGameSection() {
    Column() {
      Row() {
        Text('🎮')
          .fontSize(18)
          .margin({ right: 8 })
        Text('游戏娱乐')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Grid() {
          GridItem() {
            GameCard({ 
              title: '拼图游戏', 
              subtitle: '31张精美图片等你挑战',
              targetUrl: 'pages/DongPinPage', 
              icon: $r('sys.symbol.picture_on_square'),
              color: $r('app.color.bright_green')
            })
          }
          GridItem() {
            GameCard({ 
              title: 'PK竞技场', 
              subtitle: '与好友一较高下',
              targetUrl: 'pages/PkArena', 
              icon: $r('sys.symbol.bolt_fill'),
              color: $r('app.color.warm_coral')
            })
          }
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ bottom: 20 })
  }

  @Builder
  buildLearningTools() {
    Column() {
      Row() {
        Text('📚')
          .fontSize(18)
          .margin({ right: 8 })
        Text('学习拓展')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Grid() {
          GridItem() { ToolCard({ title: '历史', targetUrl: 'pages/HistoryPage', icon: $r('sys.symbol.book') }) }
          GridItem() { ToolCard({ title: '地理', targetUrl: 'pages/Geography', icon: $r('sys.symbol.satellite_map_fill') }) }
          // GridItem() { ToolCard({ title: '拼图', targetUrl: 'pages/DongPinPage', icon: $r('sys.symbol.map') }) }
          // GridItem() { ToolCard({ title: '教科书', targetUrl: 'pages/TextbookPage', icon: $r('sys.symbol.snowflake') }) }
        }
        .columnsTemplate('1fr 1fr')
        // .rowsTemplate('1fr 1fr')
        .columnsGap(8)
        .rowsGap(8)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ bottom: 20 })
  }

  @Builder
  buildCultureSection() {
    Column() {
      Row() {
        Text('🏛️')
          .fontSize(18)
          .margin({ right: 8 })
        Text('文化展示专区')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_secondary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Grid() {
          GridItem() { CultureCard({ title: '东北美食', targetUrl: 'pages/Foods', icon: $r('sys.symbol.celiakeyboard_mechanical') }) }
          GridItem() { CultureCard({ title: '冰雪文化', targetUrl: 'pages/IceSnow', icon: $r('sys.symbol.snowflake') }) }
          GridItem() { CultureCard({ title: '东北旅游', targetUrl: 'pages/TouristPage', icon: $r('sys.symbol.satellite_map_fill') }) }
          GridItem() { CultureCard({ title: '二人转', targetUrl: 'pages/TwoArtPage', icon: $r('sys.symbol.face_smiling_fill') }) }
        }
        .columnsTemplate('1fr 1fr')
        // .rowsTemplate('1fr 1fr')
        .columnsGap(8)
        .rowsGap(8)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ bottom: 20 })
  }

  @Builder
  buildHotRecommendations() {
    Column() {
      Row() {
        Text('🔥')
          .fontSize(18)
          .margin({ right: 8 })
        Text('热门推荐')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Column() {
        HotItem({ 
          title: '每日学习打卡', 
          desc: '坚持学习，赢取丰厚奖励',
          targetUrl: 'pages/StudyPage',
          icon: $r('sys.symbol.calendar_18')
        })
        HotItem({ 
          title: '方言挑战赛', 
          desc: '测试你的东北话水平',
          targetUrl: 'pages/PkArena',
          icon: $r('sys.symbol.bolt_fill')
        })
        HotItem({ 
          title: '美食探索', 
          desc: '了解地道东北美食文化',
          targetUrl: 'pages/Foods',
          icon: $r('sys.symbol.fork_knife')
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ bottom: 20 })
  }

  @Builder
  buildDailyCheckIn() {
    Column() {
      Row() {
        Text('📅')
          .fontSize(18)
          .margin({ right: 8 })
        Text('每日签到')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Column() {
          Text(this.hasCheckedInToday ? '✓' : '○')
            .fontSize(32)
            .fontColor(this.hasCheckedInToday ? $r('app.color.bright_green') : $r('app.color.text_secondary'))
            .margin({ bottom: 8 })
          Text(this.hasCheckedInToday ? '已签到' : '未签到')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)

        Divider()
          .vertical(true)
          .height(60)
          .color($r('app.color.small_card_bg'))

        Column() {
          Text(`${this.consecutiveCheckInDays}`)
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.warm_coral'))
            .margin({ bottom: 4 })
          Text('连续签到')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)

        Divider()
          .vertical(true)
          .height(60)
          .color($r('app.color.small_card_bg'))

        Button(this.hasCheckedInToday ? '已签到' : '立即签到')
          .backgroundColor(this.hasCheckedInToday ? $r('app.color.small_card_bg') : $r('app.color.bright_green'))
          .fontColor(this.hasCheckedInToday ? $r('app.color.text_secondary') : Color.White)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .borderRadius(20)
          .padding({ left: 20, right: 20, top: 10, bottom: 10 })
          .enabled(!this.hasCheckedInToday)
          .onClick(() => {
            this.handleCheckIn();
          })
      }
      .width('100%')
      .padding({ top: 16, bottom: 16 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildAchievements() {
    Column() {
      Row() {
        Text('🏆')
          .fontSize(18)
          .margin({ right: 8 })
        Text('我的成就')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        ForEach(this.achievements, (achievement: Achievement) => {
          Column() {
            Text(achievement.unlocked ? achievement.icon : '🔒')
              .fontSize(32)
              .opacity(achievement.unlocked ? 1 : 0.3)
              .margin({ bottom: 8 })
            Text(achievement.name)
              .fontSize(12)
              .fontColor(achievement.unlocked ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
              .margin({ bottom: 2 })
            Text(achievement.desc)
              .fontSize(10)
              .fontColor($r('app.color.text_secondary'))
          }
          .flexGrow(1)
          .alignItems(HorizontalAlign.Center)
        }, (achievement: Achievement) => achievement.id)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildVoiceLearning() {
    Column() {
      Row() {
        Text('🎤')
          .fontSize(18)
          .margin({ right: 8 })
        Text('语音学习')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Column() {
          Text('🎵')
            .fontSize(36)
            .margin({ bottom: 8 })
          Text('发音练习')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: 4 })
          Text('跟读标准发音')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        .padding(16)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(12)
        .onClick(() => {
          promptAction.showToast({ message: '发音练习功能开发中...' });
        })

        Blank()
          .width(12)

        Column() {
          Text('🔊')
            .fontSize(36)
            .margin({ bottom: 8 })
          Text('听力训练')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: 4 })
          Text('听懂地道东北话')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        .padding(16)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(12)
        .onClick(() => {
          promptAction.showToast({ message: '听力训练功能开发中...' });
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ bottom: 20 })
  }

  @Builder
  buildLearningStats() {
    Column() {
      Row() {
        Text('📈')
          .fontSize(18)
          .margin({ right: 8 })
        Text('学习统计')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Column() {
          Text('本周')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 8 })
          Row() {
            Text('📖')
              .fontSize(16)
              .margin({ right: 4 })
            Text(`${this.learningProgress.studyDays}`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('天')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        .padding(12)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(12)

        Blank()
          .width(8)

        Column() {
          Text('词汇')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 8 })
          Row() {
            Text('📝')
              .fontSize(16)
              .margin({ right: 4 })
            Text(`${this.learningProgress.masteredWords}`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('个')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        .padding(12)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(12)

        Blank()
          .width(8)

        Column() {
          Text('模块')
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .margin({ bottom: 8 })
          Row() {
            Text('✅')
              .fontSize(16)
              .margin({ right: 4 })
            Text(`${this.learningProgress.completedModules}`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('个')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
        }
        .flexGrow(1)
        .alignItems(HorizontalAlign.Center)
        .padding(12)
        .backgroundColor($r('app.color.small_card_bg'))
        .borderRadius(12)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildDailyChallenge() {
    Column() {
      Row() {
        Text('⚡')
          .fontSize(18)
          .margin({ right: 8 })
        Text('每日挑战')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
        Text('3/5')
          .fontSize(14)
          .fontColor($r('app.color.warm_coral'))
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .margin({ bottom: 12 })

      Column() {
        this.buildChallengeItem('学习10个新词汇', true, 'pages/StudyPage')
        this.buildChallengeItem('完成一次场景对话', true, 'pages/DialoguePage')
        this.buildChallengeItem('挑战拼图游戏', true, 'pages/DongPinPage')
        this.buildChallengeItem('阅读一篇文化文章', false, 'pages/Culture')
        this.buildChallengeItem('分享今日学习成果', false, '')
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildChallengeItem(title: string, completed: boolean, targetUrl: string) {
    Row() {
      Text(completed ? '✓' : '○')
        .fontSize(20)
        .fontColor(completed ? $r('app.color.bright_green') : $r('app.color.text_secondary'))
        .margin({ right: 12 })
        .width(24)

      Text(title)
        .fontSize(14)
        .fontColor(completed ? $r('app.color.text_secondary') : $r('app.color.text_primary'))
        .decoration({ type: completed ? TextDecorationType.LineThrough : TextDecorationType.None })
        .flexGrow(1)

      if (!completed) {
        Button('去完成')
          .fontSize(12)
          .fontColor($r('app.color.bright_green'))
          .backgroundColor(Color.Transparent)
          .borderColor($r('app.color.bright_green'))
          .borderWidth(1)
          .borderRadius(12)
          .padding({ left: 12, right: 12, top: 4, bottom: 4 })
          .onClick(() => {
            if (targetUrl && targetUrl.length > 0) {
              router.pushUrl({ url: targetUrl });
            } else {
              promptAction.showToast({ message: '功能开发中...' });
            }
          })
      }
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .opacity(completed ? 0.6 : 1)
  }

  @Builder
  buildHotTopics() {
    Column() {
      Row() {
        Text('🔥')
          .fontSize(18)
          .margin({ right: 8 })
        Text('热门话题')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
        Text('更多')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .onClick(() => {
            router.pushUrl({ url: 'pages/JokePage' });
          })
      }
      .width('100%')
      .margin({ bottom: 12 })

      Column() {
        ForEach(this.hotTopics, (topic: HotTopic) => {
          Row() {
            Text(topic.icon)
              .fontSize(24)
              .margin({ right: 12 })
              .width(32)

            Column() {
              Text(topic.title)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .margin({ bottom: 4 })
              Text(topic.desc)
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
            }
            .flexGrow(1)
            .alignItems(HorizontalAlign.Start)

            Column() {
              Text(`${topic.views}`)
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
              Text('浏览')
                .fontSize(10)
                .fontColor($r('app.color.text_secondary'))
            }
            .alignItems(HorizontalAlign.End)
            .margin({ left: 8 })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.small_card_bg'))
          .borderRadius(12)
          .margin({ bottom: 8 })
          .onClick(() => {
            promptAction.showToast({ message: `查看话题：${topic.title}` });
          })
        }, (topic: HotTopic) => topic.id)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildDialectTest() {
    Column() {
      Row() {
        Text('🎯')
          .fontSize(18)
          .margin({ right: 8 })
        Text('趣味测试')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
      }
      .width('100%')
      .margin({ bottom: 12 })

      Column() {
        Text('测测你的东北话水平')
          .fontSize(14)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 16 })

        Row() {
          Column() {
            Text('🎓')
              .fontSize(32)
              .margin({ bottom: 8 })
            Text('初级测试')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 4 })
            Text('10道基础题')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
          .flexGrow(1)
          .alignItems(HorizontalAlign.Center)
          .padding(16)
          .backgroundColor($r('app.color.small_card_bg'))
          .borderRadius(12)
          .onClick(() => {
            router.pushUrl({ url: 'pages/PkArena' });
          })

          Blank()
            .width(12)

          Column() {
            Text('⭐')
              .fontSize(32)
              .margin({ bottom: 8 })
            Text('高级测试')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 4 })
            Text('20道进阶题')
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
          .flexGrow(1)
          .alignItems(HorizontalAlign.Center)
          .padding(16)
          .backgroundColor($r('app.color.small_card_bg'))
          .borderRadius(12)
          .onClick(() => {
            promptAction.showToast({ message: '高级测试功能开发中...' });
          })
        }
        .width('100%')
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildDialectJokes() {
    Column() {
      Row() {
        Text('😄')
          .fontSize(18)
          .margin({ right: 8 })
        Text('段子精选')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
        Text('更多')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .onClick(() => {
            router.pushUrl({ url: 'pages/JokePage' });
          })
      }
      .width('100%')
      .margin({ bottom: 12 })

      Column() {
        this.buildJokeItem('东北人："你瞅啥？" 外地人："没瞅啥..." 东北人："没瞅啥你瞅我干啥？" 外地人："..."')
        this.buildJokeItem('东北话里的"整"字：整饭（吃饭）、整活儿（干活）、整明白（弄清楚）、整点（来点）...')
        this.buildJokeItem('东北话："这事儿整的！" 普通话："这事儿怎么办？" 翻译：这事儿怎么处理？')
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildJokeItem(content: string) {
    Row() {
      Column() {
        Text(content)
          .fontSize(13)
          .fontColor($r('app.color.text_primary'))
          .lineHeight(20)
      }
      .flexGrow(1)
      .alignItems(HorizontalAlign.Start)

      Row() {
        Text('❤️')
          .fontSize(14)
          .margin({ right: 4 })
        Text(Math.floor(Math.random() * 100 + 20).toString())
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      }
      .margin({ left: 12 })
      .onClick(() => {
        promptAction.showToast({ message: '点赞成功！' });
      })
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.small_card_bg'))
    .borderRadius(12)
    .margin({ bottom: 8 })
    .onClick(() => {
      router.pushUrl({ url: 'pages/JokePage' });
    })
  }

  @Builder
  buildLearningPath() {
    Column() {
      Row() {
        Text('🎯')
          .fontSize(18)
          .margin({ right: 8 })
        Text('今日推荐路线')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .margin({ bottom: 16 })
      
      // 时间线
      Row() {
        ForEach(this.learningNodes, (node: LearningNode, index: number) => {
          Row() {
            // 节点
            Column() {
              // 节点图标
              Column() {
                SymbolGlyph(node.icon)
                  .fontSize(20)
                  .fontColor(
                    node.status === 'completed'
                      ? [ Color.White ]
                      : node.status === 'in_progress'
                        ? [ Color.White ]
                        : [ $r('app.color.text_secondary') ]
                  )
              }
              .width(40)
              .height(40)
              .borderRadius(20)
              .backgroundColor(
                node.status === 'completed' 
                  ? $r('app.color.bright_green')
                  : node.status === 'in_progress'
                    ? $r('app.color.warm_coral')
                    : $r('app.color.small_card_bg')
              )
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .margin({ bottom: 8 })
              .onClick(() => {
                if (node.status !== 'not_started') {
                  router.pushUrl({ url: node.url });
                  this.updateModuleStatus(node.url, 'in_progress');
                }
              })
              
              // 节点名称
              Text(node.name)
                .fontSize(12)
                .fontColor($r('app.color.text_primary'))
                .margin({ bottom: 4 })
              
              // 状态标签
              Text(
                node.status === 'completed' 
                  ? '✓ 完成'
                  : node.status === 'in_progress'
                    ? '进行中'
                    : '未开始'
              )
                .fontSize(10)
                .fontColor(
                  node.status === 'completed' 
                    ? $r('app.color.bright_green')
                    : node.status === 'in_progress'
                      ? $r('app.color.warm_coral')
                      : $r('app.color.text_secondary')
                )
            }
            .alignItems(HorizontalAlign.Center)
            .flexGrow(1)
            
            // 连接线（最后一个节点不显示）
            if (index < this.learningNodes.length - 1) {
              Row() {
                Divider()
                  .color(
                    node.status === 'completed'
                      ? $r('app.color.bright_green')
                      : $r('app.color.small_card_bg')
                  )
                  .strokeWidth(2)
              }
              .width(30)
              .height(2)
              .margin({ top: 20, left: 4, right: 4 })
            }
          }
          .alignItems(VerticalAlign.Top)
          .flexGrow(1)
        }, (node: LearningNode) => node.url)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
  build() {
    Column() {
      // 今日东北话卡片
      Column() {
        // 头部标题
        Row() {
          // 日历图标占位
          Circle()
            .width(20)
            .height(20)
            .fill($r('app.color.text_primary'))
            .margin({ right: 8 })
          Text('今日东北话')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
        .margin({ bottom: 16 })
        .padding(3)
        .border( {width:3 , color : $r('app.color.text_primary')})
        .borderRadius(16)

        // 方言词汇
        Text(this.dailyWord || '——')
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 7 })

        // 拼音
        Text(this.dailyPinyin || '')
          .fontSize(14)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 7 })

        // 释义
        Text(this.dailyMeaning || '')
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 16 })

        // 示例句子卡片
        Column() {
          Text(this.dailyExample && this.dailyExample.length > 0 ? `"${this.dailyExample}"` : '')
            .fontSize(16)
            .fontColor($r('app.color.text_secondary'))
            .textAlign(TextAlign.Start)
            .lineHeight(20)
        }
        .backgroundColor($r('app.color.small_card_bg'))
        .padding(10)
        .borderRadius(12)
        .margin({ bottom: 16 })
        .width('100%')

        // 操作按钮
        Row() {
          Button('开始学习')
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_secondary'))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .borderRadius(20)
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .flexGrow(1)
            .onClick(() => { router.pushUrl({ url: 'pages/StudyPage' }); })
          Button('去练一练')
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_secondary'))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .borderRadius(20)
            .margin({ left: 12 })
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })
            .flexGrow(1)
            .onClick(() => { router.pushUrl({ url: 'pages/DialoguePage' }); })
        }
        .width('100%')

      }
      .backgroundColor($r('app.color.card_bg'))
      .padding(18)
      .margin({ left: 16, right: 16, top: 16, bottom: 20 })
      .borderRadius(16)
      .shadow({ radius: 8, color: '#10000000', offsetX: 0, offsetY: 2 })
      .width('100%')

      Scroll() {
        Column() {

          // 核心功能模块
          this.buildCoreFeatures()

          // 学习拓展专区
          this.buildLearningTools()

          // 文化展示专区
          this.buildCultureSection()

          // // 东北话段子精选
          // this.buildDialectJokes()

          Blank()
            .height(100)
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .backgroundColor(Color.Transparent)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .expandSafeArea()
    .backgroundColor($r('app.color.section_bg'))
  }
}

@Component
struct FeatureCard {
  @Prop title: string = '';
  @Prop targetUrl: string = '';
  @Prop icon: Resource = $r('sys.symbol.face_smiling_fill');

  build() {
    Column() {
      SymbolGlyph(this.icon)
        .fontSize(24)
        .margin({ bottom: 8 })
        .fontColor(['#FFECD2B7'])

      Text(this.title)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .height(72)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(100)
    .shadow({ radius: 3, color: '#0F000000', offsetX: 0, offsetY: 1 })
    .onClick(() => {
      if (this.targetUrl && this.targetUrl.length > 0) {
        router.pushUrl({ url: this.targetUrl });
      }
    })
  }
}

@Component
struct CultureCard {
  @Prop title: string = '';
  @Prop targetUrl: string = '';
  @Prop icon: Resource = $r('sys.symbol.face_smiling_fill');

  build() {
    Column() {
      SymbolGlyph(this.icon)
        .fontSize(24)
        .margin({ bottom: 8 })
        .fontColor(['#FFECD2B7'])
      Text(this.title)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .height(100)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('app.color.CultureCard_bg'))
    .borderRadius(20)
    .shadow({ radius: 3, color: '#0F000000', offsetX: 0, offsetY: 1 })
    .onClick(() => { if (this.targetUrl && this.targetUrl.length > 0) { router.pushUrl({ url: this.targetUrl }); } })
  }
}

@Component
struct GameCard {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop targetUrl: string = '';
  @Prop icon: Resource = $r('sys.symbol.face_smiling_fill');
  @Prop color: Resource = $r('app.color.card_bg');

  build() {
    Column() {
      Row() {
        Column() {
          SymbolGlyph(this.icon)
            .fontSize(28)
            .fontColor([Color.White])
        }
        .width(50)
        .height(50)
        .backgroundColor(this.color)
        .borderRadius(25)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 12 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)

      Column() {
        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 4 })
        Text(this.subtitle)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
    .onClick(() => {
      if (this.targetUrl && this.targetUrl.length > 0) {
        router.pushUrl({ url: this.targetUrl });
      }
    })
  }
}

@Component
struct ToolCard {
  @Prop title: string = '';
  @Prop targetUrl: string = '';
  @Prop icon: Resource = $r('sys.symbol.face_smiling_fill');

  build() {
    Column() {
      SymbolGlyph(this.icon)
        .fontSize(22)
        .margin({ bottom: 8 })
        .fontColor(['#FFECD2B7'])
      Text(this.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .height(80)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .shadow({ radius: 3, color: '#0F000000', offsetX: 0, offsetY: 1 })
    .onClick(() => {
      if (this.targetUrl && this.targetUrl.length > 0) {
        router.pushUrl({ url: this.targetUrl });
      }
    })
  }
}

@Component
struct HotItem {
  @Prop title: string = '';
  @Prop desc: string = '';
  @Prop targetUrl: string = '';
  @Prop icon: Resource = $r('sys.symbol.face_smiling_fill');

  build() {
    Row() {
      Column() {
        SymbolGlyph(this.icon)
          .fontSize(24)
          .fontColor([$r('app.color.warm_coral')])
      }
      .width(48)
      .height(48)
      .backgroundColor($r('app.color.small_card_bg'))
      .borderRadius(24)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ right: 12 })

      Column() {
        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ bottom: 4 })
        Text(this.desc)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      }
      .flexGrow(1)
      .alignItems(HorizontalAlign.Start)

      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(16)
        .fontColor([$r('app.color.text_secondary')])
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(12)
    .margin({ bottom: 8 })
    .shadow({ radius: 2, color: '#10000000', offsetX: 0, offsetY: 1 })
    .onClick(() => {
      if (this.targetUrl && this.targetUrl.length > 0) {
        router.pushUrl({ url: this.targetUrl });
      }
    })
  }
}

