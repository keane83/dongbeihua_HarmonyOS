import router from '@ohos.router';
import preferences from '@ohos.data.preferences';

interface LearningProgressProfile {
  studyDays: number;
  masteredWords: number;
  completedModules: number;
  lastModuleName: string;
}

interface AchievementItem {
  id: string;
  title: string;
  desc: string;
  unlocked: boolean;
}

interface FootprintItem {
  date: string;
  title: string;
  detail: string;
}

@Entry
@Component
export struct MyProfile {
  @State level: number = 1;
  @State exp: number = 0;
  @State nextLevelExp: number = 50;
  @State levelTitle: string = 'Level 1 东北萌新';
  @State expProgress: number = 0;

  @State progress: LearningProgressProfile = {
    studyDays: 0,
    masteredWords: 0,
    completedModules: 0,
    lastModuleName: ''
  };

  @State achievements: AchievementItem[] = [];
  @State footprints: FootprintItem[] = [];

  private dataPreferences: preferences.Preferences | null = null;

  aboutToAppear() {
    this.initProfileData();
  }

  async initProfileData() {
    try {
      const context = getContext(this) as Context;
      this.dataPreferences = await preferences.getPreferences(context, 'learning_data');
      await this.loadProgressFromPreferences();
      this.calcLevelAndAchievements();
      this.buildFootprints();
    } catch (err) {
      console.error('初始化我的东北话数据失败:', err);
    }
  }

  async loadProgressFromPreferences() {
    if (!this.dataPreferences) {
      return;
    }
    try {
      const studyDays = await this.dataPreferences.get('totalStudyDays', 0) as number;
      const masteredWords = await this.dataPreferences.get('masteredWords', 0) as number;
      const completedModules = await this.dataPreferences.get('completedModules', 0) as number;
      const lastModuleName = await this.dataPreferences.get('lastModuleName', '') as string;

      this.progress = {
        studyDays: studyDays,
        masteredWords: masteredWords,
        completedModules: completedModules,
        lastModuleName: lastModuleName
      };
    } catch (err) {
      console.error('加载我的东北话进度失败:', err);
    }
  }

  calcLevelAndAchievements() {
    const expValue: number = this.progress.masteredWords + this.progress.completedModules * 20;
    this.exp = expValue;

    let level: number = 1;
    let title: string = 'Level 1 东北萌新';
    let curBase: number = 0;
    let nextBase: number = 50;

    if (expValue >= 200) {
      level = 4;
      title = 'Level 4 东北话大拿';
      curBase = 200;
      nextBase = 400;
    } else if (expValue >= 120) {
      level = 3;
      title = 'Level 3 老铁级';
      curBase = 120;
      nextBase = 200;
    } else if (expValue >= 50) {
      level = 2;
      title = 'Level 2 小城老乡';
      curBase = 50;
      nextBase = 120;
    }

    this.level = level;
    this.levelTitle = title;
    this.nextLevelExp = nextBase;

    let ratio: number = 0;
    if (nextBase > curBase) {
      ratio = (expValue - curBase) / (nextBase - curBase);
    }
    if (ratio < 0) {
      ratio = 0;
    }
    if (ratio > 1) {
      ratio = 1;
    }
    this.expProgress = ratio;

    const oneDayTenWords: boolean = this.progress.masteredWords >= 10;
    const keepSevenDays: boolean = this.progress.studyDays >= 7;
    const foodAllDone: boolean = this.progress.completedModules >= 3;

    this.achievements = [
      {
        id: 'words_10',
        title: '一天学满 10 个词',
        desc: '单日掌握 10 个以上东北话词汇',
        unlocked: oneDayTenWords
      },
      {
        id: 'checkin_7',
        title: '连续打卡 7 天',
        desc: '一周内坚持每天学习东北话',
        unlocked: keepSevenDays
      },
      {
        id: 'food_all',
        title: '东北吃货王',
        desc: '完成所有东北美食分类学习',
        unlocked: foodAllDone
      }
    ];
  }

  buildFootprints() {
    const items: FootprintItem[] = [];
    const today: Date = new Date();
    const dateStr: string =
      `${today.getFullYear()}-${today.getMonth() + 1}-${today.getDate()}`;

    if (this.progress.masteredWords > 0) {
      items.push({
        date: dateStr,
        title: '词汇学习',
        detail: `已累计掌握 ${this.progress.masteredWords} 个东北话词汇`
      });
    }

    if (this.progress.completedModules > 0) {
      items.push({
        date: dateStr,
        title: '模块挑战',
        detail: `已通关 ${this.progress.completedModules} 个学习模块`
      });
    }

    if (this.progress.lastModuleName && this.progress.lastModuleName.length > 0) {
      items.push({
        date: dateStr,
        title: '最近学习',
        detail: `上次学习模块：${this.progress.lastModuleName}`
      });
    }

    if (items.length === 0) {
      items.push({
        date: dateStr,
        title: '还没有学习记录',
        detail: '今天可以从“词汇学习”或首页推荐路线开始体验东北话'
      });
    }

    this.footprints = items;
  }

  build() {
    Column() {
      this.buildHeader()

      Scroll() {
        Column() {
          this.buildLevelCard()
          this.buildAchievementWall()
          this.buildFootprintTimeline()
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 16 })
      }
      .width('100%')
      .height('100%')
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

      Text('我的东北话')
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
  buildLevelCard() {
    Column() {
      Text(this.levelTitle)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 8 })

      Text(`经验值：${this.exp} / ${this.nextLevelExp}`)
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 12 })

      Row() {
        Row()
          .width(this.expProgress * 100 + '%')
          .height(8)
          .backgroundColor($r('app.color.bright_green'))
          .borderRadius(4)
      }
      .width('100%')
      .height(8)
      .backgroundColor($r('app.color.small_card_bg'))
      .borderRadius(4)
      .margin({ bottom: 12 })

      Text(`本周学习天数：${this.progress.studyDays} 天`)
        .fontSize(12)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ top: 16, bottom: 16 })
    .shadow({ radius: 4, color: '#10000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildAchievementWall() {
    Column() {
      Row() {
        Text('🏅')
          .fontSize(20)
          .margin({ right: 8 })
        Text('成就勋章')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .margin({ bottom: 12 })

      ForEach(this.achievements, (item: AchievementItem) => {
        Row() {
          Column() {
            Text(item.unlocked ? '✨' : '🔒')
              .fontSize(20)
              .margin({ right: 8 })
          }
          .alignItems(HorizontalAlign.Center)

          Column() {
            Text(item.title)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(item.unlocked ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
            Text(item.desc)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
          }
          .flexGrow(1)
        }
        .width('100%')
        .padding({ top: 8, bottom: 8 })
      }, (item: AchievementItem) => item.id)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 16 })
    .shadow({ radius: 4, color: '#08000000', offsetX: 0, offsetY: 2 })
  }

  @Builder
  buildFootprintTimeline() {
    Column() {
      Row() {
        Text('📅')
          .fontSize(20)
          .margin({ right: 8 })
        Text('学习足迹')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .margin({ bottom: 12 })

      ForEach(this.footprints, (item: FootprintItem, index: number) => {
        Row() {
          Column() {
            Text(item.date)
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .margin({ bottom: 4 })

            Text(item.title)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 4 })

            Text(item.detail)
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
          }
          .flexGrow(1)
        }
        .width('100%')
        .padding({ top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor(index % 2 === 0 ? $r('app.color.small_card_bg') : Color.Transparent)
      }, (item: FootprintItem) => item.date + '_' + item.title)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .shadow({ radius: 4, color: '#08000000', offsetX: 0, offsetY: 2 })
  }
}


