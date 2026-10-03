/**
 * 2x4「信息概览」服务卡片：左列当前事项（点击→打开应用首页），
 * 右列上下两个瓦片：考试倒计时（点击→考试页）、宿舍电费（点击→电费页，
 * 含"数据时间"小字确认数据准确性）。数据来源与点击跳转约定同 CurrentItemCard。
 * 【必须】@Entry(storage)：缺 storage 参数时 @LocalStorageProp 拿不到 formData（同 2x2 卡）。
 * 【必须】动态文案在零参 @Builder 体内直读状态：@Builder 按值传参是求值快照，
 * 状态变化不重跑 builder（NOTICE 2026-10-04 首页瓦片冻结同款坑）。
 */
// 卡片页共用同一编译作用域，LocalStorage 实例须各页唯一命名（storage 裸名会重复声明冲突）。
let overviewStorage = new LocalStorage();

@Entry(overviewStorage)
@Component
struct OverviewCard {
  @LocalStorageProp('heroState') heroState: string = '';
  @LocalStorageProp('heroTitle') heroTitle: string = '';
  @LocalStorageProp('heroIsExam') heroIsExam: number = 0;
  @LocalStorageProp('heroTime') heroTime: string = '';
  @LocalStorageProp('heroPlace') heroPlace: string = '';
  @LocalStorageProp('heroSeat') heroSeat: string = '';
  @LocalStorageProp('heroMeta') heroMeta: string = '';
  @LocalStorageProp('heroRemain') heroRemain: string = '';
  @LocalStorageProp('heroCountdown') heroCountdown: string = '';
  @LocalStorageProp('heroEmpty') heroEmpty: string = '';
  @LocalStorageProp('examTileMain') examTileMain: string = '暂无考试';
  @LocalStorageProp('examTileSub') examTileSub: string = '';
  @LocalStorageProp('energyTileMain') energyTileMain: string = '暂无数据';
  @LocalStorageProp('energyTileSub') energyTileSub: string = '';
  @LocalStorageProp('energyDataTime') energyDataTime: string = '';
  @LocalStorageProp('themePrimary') themePrimary: string = '#0A59F7';
  @LocalStorageProp('themePrimaryContainer') themePrimaryContainer: string = '#D0E4FF';

  private refresh(): void {
    postCardAction(this, {
      action: 'call',
      abilityName: 'EntryAbility',
      params: { method: 'refreshCard' }
    });
  }

  private openHome(): void {
    postCardAction(this, {
      action: 'router',
      abilityName: 'EntryAbility'
    });
  }

  private openPage(name: string): void {
    postCardAction(this, {
      action: 'router',
      abilityName: 'EntryAbility',
      params: { targetPage: name }
    });
  }

  /** 电费瓦片副值：数据时间小字优先（确认数据准确性），无数据时回退提示文案。 */
  private energySub(): string {
    return this.energyDataTime.length > 0 ? this.energyDataTime : this.energyTileSub;
  }

  @Builder
  HeroPane() {
    Column({ space: 5 }) {
      Row({ space: 6 }) {
        if (this.heroState.length > 0) {
          Text(this.heroState)
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.themePrimary)
            .maxLines(1)
          if (this.heroIsExam === 1) {
            Text('考试')
              .fontSize(9)
              .fontColor(this.themePrimary)
              .padding({ left: 5, right: 5, top: 1, bottom: 1 })
              .borderRadius(6)
              .backgroundColor(this.themePrimaryContainer)
          }
        }
        Blank()
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.heroEmpty.length > 0) {
        Column({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.calendar_badge_clock'))
            .fontSize(18)
            .fontColor([$r('app.color.text_secondary')])
          Text(this.heroEmpty)
            .fontSize(11)
            .fontColor($r('app.color.text_secondary'))
            .textAlign(TextAlign.Center)
            .maxLines(2)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Text(this.heroTitle)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        if (this.heroIsExam === 1) {
          Column({ space: 3 }) {
            Row({ space: 6 }) {
              Text('时间')
                .fontSize(9)
                .fontColor($r('app.color.text_secondary'))
                .width(26)
              Text(this.heroTime)
                .fontSize(10)
                .fontColor($r('app.color.text_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            if (this.heroPlace.length > 0) {
              Row({ space: 6 }) {
                Text('考场')
                  .fontSize(9)
                  .fontColor($r('app.color.text_secondary'))
                  .width(26)
                Text(this.heroPlace)
                  .fontSize(10)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
            }

            if (this.heroSeat.length > 0) {
              Row({ space: 6 }) {
                Text('座位')
                  .fontSize(9)
                  .fontColor($r('app.color.text_secondary'))
                  .width(26)
                Text(this.heroSeat)
                  .fontSize(10)
                  .fontColor($r('app.color.text_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        } else {
          Text(this.heroMeta)
            .fontSize(10)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }

        Blank()

        if (this.heroRemain.length > 0) {
          Text(this.heroRemain)
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.themePrimary)
            .width('100%')
            .maxLines(1)
        } else if (this.heroCountdown.length > 0) {
          Text(this.heroCountdown)
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.themePrimary)
            .width('100%')
            .maxLines(1)
        }
      }
    }
    .layoutWeight(1.2)
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .onClick(() => this.openHome())
  }

  /** 零参 @Builder 体内直读状态：examTileMain/Sub 变化即刷新（勿改成按值传参）。 */
  @Builder
  ExamTile() {
    Column({ space: 1 }) {
      Row({ space: 5 }) {
        SymbolGlyph($r('sys.symbol.doc_text_badge_clock'))
          .fontSize(12)
          .fontColor([this.themePrimary])
        Text('考试倒计时')
          .fontSize(10)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.examTileMain)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Text(this.examTileSub)
        .fontSize(9)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .layoutWeight(1)
    .width('100%')
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .borderRadius(12)
    .backgroundColor($r('app.color.app_bg'))
    .alignItems(HorizontalAlign.Start)
    .onClick(() => this.openPage('exam'))
  }

  @Builder
  EnergyTile() {
    Column({ space: 1 }) {
      Row({ space: 5 }) {
        SymbolGlyph($r('sys.symbol.bolt'))
          .fontSize(12)
          .fontColor([this.themePrimary])
        Text('宿舍电费')
          .fontSize(10)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.energyTileMain)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Text(this.energySub())
        .fontSize(9)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .layoutWeight(1)
    .width('100%')
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .borderRadius(12)
    .backgroundColor($r('app.color.app_bg'))
    .alignItems(HorizontalAlign.Start)
    .onClick(() => this.openPage('electricity'))
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Row() {
        this.HeroPane()

        Divider()
          .vertical(true)
          .strokeWidth(1)
          .color($r('app.color.divider'))
          .height('88%')
          .margin({ left: 10, right: 10 })

        Column({ space: 8 }) {
          this.ExamTile()
          this.EnergyTile()
        }
        .layoutWeight(1)
        .height('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .padding(12)
      .backgroundColor($r('app.color.app_card'))
      .alignItems(VerticalAlign.Center)

      // 手动刷新：与内容行同为 Stack 兄弟节点（顶层命中），onClick 不会冒泡到左侧/瓦片跳转。
      Row() {
        SymbolGlyph($r('sys.symbol.arrow_clockwise'))
          .fontSize(14)
          .fontColor([$r('app.color.text_secondary')])
      }
      .padding(6)
      .margin({ top: 6, right: 8 })
      .onClick(() => this.refresh())
    }
    .width('100%')
    .height('100%')
  }
}
