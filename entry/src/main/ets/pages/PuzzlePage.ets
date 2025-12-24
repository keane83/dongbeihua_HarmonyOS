/*
 * Copyright (c) 2022-2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { mediaquery } from '@kit.ArkUI';
import { emitter } from '@kit.BasicServicesKit';
import router from '@ohos.router';
import GameRules from '../model/GameRules';
import PictureItem from '../model/PictureItem';
import ImageModel from '../model/ImageModel';
import { CommonConstants as Common } from '../common/CommonConstants';
import { hilog } from '@kit.PerformanceAnalysisKit';

@Entry
@Component
struct PuzzlePage {
  @State picResource: Resource = $r('app.media.pintu1')
  
  // 图片资源映射数组（pintu1 到 pintu31）
  private picResourceMap: Resource[] = [
    $r('app.media.pintu1'),
    $r('app.media.pintu2'),
    $r('app.media.pintu3'),
    $r('app.media.pintu4'),
    $r('app.media.pintu5'),
    $r('app.media.pintu6'),
    $r('app.media.pintu7'),
    $r('app.media.pintu8'),
    $r('app.media.pintu9'),
    $r('app.media.pintu10'),
    $r('app.media.pintu11'),
    $r('app.media.pintu12'),
    $r('app.media.pintu13'),
    $r('app.media.pintu14'),
    $r('app.media.pintu15'),
    $r('app.media.pintu16'),
    $r('app.media.pintu17'),
    $r('app.media.pintu18'),
    $r('app.media.pintu19'),
    $r('app.media.pintu20'),
    $r('app.media.pintu21'),
    $r('app.media.pintu22'),
    $r('app.media.pintu23'),
    $r('app.media.pintu24'),
    $r('app.media.pintu25'),
    $r('app.media.pintu26'),
    $r('app.media.pintu27'),
    $r('app.media.pintu28'),
    $r('app.media.pintu29'),
    $r('app.media.pintu30'),
    $r('app.media.pintu31')
  ];
  @State numArray: PictureItem[] = [];
  @State @Watch('onTimeOver') gameTime: number = Common.GAME_TIME;
  @State isLand: boolean = false;
  @StorageLink('isGameStart') isGameStart: boolean = false;
  private listener = this.getUIContext().getMediaQuery().matchMediaSync('screen and (min-aspect-ratio: 1.5) or (orientation: landscape)');
  private hostContext: Context = this.getUIContext().getHostContext() as Context;
  private ImageModel: ImageModel = new ImageModel(this.hostContext);
  private game: GameRules = new GameRules();
  private timer: number = -1;
  private isRefresh: boolean = false;

  onLand = (mediaQueryResult: mediaquery.MediaQueryResult) => {
    hilog.info(0x0000, Common.TAG, `[eTSMediaQuery.Index]onLand: mediaQueryResult.matches=${mediaQueryResult.matches}`);
    this.isLand = mediaQueryResult.matches;
  };
  over = () => {
    hilog.info(0x0000, Common.TAG, 'emitter on , eventID = 0');
    for (let i = Common.ZERO; i < Common.LOOP; i++) {
      this.numArray[i].index = i;
    }
    this.gameOver();
  };
  timeEnd = () => {
    hilog.info(0x0000, Common.TAG, 'emitter on , eventID = 1');
    this.gameTime = Common.ZERO;
  };

  async aboutToAppear() {
    hilog.info(0x0000, Common.TAG, 'raw--aboutToAppear START');
    
    // 从路由参数中获取图片索引
    const params: ESObject = router.getParams() as ESObject;
    if (params && params['picIndex']) {
      const picIndex: number = params['picIndex'] as number;
      hilog.info(0x0000, Common.TAG, `raw--aboutToAppear: Received picIndex = ${picIndex}`);
      // 根据索引设置图片资源（索引从1开始，数组从0开始）
      if (picIndex >= 1 && picIndex <= 31) {
        this.picResource = this.picResourceMap[picIndex - 1];
        hilog.info(0x0000, Common.TAG, `raw--aboutToAppear: Set picResource to pintu${picIndex}`);
      } else {
        hilog.warn(0x0000, Common.TAG, `raw--aboutToAppear: Invalid picIndex ${picIndex}, using default`);
      }
    } else {
      hilog.info(0x0000, Common.TAG, 'raw--aboutToAppear: No picIndex param, using default');
    }
    
    hilog.info(0x0000, Common.TAG, 'raw--aboutToAppear: Setting up listener');
    this.listener.on('change', this.onLand);
    hilog.info(0x0000, Common.TAG, 'raw--aboutToAppear: Setting up emitter');
    // Test case. The game is simulated successfully.
    emitter.on({ eventId: Common.ZERO, priority: Common.ZERO }, this.over);
    // Test case. End of simulation time.
    emitter.on({ eventId: Common.ONE, priority: Common.ZERO }, this.timeEnd);
    hilog.info(0x0000, Common.TAG, 'raw--aboutToAppear END');
    hilog.info(0x0000, Common.TAG, 'raw--aboutToAppear: Page ready, waiting for button click');

    this.loadIconPuzzle();
  }

  onTimeOver() {
    if (this.gameTime === Common.ZERO) {
      this.isGameStart = false;
      this.getUIContext().showAlertDialog({ message: 'TimeOver' });
      clearInterval(this.timer);
    }
  }

  async loadIconPuzzle() {
    hilog.info(0x0000, Common.TAG, 'raw--loadIconPuzzle START: Button clicked');
    this.isRefresh = true;
    this.numArray = [];
    try {
      hilog.info(0x0000, Common.TAG, 'raw--loadIconPuzzle Step1: Getting resource ID');
      let resourceId = this.picResource.id;
      hilog.info(0x0000, Common.TAG, `raw--loadIconPuzzle Step2: resourceId = ${resourceId}`);
      hilog.info(0x0000, Common.TAG, 'raw--loadIconPuzzle Step3: Calling splitPicFromResource...');
      this.numArray = await this.ImageModel.splitPicFromResource(resourceId);
      hilog.info(0x0000, Common.TAG, `raw--loadIconPuzzle Step4: splitPicFromResource returned, numArray length = ${this.numArray.length}`);
      if (this.numArray.length > 0) {
        hilog.info(0x0000, Common.TAG, `raw--loadIconPuzzle Step5: First piece has pixelMap: ${this.numArray[0].pixelMap ? 'yes' : 'no'}`);
      } else {
        hilog.error(0x0000, Common.TAG, 'raw--loadIconPuzzle ERROR: numArray is empty!');
      }
    } catch (err) {
      hilog.error(0x0000, Common.TAG, `raw--loadIconPuzzle ERROR: ${JSON.stringify(err)}`);
    }
    this.init();
    this.isGameStart = false;
    this.isRefresh = false;
    hilog.info(0x0000, Common.TAG, 'raw--loadIconPuzzle END');
  }

  init() {
    this.gameTime = Common.GAME_TIME;
    clearInterval(this.timer);
  }

  gameOver() {
    let count = Common.ZERO;
    for (let i = Common.ZERO; i < Common.LOOP; i++) {
      if (this.numArray[i].index === i) {
        count++;
      } else {
        count = Common.ZERO;
        break;
      }
    }
    if (count === Common.LOOP) {
      this.isGameStart = false;
      this.getUIContext().showAlertDialog({ message: $r('app.string.congratulations') });
      clearInterval(this.timer);
      this.gameTime = Common.GAME_TIME;
    }
  }

  start() {
    this.init();
    this.timer = setInterval(() => {
      this.gameTime--;
    }, Common.TIME_NUMBER)
  }

  @Builder
  ImageShow() {
    Image(this.picResource)
      .id(Common.IMAGE_SHOW)
      .width(Common.IMAGE_WIDTH)
      .opacity(0.15)
      // .height($r('app.float.imageShow_height'))
      //.objectFit(ImageFit.Fill)
  }

  @Builder
  ImageGrid(leftMargin: number, topMargin: number) {
    Grid() {
      ForEach(this.numArray, (item: PictureItem, index) => {
        GridItem() {
          Image(item.pixelMap)
            .width(Common.GRID_IMAGE_WIDTH)
            .objectFit(ImageFit.Fill)
            // .height($r('app.float.grid_image_height'))
        }
        .id(`image${index}`)
        .backgroundColor(item.pixelMap === undefined ? $r('app.color.blank_picture_background') : $r('app.color.picture_background'))
        .onClick(() => {
          if (this.isRefresh) {
            return;
          }
          if (this.isGameStart) {
            this.isRefresh = true;
            this.numArray = this.game.gameInit(index, this.numArray);
            this.gameOver();
            this.isRefresh = false;
          }
        })
      }, (item: PictureItem) => JSON.stringify(item))
    }
    .id(Common.IMAGE_GRID)
    .columnsTemplate(Common.COLUMN_TEMPLATE)
    .columnsGap(2)
    .rowsGap(2)
    .width(Common.IMAGE_WIDTH)
    // .height('100%')
    // .height($r('app.float.grid_height'))
    .margin({
      left: leftMargin,
      top: topMargin
    })
  }

  build() {
    Stack(){
      Column() {
        // 导航栏
        this.buildHeader()
        
        Row() {
          Text(`Time:0${Math.floor(this.gameTime / Common.SECOND)}:${this.gameTime % Common.SECOND < Common.TEN
            ? Common.STRING_ZERO + this.gameTime % Common.SECOND : this.gameTime % Common.SECOND}`)
            .id(Common.TIME_STRING)
            .margin({ top: Common.MARGIN, bottom: Common.MARGIN })
        }

        if (this.isGameStart) {
          Button('重新开始', { type: ButtonType.Capsule, stateEffect: true })
            .id(Common.RESTART_BUTTON)
            .height($r('app.float.button_height'))
            .width(Common.FULL_WIDTH)
            .fontSize($r('app.float.button_font_size'))
            .margin({ top: Common.MARGIN })
            .backgroundColor(this.isGameStart ? $r('app.color.allow') : $r('app.color.forbid'))
            .enabled(this.isGameStart)
            .onClick(() => {
              this.isGameStart = true;
              this.start();
              this.numArray = this.game.gameBegin(this.numArray);
            })
        } else {
          Button('开始', { type: ButtonType.Capsule, stateEffect: true })
            .id(Common.START_BUTTON)
            .height($r('app.float.button_height'))
            .width(Common.FULL_WIDTH)
            .fontSize($r('app.float.button_font_size'))
            .margin({ top: Common.MARGIN })
            .backgroundColor(this.isGameStart ? $r('app.color.forbid') : $r('app.color.allow'))
            .enabled(!this.isGameStart)
            .onClick(() => {
              this.isGameStart = true;
              this.start();
              this.numArray = this.game.gameBegin(this.numArray);
            })
        }
        Stack() {
          this.ImageShow()
          this.ImageGrid(Common.ZERO, Common.ZERO)
        }
        .alignContent(Alignment.Top)
        .align(Alignment.Top)
        .margin({ top: Common.MARGIN })

      }
      .width(Common.FULL_WIDTH)
      .height(Common.FULL_HEIGHT)
      //.padding({ left: Common.PERCENT, right: Common.PERCENT })
      .expandSafeArea()


    }
    .width('100%')
    .height('100%')
    .expandSafeArea()
  }

  @Builder
  buildHeader() {
    Stack() {
      Row() {
        Button('←')
          .fontSize(20)
          .fontColor($r('app.color.text_primary'))
          .backgroundColor(Color.Transparent)
          .margin({ right: 12 })
          .onClick(() => {
            router.back();
          })
          .expandSafeArea()

        Text('')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .expandSafeArea()

        Blank()
      }
      .width('100%')
      // .expandSafeArea()
      .height(56)
      // .backgroundColor(Color.Red)
      .backgroundColor($r('app.color.card_bg'))
      .backgroundColor("#6E2203")
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)

      Text('拼图游戏')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .expandSafeArea()
    }
    .width('100%')
    .expandSafeArea()
    .height(56)
    .backgroundColor($r('app.color.card_bg'))
    .backgroundColor("#6E2203")
    .alignContent(Alignment.Center)


  }
}