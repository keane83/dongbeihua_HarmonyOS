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

// 定义词汇墙项目接口
interface WallItem {
  word: string;
  x: number;
  y: number;
  size: number;
  rotation: number;
  color: string;
}

// 定义层级接口
interface Layer {
  size: number;
  count: number;
}

@Entry
@Component
export struct DialectWall {
  @State words: DialectWord[] = [];
  @State wallItems: WallItem[] = [];
  @State isLoading: boolean = true;
  @State showSettings: boolean = false;
  @State fontSize: number = 16;
  @State density: number = 0.8;

  // 颜色方案
  private colors = [
    '#E66E2203',
    '#E66E2203',
    '#E66E2203',
    '#E66E2203',
    '#E66E2203',
    '#E66E2203'
  ];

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
      
      this.words = data.words;
      this.isLoading = false;
      this.generateWall();
    } catch (error) {
      console.error('加载数据失败:', error);
      this.isLoading = false;
    }
  }

  // 生成方言墙
  generateWall() {
    const items: WallItem[] = [];
    // 调整容器宽度和高度，以匹配Stack的实际可用区域
    // 假设屏幕宽度为360vp，父Column左右padding 16vp，Stack左右padding 10vp
    // 实际可用宽度 = 360 - 16*2 - 10*2 = 308vp
    // Stack高度为500vp，上下padding 10vp
    // 实际可用高度 = 500 - 10*2 = 480vp
    const containerWidth = 308; // 容器宽度 (调整为Stack内部可用宽度)
    const containerHeight = 480; // 容器高度 (调整为Stack内部可用高度)
    const minSize = 14;
    const maxSize = 22;
    const minSpacing = 40; // 最小间距 (增加，提供更大缓冲)
    
    // 根据密度调整词汇数量
    const wordCount = Math.floor(this.words.length * this.density);
    const selectedWords = this.words.slice(0, wordCount);
    
    // 使用分层布局算法
    const layers: Layer[] = [
      { size: maxSize, count: Math.floor(wordCount * 0.1) }, // 大词汇层
      { size: minSize + (maxSize - minSize) * 0.7, count: Math.floor(wordCount * 0.3) }, // 中等词汇层
      { size: minSize + (maxSize - minSize) * 0.4, count: Math.floor(wordCount * 0.6) } // 小词汇层
    ];
    
    let wordIndex = 0;
    
    layers.forEach((layer, layerIndex) => {
      for (let i = 0; i < layer.count && wordIndex < selectedWords.length; i++) {
        let attempts = 0;
        let placed = false;
        
        while (attempts < 200 && !placed) {
          // 根据层级调整位置范围，增加安全边距
          const margin = 40 + layerIndex * 25; // 增加基础边距
          const safePadding = 25; // 额外的安全边距，防止文字边缘溢出
          const x = Math.random() * (containerWidth - margin * 2 - safePadding) + margin + safePadding / 2;
          const y = Math.random() * (containerHeight - margin * 2 - safePadding) + margin + safePadding / 2;
          
          const size = layer.size;
          const rotation = (Math.random() - 0.5) * 15; // 减少旋转角度
          const color = this.colors[Math.floor(Math.random() * this.colors.length)];
          
          // 检查是否与已有项目重叠，增加额外缓冲
          const overlap = items.some(item => {
            const distance = Math.sqrt(Math.pow(x - item.x, 2) + Math.pow(y - item.y, 2));
            const requiredDistance = (size + item.size) / 2 + minSpacing + 15; // 增加额外缓冲，更宽松地判断重叠
            return distance < requiredDistance;
          });
          
          if (!overlap) {
            items.push({
              word: selectedWords[wordIndex].word,
              x: x,
              y: y,
              size: size,
              rotation: rotation,
              color: color
            });
            placed = true;
            wordIndex++;
          }
          attempts++;
        }
      }
    });
    
    // 处理剩余词汇
    while (wordIndex < selectedWords.length) {
      let attempts = 0;
      let placed = false;
      
      while (attempts < 100 && !placed) {
        const safePadding = 30; // 安全边距
        const x = Math.random() * (containerWidth - safePadding * 2) + safePadding;
        const y = Math.random() * (containerHeight - safePadding * 2) + safePadding;
        const size = minSize + Math.random() * (maxSize - minSize);
        const rotation = (Math.random() - 0.5) * 10;
        const color = this.colors[Math.floor(Math.random() * this.colors.length)];
        
        const overlap = items.some(item => {
          const distance = Math.sqrt(Math.pow(x - item.x, 2) + Math.pow(y - item.y, 2));
          const requiredDistance = (size + item.size) / 2 + minSpacing + 15; // 增加额外缓冲
          return distance < requiredDistance;
        });
        
        if (!overlap) {
          items.push({
            word: selectedWords[wordIndex].word,
            x: x,
            y: y,
            size: size,
            rotation: rotation,
            color: color
          });
          placed = true;
          wordIndex++;
        }
        attempts++;
      }
      
      if (!placed) {
        wordIndex++; // 跳过无法放置的词汇
      }
    }
    
    this.wallItems = items;
  }

  // 重新生成方言墙
  regenerateWall() {
    this.generateWall();
  }

  // 切换设置面板
  toggleSettings() {
    this.showSettings = !this.showSettings;
  }

  // 调整字体大小
  adjustFontSize(value: number) {
    this.fontSize = Math.max(12, Math.min(28, this.fontSize + value));
    this.generateWall();
  }

  // 调整密度
  adjustDensity(value: number) {
    this.density = Math.max(0.3, Math.min(1.0, this.density + value));
    this.generateWall();
  }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()
      
      if (this.isLoading) {
        this.buildLoadingScreen()
      } else {
        // 方言墙内容
        this.buildWallContent()
        
        // 设置面板
        // if (this.showSettings) {
        //   this.buildSettingsPanel()
        // }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.section_bg'))
    // .backgroundColor($r('app.color.card_bg'))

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

      Text('方言墙')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)

      // Button('⚙️')
      //   .fontSize(20)
      //   .fontColor($r('app.color.text_primary'))
      //   .backgroundColor(Color.Transparent)
      //   .onClick(() => this.toggleSettings())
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
      Text('生成方言墙中...')
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .height(200)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }


  @Builder
  buildWallContent() {
    Column() {
      Column() {
        Column() {
          // 中央标题
          Column() {
            Text('我 爱 大 东 北')
              .fontSize(34)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .textAlign(TextAlign.Center)
              .margin({ bottom: 8 })


            Text('LOVE DONGBEI')
              .fontSize(14)
              .fontColor($r('app.color.text_primary'))
              .textAlign(TextAlign.Center)
          }
          .margin({ bottom: 10 })

          // 方言墙容器
          Column() {
            // 方言词汇
            Column() {
              ForEach(this.wallItems, (item: WallItem) => {
                Text(item.word)
                  .fontSize(item.size)
                  .fontColor(item.color)
                  .fontWeight(FontWeight.Medium)
                  .position({ x: item.x, y: item.y })
                  .rotate({ angle: item.rotation })
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .border({color : $r('app.color.text_secondary'), width : 2})
                  .onClick(() => {
                    // 点击词汇显示详情
                    promptAction.showToast({ message: `${item.word} - 点击查看详情` });
                  })
              })
            }

          }
          .width('100%')
          .height(500)
          .padding(25) // 添加内边距，为文字提供安全区域
          .margin({ bottom: 15 })
          .backgroundColor($r('app.color.small_card_bg'))
          // .backgroundImage($r('app.media.wall_background'))
          .borderRadius(20)

        }
        .width('100%')
        .padding(16)
        // .backgroundColor($r('app.color.card_bg'))
        .backgroundImage($r('app.media.leaf3'))
        .margin(10)
        .borderRadius(20)

        // 操作按钮
        Row() {
          Button('重新生成')
            .backgroundColor($r('app.color.small_card_bg'))
            .fontColor($r('app.color.text_secondary'))
            .border({color : $r('app.color.text_secondary'), width:2})
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .borderRadius(25)
            .padding({
              left: 24,
              right: 24,
              top: 12,
              bottom: 12
            })
            .onClick(() => this.regenerateWall())

          // Button('保存图片')
          //   .backgroundColor($r('app.color.small_card_bg'))
          //   .fontColor($r('app.color.text_secondary'))
          //   .border({color : $r('app.color.text_secondary'), width:2})
          //   .fontSize(16)
          //   .fontWeight(FontWeight.Medium)
          //   .borderRadius(25)
          //   .margin({ left: 16 })
          //   .padding({
          //     left: 24,
          //     right: 24,
          //     top: 12,
          //     bottom: 12
          //   })
          //   .onClick(() => {
          //     promptAction.showToast({ message: '保存功能开发中...' });
          //   })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .margin({ bottom: 20 })
      }
    }
    .width('100%')
    .height('100%')
    .margin({top: 20})
  }

  @Builder
  buildSettingsPanel() {
    Column() {
      Text('设置')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 16 })

      // 字体大小调节
      Row() {
        Text('字体大小')
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .flexGrow(1)
        
        Button('-')
          .width(40)
          .height(40)
          .backgroundColor($r('app.color.small_card_bg'))
          .fontColor($r('app.color.text_secondary'))
          .borderRadius(20)
          .onClick(() => this.adjustFontSize(-2))
        
        Text(`${this.fontSize}`)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 16, right: 16 })
        
        Button('+')
          .width(40)
          .height(40)
          .backgroundColor($r('app.color.small_card_bg'))
          .fontColor($r('app.color.text_secondary'))
          .borderRadius(20)
          .onClick(() => this.adjustFontSize(2))
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 密度调节
      Row() {
        Text('词汇密度')
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .flexGrow(1)
        
        Button('-')
          .width(40)
          .height(40)
          .backgroundColor($r('app.color.small_card_bg'))
          .fontColor($r('app.color.text_secondary'))
          .borderRadius(20)
          .onClick(() => this.adjustDensity(-0.1))
        
        Text(`${Math.round(this.density * 100)}%`)
          .fontSize(16)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 16, right: 16 })
        
        Button('+')
          .width(40)
          .height(40)
          .backgroundColor($r('app.color.small_card_bg'))
          .fontColor($r('app.color.text_secondary'))
          .borderRadius(20)
          .onClick(() => this.adjustDensity(0.1))
      }
      .width('100%')
      .margin({ bottom: 20 })

      Button('关闭')
        .width('100%')
        .height(40)
        .backgroundColor($r('app.color.text_secondary'))
        .fontColor('#FFFFFF')
        .fontSize(16)
        .borderRadius(20)
        .onClick(() => this.toggleSettings())
    }
    .width('100%')
    .padding(20)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin(16)
    .shadow({ radius: 8, color: '#10000000', offsetX: 0, offsetY: 2 })
  }
}
