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
  
  private dataPreferences: preferences.Preferences | null = null;

  aboutToAppear() {
    this.loadDailyDialectFromJson();
    this.initLearningData();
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
    .margin({ left: 16, right: 16, bottom: 16 })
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
    .margin({ left: 16, right: 16, bottom: 16 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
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
    .margin({ left: 16, right: 16, bottom: 20 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
  build() {
    Column() {
      Scroll() {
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

          // 分享弹层
          if (this.showSharePanel) {
            Column() {
              Text('分享到')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .margin({ bottom: 12 })

              Row() {
                Button('微信好友')
                  .backgroundColor($r('app.color.card_bg'))
                  .fontColor($r('app.color.text_primary'))
                  .borderRadius(16)
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  .onClick(() => this.shareTo('微信好友'))

                Button('朋友圈')
                  .backgroundColor($r('app.color.card_bg'))
                  .fontColor($r('app.color.text_primary'))
                  .borderRadius(16)
                  .margin({ left: 12 })
                  .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                  .onClick(() => this.shareTo('朋友圈'))
              }

              Button('取消')
                .backgroundColor($r('app.color.small_card_bg'))
                .fontColor($r('app.color.text_secondary'))
                .borderRadius(16)
                .margin({ top: 12 })
                .padding({ left: 16, right: 16, top: 10, bottom: 10 })
                .onClick(() => { this.showSharePanel = false })
            }
            .width('100%')
            .padding(16)
            .backgroundColor($r('app.color.CultureCard_bg'))
            .borderRadius(16)
            .margin({ top: 12 })
          }
          }
          .backgroundColor($r('app.color.card_bg'))
          .padding(18)
          .margin({ left: 16, right: 16, top: 16, bottom: 20 })
          .borderRadius(16)
          .shadow({ radius: 8, color: '#10000000', offsetX: 0, offsetY: 2 })
          .width('100%')

          // 学习概览卡片
          this.buildLearningOverview()
          
          // 继续学习按钮
          if (this.learningProgress.lastModule) {
            this.buildContinueLearning()
          }
          
          // 今日推荐路线
          this.buildLearningPath()

          // // 用户信息卡片
          // Row() {
          //   // 头像
          //   Circle()
          //     .width(50)
          //     .height(50)
          //     .fill($r('app.color.bright_green'))
          //     .margin({ right: 12 })
          //   Column() {
          //     Text('东北小可爱')
          //       .fontSize(16)
          //       .fontWeight(FontWeight.Bold)
          //       .fontColor($r('app.color.text_primary'))
          //       .margin({ bottom: 4 })
          //     Text('东北话等级: LEVEL 2')
          //       .fontSize(12)
          //       .fontColor($r('app.color.text_primary'))
          //       .margin({ bottom: 8 })
          //     Progress({ value: 60 })
          //       .width(120)
          //       .height(6)
          //       .color($r('app.color.bright_green'))
          //       .backgroundColor($r('app.color.light_green'))
          //   }
          //   .alignItems(HorizontalAlign.Start)
          //   .flexGrow(1)
          //   // 星星图标
          //   Text('⭐')
          //     .fontSize(16)
          // }
          // .backgroundColor($r('app.color.cheerful_yellow'))
          // .padding(18)
          // .margin({ left: 16, right: 16, bottom: 16 })
          // .borderRadius(16)
          // .border({ width: 1, color: $r('app.color.light_green') })
          // .width('100%')

          Column(){
              Grid() {
              GridItem() { FeatureCard({ title: '方言词典',  targetUrl: 'pages/Dictionary',  icon: $r('sys.symbol.doc_text_badge_magnifyingglass') }) }
              GridItem() { FeatureCard({ title: '场景对话',  targetUrl: 'pages/DialoguePage', icon: $r('sys.symbol.person_2_fill') }) }
              GridItem() { FeatureCard({ title: '歇后语乐园', targetUrl: 'pages/IdiomPage',    icon: $r('sys.symbol.book') }) }
              GridItem() { FeatureCard({ title: '东北美食',  targetUrl: 'pages/Foods',       icon: $r('sys.symbol.fork_knife') }) }
              GridItem() { FeatureCard({ title: '文化长廊',  targetUrl: 'pages/Culture',     icon: $r('sys.symbol.flower') }) }
              GridItem() { FeatureCard({ title: '东北段子',  targetUrl: 'pages/JokePage',    icon: $r('sys.symbol.face_smiling_fill') }) }
            }
            .columnsTemplate('1fr 1fr')
            .rowsTemplate('1fr 1fr 1fr')
            .columnsGap(8)
            .rowsGap(8)
          }
          .height(260)
          .margin({ top : 20, bottom: 25 })

          // 文化展示专区
          Column() {
            // 标题行
            Row() {
              Row() {
                SymbolGlyph($r('sys.symbol.flower'))
                  .fontSize(18)
                  .margin({ right: 8 })
                  .fontWeight(FontWeight.Bold)
                  .fontColor([$r('app.color.text_secondary')])
                Text('文化展示专区')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_secondary'))
              }
            }
            .width('100%')
            .margin({ top : 20, bottom: 10 })

            // 分割线
            Divider()
              .color($r('app.color.text_secondary'))
              .strokeWidth(1)
              .margin({ bottom: 20 })

            // 文化卡片
            Row() {
              Grid(){
                GridItem(){ CultureCard({ title: '东北话历史', targetUrl: 'pages/HistoryPage', icon: $r('sys.symbol.celiakeyboard_mechanical')  })}
                GridItem(){ CultureCard({ title: '冰雪文化',   targetUrl: 'pages/Culture',     icon: $r('sys.symbol.snowflake')  })}
                GridItem(){ CultureCard({ title: '东北旅游',   targetUrl: 'pages/Culture',     icon: $r('sys.symbol.satellite_map_fill')  })}
              }
              .columnsTemplate('1fr 1fr 1fr')
              .rowsGap(8)
              .columnsGap(8)
            }
          }
          // .padding({ left: 16, right: 16, bottom: 20 })
        }
        .width('100%')
        //.backgroundColor($r('app.color.section_bg'))
        .backgroundColor(Color.Transparent)
        .padding({ left: 16, right: 16})
        .expandSafeArea()
      }
      .expandSafeArea()

      }
      .width('100%')
      .height('100%')
      .expandSafeArea()
      // .backgroundColor($r('app.color.section_bg'))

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

