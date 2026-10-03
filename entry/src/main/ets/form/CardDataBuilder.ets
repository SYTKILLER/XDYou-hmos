import { common } from '@kit.AbilityKit';
import { resourceManager } from '@kit.LocalizationKit';
import { ClassTableData, ClassTableJson } from '../model/classtable/ClassTableData';
import { ExamData, ExamDataJson, Subject } from '../model/exam/ExamData';
import { EnergyInfo, EnergyInfoJson } from '../model/energy/EnergyData';
import { HomepageSchedule, currentSchedule } from '../model/ArrangementCalc';
import { HomeArrangement } from '../model/HomeArrangement';
import { AppTheme, ThemeSeed } from '../theme/AppTheme';
import { AppContext } from '../service/AppContext';
import { PreferenceService } from '../service/preference/PreferenceService';
import { Log } from '../utils/Log';

/**
 * 服务卡片数据构造器（纯读路径）：读主应用落盘的课程/考试/电费快照（cacheDir）+ 偏好，
 * 重算"当前事项"（21:25 换天、已结束过滤与首页 Hero 同语义）与考试倒计时/电费瓦片，
 * 输出平铺字符串/数值供卡片页面 @LocalStorageProp 绑定（不嵌套，规避卡片数据限制）。
 *
 * 【import 链红线】本文件会被 FormExtensionAbility 进程加载，只允许依赖纯模型/工具/
 * AppContext/PreferenceService/AppTheme（seed 方法），严禁引入 NetworkSession、Image Kit、
 * 各 *Session 等重模块（官方 FAQ：FormExtensionAbility 加载 media 等模块会 crash）。
 * 缓存文件名因此在本类内常量声明（与各 Session 的 CACHE_FILE 保持同步）。
 */

/** 2x2/2x4 卡片统一数据超集：2x2 只读 hero* 字段，2x4 另读 *Tile* 字段。 */
export class CardData {
  heroState: string = '';
  heroTitle: string = '';
  heroIsExam: number = 0;
  heroTime: string = '';
  heroPlace: string = '';
  heroSeat: string = '';
  heroTeacher: string = '';
  /** 课程态 meta 行："08:30–09:15 · 教室 · 教师"（考试态为空，走 heroTime/heroPlace/heroSeat 三行）。 */
  heroMeta: string = '';
  /** 进行中："剩 N 分钟"（卡片无进度条，用文本代替）。 */
  heroRemain: string = '';
  /** 未开始："还有 X 天 X 小时"；即将开始原样。 */
  heroCountdown: string = '';
  /** "下一节 高数 10:25" / "下一场 …" / "再之后 …"。 */
  heroNext: string = '';
  /** 空态文案（非空时卡片显示空态）。 */
  heroEmpty: string = '';
  examTileMain: string = '暂无考试';
  examTileSub: string = '';
  energyTileMain: string = '暂无数据';
  /** 电费副值兜底文案（仅无数据时显示；有数据时副值位由 energyDataTime 占用）。 */
  energyTileSub: string = '';
  /** 电费数据时间小字："数据时间 M-d HH:mm"（确认数据准确性用）。 */
  energyDataTime: string = '';
  themePrimary: string = '#0A59F7';
  themePrimaryContainer: string = '#D0E4FF';
}

class WidgetCacheFiles {
  /** 与 ClassTableSession.CACHE_FILE 同步。 */
  static readonly CLASS_TABLE: string = 'ClassTable.json';
  /** 与 ExamSession.CACHE_FILE 同步。 */
  static readonly EXAM: string = 'exam.json';
  /** 与 EnergySession.CACHE_FILE 同步。 */
  static readonly ENERGY: string = 'EnergyInfo.json';
}

export class CardDataBuilder {
  /**
   * 构建卡片数据。调用方须先完成进程引导：AppContext.init + PreferenceService.init
   * （FormExtensionAbility 生命周期入口与主进程 EntryAbility 均已保证）。
   */
  static build(context: common.Context, now: Date): CardData {
    const data: CardData = new CardData();
    data.themePrimary = CardDataBuilder.themeColor(context, false);
    data.themePrimaryContainer = CardDataBuilder.themeColor(context, true);

    const cachedClassTable: ClassTableData | null = CardDataBuilder.loadClassTable();
    const cachedExam: ExamData | null = CardDataBuilder.loadExam();
    const hasAnyCache: boolean = cachedClassTable !== null || cachedExam !== null;
    const classTable: ClassTableData = cachedClassTable !== null ? cachedClassTable : new ClassTableData();
    const exam: ExamData = cachedExam !== null ? cachedExam : new ExamData();
    const weekSwift: number = PreferenceService.getNumber('weekSwift', 0);
    const schedule: HomepageSchedule = currentSchedule(classTable, weekSwift, exam.subject, now);

    CardDataBuilder.fillHero(data, schedule, now, hasAnyCache);
    CardDataBuilder.fillExamTile(data, exam.subject, now, cachedExam !== null);
    CardDataBuilder.fillEnergyTile(data);
    return data;
  }

  // ---- Hero（当前事项） ----

  private static fillHero(data: CardData, schedule: HomepageSchedule, now: Date, hasAnyCache: boolean): void {
    const items: HomeArrangement[] = schedule.items;
    if (items.length === 0) {
      data.heroEmpty = hasAnyCache
        ? (schedule.isTomorrow ? '明天没有安排，好好休息' : '今天没有更多安排了')
        : '打开应用同步数据';
      return;
    }
    const a: HomeArrangement = items[0];
    const ongoing: boolean =
      a.startTime().getTime() <= now.getTime() && now.getTime() < a.endTime().getTime();
    const isExam: boolean = a.type === 'exam';
    data.heroIsExam = isExam ? 1 : 0;
    data.heroTitle = isExam && a.name.endsWith('考试') ? a.name.substring(0, a.name.length - 2) : a.name;
    if (isExam) {
      data.heroState = schedule.isTomorrow ? '明天考试' : (ongoing ? '正在考试' : '即将考试');
    } else {
      data.heroState = schedule.isTomorrow ? '明天' : (ongoing ? '正在上' : '下一节');
    }
    data.heroTime = `${CardDataBuilder.hhmm(a.startTimeStr)} – ${CardDataBuilder.hhmm(a.endTimeStr)}`;
    data.heroPlace = a.place;
    data.heroSeat = a.seat.length > 0 ? `${a.seat} 号` : '';
    data.heroTeacher = a.teacher;
    if (!isExam) {
      const parts: string[] = [];
      if (a.place.length > 0) {
        parts.push(a.place);
      }
      if (a.teacher.length > 0) {
        parts.push(a.teacher);
      }
      const info: string = parts.join(' · ');
      data.heroMeta = info.length > 0 ? `${data.heroTime} · ${info}` : data.heroTime;
    }
    if (ongoing) {
      const min: number = Math.max(1, Math.ceil((a.endTime().getTime() - now.getTime()) / 60000));
      data.heroRemain = `剩 ${min} 分钟`;
    } else {
      data.heroCountdown = CardDataBuilder.heroCountdown(a, now);
    }
    if (items.length > 1) {
      const next: HomeArrangement = items[1];
      const label: string = next.type === 'exam' ? '下一场' : (ongoing ? '下一节' : '再之后');
      data.heroNext = `${label} ${next.name} ${CardDataBuilder.hhmm(next.startTimeStr)}`;
    }
  }

  /** 分钟级倒计时（跨天 X 天 Y 小时，当日 X 小时 Y 分 / Y 分）。 */
  private static heroCountdown(a: HomeArrangement, now: Date): string {
    const diff: number = a.startTime().getTime() - now.getTime();
    if (diff <= 0) {
      return '即将开始';
    }
    const days: number = Math.floor(diff / 86400000);
    const hours: number = Math.floor((diff % 86400000) / 3600000);
    const mins: number = Math.floor((diff % 3600000) / 60000);
    if (days > 0) {
      return `还有 ${days} 天 ${hours} 小时`;
    }
    if (hours > 0) {
      return `还有 ${hours} 小时 ${mins} 分`;
    }
    return `还有 ${Math.max(mins, 1)} 分`;
  }

  // ---- 考试倒计时瓦片 ----

  private static fillExamTile(data: CardData, subjects: Subject[], now: Date, cached: boolean): void {
    const upcoming: Subject[] = [];
    for (let i = 0; i < subjects.length; i++) {
      const start: Date | null = subjects[i].startTime();
      if (start !== null && start.getTime() > now.getTime()) {
        upcoming.push(subjects[i]);
      }
    }
    upcoming.sort((a: Subject, b: Subject): number => {
      const sa: Date = a.startTime() as Date;
      const sb: Date = b.startTime() as Date;
      return sa.getTime() - sb.getTime();
    });
    if (upcoming.length === 0) {
      data.examTileMain = '暂无考试';
      data.examTileSub = cached ? '' : '打开应用同步数据';
      return;
    }
    const first: Subject = upcoming[0];
    data.examTileMain = first.subject;
    const cd: string = CardDataBuilder.examCountdown(first, now);
    data.examTileSub = upcoming.length > 1 ? `${cd} · 共 ${upcoming.length} 场` : cd;
  }

  private static examCountdown(s: Subject, now: Date): string {
    const start: Date | null = s.startTime();
    if (start === null) {
      return '';
    }
    const diff: number = start.getTime() - now.getTime();
    if (diff <= 0) {
      return '即将开始';
    }
    const days: number = Math.floor(diff / 86400000);
    const hours: number = Math.floor((diff % 86400000) / 3600000);
    return days > 0 ? `${days} 天 ${hours} 小时后` : `${hours} 小时后`;
  }

  // ---- 电费瓦片 ----

  private static fillEnergyTile(data: CardData): void {
    const energy: EnergyInfo | null = CardDataBuilder.loadEnergy();
    if (energy === null) {
      data.energyTileMain = '暂无数据';
      data.energyTileSub = '打开应用同步数据';
      data.energyDataTime = '';
      return;
    }
    data.energyTileMain = `${energy.electricityRemain} 度`;
    // 副值位固定给数据时间小字（确认数据准确性）；低电量提醒走首页"需要留意"，卡片不重复。
    data.energyTileSub = '';
    data.energyDataTime = CardDataBuilder.dataTimeText(energy.lastReadDate);
  }

  /** "数据时间 M-d HH:mm"（抄表时间）；无效返回"数据时间未知"。 */
  private static dataTimeText(lastReadDate: Date): string {
    if (lastReadDate.getTime() <= 0) {
      return '数据时间未知';
    }
    return `数据时间 ${lastReadDate.getMonth() + 1}-${lastReadDate.getDate()}` +
      ` ${CardDataBuilder.two(lastReadDate.getHours())}:${CardDataBuilder.two(lastReadDate.getMinutes())}`;
  }

  // ---- 主题 ----

  /** 卡片进程无 AppStorage：种子色读偏好 + 资源管理器深浅色现场计算（与 AppTheme.syncStorage 同口径）。 */
  private static themeColor(context: common.Context, container: boolean): string {
    const seed: ThemeSeed = AppTheme.currentSeed();
    const isDark: boolean = CardDataBuilder.isDarkMode(context);
    if (container) {
      return isDark ? seed.darkPrimaryContainer : seed.lightPrimaryContainer;
    }
    return isDark ? seed.darkPrimary : seed.lightPrimary;
  }

  private static isDarkMode(context: common.Context): boolean {
    try {
      const config: resourceManager.Configuration =
        context.getApplicationContext().resourceManager.getConfigurationSync();
      return config.colorMode === resourceManager.ColorMode.DARK;
    } catch (e) {
      Log.warn(`card isDarkMode fallback light: ${e}`);
      return false;
    }
  }

  // ---- 快照读取 ----

  private static loadClassTable(): ClassTableData | null {
    const text: string | null = AppContext.readCacheText(WidgetCacheFiles.CLASS_TABLE);
    if (text === null || text.length === 0) {
      return null;
    }
    try {
      return ClassTableData.fromCacheJson(JSON.parse(text) as ClassTableJson);
    } catch (e) {
      Log.warn(`card classTable cache parse failed: ${e}`);
      return null;
    }
  }

  private static loadExam(): ExamData | null {
    const text: string | null = AppContext.readCacheText(WidgetCacheFiles.EXAM);
    if (text === null || text.length === 0) {
      return null;
    }
    try {
      return ExamData.fromCacheJson(JSON.parse(text) as ExamDataJson);
    } catch (e) {
      Log.warn(`card exam cache parse failed: ${e}`);
      return null;
    }
  }

  private static loadEnergy(): EnergyInfo | null {
    const text: string | null = AppContext.readCacheText(WidgetCacheFiles.ENERGY);
    if (text === null || text.length === 0) {
      return null;
    }
    try {
      return EnergyInfo.fromCacheJson(JSON.parse(text) as EnergyInfoJson);
    } catch (e) {
      Log.warn(`card energy cache parse failed: ${e}`);
      return null;
    }
  }

  // ---- 小工具 ----

  private static hhmm(full: string): string {
    return full.length >= 16 ? full.substring(11, 16) : full;
  }

  private static two(n: number): string {
    return n < 10 ? `0${n}` : `${n}`;
  }
}
