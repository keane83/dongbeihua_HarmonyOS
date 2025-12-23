import router from '@ohos.router';

// 定义美食接口
interface Food {
  id: number;
  name: string;
  description: string;
  image?: string;
  ingredients?: string[];
}

// 定义分类接口
interface FoodCategory {
  id: number;
  name: string;
  icon: string;
  color: string;
  foods: Food[];
}

// 黑龙江美食数据
const heilongjiangFoods: Food[] = [
  { id: 1, name: '锅包肉', description: '黑龙江经典名菜，外酥里嫩，酸甜可口', ingredients: ['猪肉', '淀粉', '白糖', '醋'] },
  { id: 2, name: '小鸡炖蘑菇', description: '东北四大炖菜之一，鲜香营养', ingredients: ['鸡肉', '榛蘑', '土豆', '粉条'] },
  { id: 3, name: '地三鲜', description: '茄子、土豆、青椒的完美组合', ingredients: ['茄子', '土豆', '青椒'] },
  { id: 4, name: '东北大拉皮', description: '清爽开胃的凉拌菜', ingredients: ['拉皮', '黄瓜', '胡萝卜', '醋'] },
  { id: 5, name: '哈尔滨红肠', description: '哈尔滨特色熏制香肠', ingredients: ['猪肉', '肠衣', '调料'] },
  { id: 6, name: '马迭尔冰棍', description: '百年经典的哈尔滨冷饮', ingredients: ['牛奶', '糖'] },
];

// 吉林美食数据
const jilinFoods: Food[] = [
  { id: 1, name: '白肉血肠', description: '吉林传统名菜，肥而不腻', ingredients: ['猪肉', '血肠', '酸菜'] },
  { id: 2, name: '延边冷面', description: '朝鲜族特色冷面，酸甜爽口', ingredients: ['荞麦面', '牛肉汤', '泡菜', '黄瓜'] },
  { id: 3, name: '朝鲜族打糕', description: '传统糯米饭糕', ingredients: ['糯米', '糖', '芝麻'] },
  { id: 4, name: '长春老茂生蛋糕', description: '长春百年老字号糕点', ingredients: ['面粉', '鸡蛋', '糖'] },
  { id: 5, name: '清蒸白鱼', description: '松花湖特产，肉质鲜美', ingredients: ['松花湖白鱼'] },
  { id: 6, name: '人参炖鸡', description: '滋补养生菜品', ingredients: ['鸡肉', '人参', '枸杞'] },
];

// 辽宁美食数据
const liaoningFoods: Food[] = [
  { id: 1, name: '沈阳老边饺子', description: '沈阳百年名吃，皮薄馅大', ingredients: ['面粉', '猪肉', '韭菜'] },
  { id: 2, name: '大连海胆', description: '大连特产海鲜，鲜甜可口', ingredients: ['海胆'] },
  { id: 3, name: '盘锦河蟹', description: '盘锦特产，膏满黄肥', ingredients: ['河蟹'] },
  { id: 4, name: '东北杀猪菜', description: '东北农村特色菜', ingredients: ['猪肉', '血肠', '酸菜', '粉条'] },
  { id: 5, name: '蒙古馅饼', description: '蒙古风味馅饼', ingredients: ['面粉', '牛羊肉'] },
  { id: 6, name: '葫芦岛对虾', description: '葫芦岛特产海鲜', ingredients: ['对虾'] },
];

@Entry
@Component
export struct Foods {
  @State categories: FoodCategory[] = [
    {
      id: 1,
      name: '黑龙江美食',
      icon: '❄️',
      color: '#4ECDC4',
      foods: heilongjiangFoods
    },
    {
      id: 2,
      name: '吉林美食',
      icon: '🌲',
      color: '#74B9FF',
      foods: jilinFoods
    },
    {
      id: 3,
      name: '辽宁美食',
      icon: '🌊',
      color: '#FF7675',
      foods: liaoningFoods
    }
  ];

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()
      
      // 页面内容
      Scroll() {
        Column() {
          // 介绍文字
          this.buildIntro()
          
          // 美食分类卡片
          this.buildCategories()
        }
        .width('100%')
        .padding(16)
      }
      .flexGrow(1)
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

      Text('东北美食')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .flexGrow(1)
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor($r('app.color.card_bg'))
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  buildIntro() {
    Column() {
      Text('东北饮食文化')
        .fontSize(25)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .margin({ bottom: 12 })
      
      Text('东北地区拥有丰富的美食文化，黑龙江、吉林、辽宁三省各有特色。从锅包肉到冷面，从海胆到河蟹，每一道美食都承载着东北人的饮食智慧。')
        .fontSize(16)
        .fontColor($r('app.color.text_primary'))
        .lineHeight(22)
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .margin({ bottom: 30 })
  }

  @Builder
  buildCategories() {
    Column() {
      ForEach(this.categories, (category: FoodCategory) => {
        this.buildCategoryCard(category)
      })
    }
    .width('100%')
  }

  @Builder
  buildCategoryCard(category: FoodCategory) {
    Row() {
      // 图标和标题
      Row() {
        Text(category.icon)
          .fontSize(32)
          .margin({ right: 12 })
        
        Column() {
          Text(category.name)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: 4 })

        }
        .alignItems(HorizontalAlign.Start)
      }
      .flexGrow(1)
      
      // 箭头
      Text('>')
        .fontSize(20)
        .fontColor(category.color)
    }
    .width('100%')
    .height(80)
    .padding(16)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(16)
    .border({ width: 2, color: category.color })
    .margin({ bottom: 12 })
    .onClick(() => {
      router.pushUrl({
        url: 'pages/FoodDetail',
        params: { category: JSON.stringify(category) }
      });
    })
  }
}
