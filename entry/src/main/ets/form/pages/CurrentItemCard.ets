/**
 * 2x2「当前事项」服务卡片：复刻首页 Hero（课程：课程/教室/教师/上下课时间；
 * 考试：科目/考场/座位/时间），省略进度条（进行中用"剩 N 分钟"文本）。
 * 数据由 WidgetCardFormAbility 经 CardDataBuilder 推送（@LocalStorageProp 平铺绑定）。
 * 【必须】@Entry(storage)：卡片页缺 storage 参数时 @LocalStorageProp 拿不到 formData，
 * 全部停在默认值且永不更新（2026-10-04 真机实证"卡片不刷新"根因）。
 * 点击整卡打开应用（首页）；右上刷新按钮 call 事件后台拉起刷新，
 * 与内容列同为 Stack 兄弟节点，点击互不窜扰。
 */
// 卡片页共用同一编译作用域，LocalStorage 实例须各页唯一命名（storage 裸名会重复声明冲突）。
let currentItemStorage = new LocalStorage();

@Entry(currentItemStorage)
@Component
struct CurrentItemCard {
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
  @LocalStorageProp('themePrimary') themePrimary: string = '#0A59F7';
  @LocalStorageProp('themePrimaryContainer') themePrimaryContainer: string = '#D0E4FF';

  @Builder
  ExamLine(label: string, icon: Resource) {
    Row({ space: 6 }) {
      Text(label)
        .fontSize(9)
        .fontColor($r('app.color.text_secondary'))
        .width(26)
      SymbolGlyph(icon)
        .fontSize(10)
        .fontColor([$r('app.color.text_primary')])
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column({ space: 6 }) {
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
              .fontSize(20)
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
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          if (this.heroIsExam === 1) {
            // 考试态三行直接内联读取 @LocalStorageProp（@Builder 按值传参不随状态刷新）。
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
      .width('100%')
      .height('100%')
      .padding(12)
      .backgroundColor($r('app.color.app_card'))
      .alignItems(HorizontalAlign.Start)
      .onClick(() => {
        postCardAction(this, {
          action: 'router',
          abilityName: 'EntryAbility'
        });
      })

      // 手动刷新：与内容列同为 Stack 兄弟节点（顶层命中），onClick 不会冒泡到整卡 router。
      Row() {
        SymbolGlyph($r('sys.symbol.arrow_clockwise'))
          .fontSize(14)
          .fontColor([$r('app.color.text_secondary')])
      }
      .padding(6)
      .margin({ top: 6, right: 8 })
      .onClick(() => {
        postCardAction(this, {
          action: 'call',
          abilityName: 'EntryAbility',
          params: { method: 'refreshCard' }
        });
      })
    }
    .width('100%')
    .height('100%')
  }
}
