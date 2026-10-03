import { HomeArrangement, compareHomeArrangement } from './HomeArrangement';
import { ClassTableData } from './classtable/ClassTableData';
import { Subject } from './exam/ExamData';
import { TIME_LIST } from './TimeList';
import { DateUtil } from '../utils/date/DateUtil';

/**
 * 日程聚合纯计算模块（自 ClassTableController / ExamController / HomepageController 抽取）。
 * 输入全部为显式参数（数据模型 + 偏好值），不持有状态、不依赖控制器与会话——
 * 服务卡片进程（FormExtensionAbility）与主进程共用同一实现，防止双份逻辑漂移。
 */

/** 首页日程视图模型：targetDay 为日程所属日（21:25 后为明天），items 已过滤已结束。 */
export interface HomepageSchedule {
  isTomorrow: boolean;
  targetDay: Date;
  items: HomeArrangement[];
}

/** 21:25（分钟数），对应 Dart isTomorrowComputedSignal。 */
const TOMORROW_SWITCH_MINUTES: number = 21 * 60 + 25;

/** 21:25 后展示明天（对应 Dart 语义）。 */
export function isTomorrowSwitch(now: Date): boolean {
  return now.getHours() * 60 + now.getMinutes() > TOMORROW_SWITCH_MINUTES;
}

/** 学期起点（含用户周次偏移 weekSwift，对应 Dart startDayComputedSignal）。 */
export function termStartDay(data: ClassTableData, weekSwift: number): Date | null {
  const termStartDay: string = data.termStartDay;
  if (termStartDay.length === 0) {
    return null;
  }
  const parsed: Date | null = DateUtil.parseDateTime(termStartDay);
  if (parsed === null) {
    return null;
  }
  return new Date(parsed.getTime() + 7 * weekSwift * DateUtil.MS_PER_DAY);
}

/**
 * 当前周次（0 基，对应 Dart getCurrentWeek）：开学前返回 -1（假期中）。
 * 时长整除采用向零截断，与 Dart Duration.inDays / ~/ 语义一致。
 */
export function currentWeekOf(data: ClassTableData, weekSwift: number, time: Date): number {
  const startDay: Date | null = termStartDay(data, weekSwift);
  if (startDay === null) {
    return -1;
  }
  let delta: number = Math.trunc((time.getTime() - startDay.getTime()) / DateUtil.MS_PER_DAY);
  if (delta < 0) {
    delta = -7;
  }
  return Math.trunc(delta / 7);
}

/** 某天的课程日程（对应 Dart getArrangementOfDay），按开始时间升序。 */
export function courseArrangements(data: ClassTableData, weekSwift: number, day: Date): HomeArrangement[] {
  const currentWeek: number = currentWeekOf(data, weekSwift, day);
  if (currentWeek < 0 || currentWeek >= data.semesterLength) {
    return [];
  }
  const weekday: number = DateUtil.weekday(day);
  const result: HomeArrangement[] = [];
  const seen: Set<string> = new Set<string>();
  for (let i = 0; i < data.timeArrangement.length; i++) {
    const arrangement = data.timeArrangement[i];
    if (arrangement.weekList.length <= currentWeek || !arrangement.weekList[currentWeek]
      || arrangement.day !== weekday) {
      continue;
    }
    const detail = data.getClassDetail(arrangement);
    const startIndex: number = (arrangement.start - 1) * 2;
    const stopIndex: number = (arrangement.stop - 1) * 2 + 1;
    if (startIndex < 0 || stopIndex >= TIME_LIST.length) {
      continue;
    }
    const startTime: string = `${DateUtil.formatFull(day).substring(0, 11)}${TIME_LIST[startIndex]}:00`;
    const endTime: string = `${DateUtil.formatFull(day).substring(0, 11)}${TIME_LIST[stopIndex]}:00`;
    const item: HomeArrangement = new HomeArrangement(
      detail.name, startTime, endTime, arrangement.teacher, arrangement.classroom, '',
      data.colorIndex(arrangement));
    const key: string = `${item.name}|${item.startTimeStr}|${item.endTimeStr}|${item.place}`;
    if (seen.has(key)) {
      continue;
    }
    seen.add(key);
    result.push(item);
  }
  result.sort(compareHomeArrangement);
  return result;
}

/** 某天的考试 → 日程条目（对应 Dart todayExams/tomorrowExams），name 为 "{课程名}考试"。 */
export function examArrangements(subjects: Subject[], day: Date): HomeArrangement[] {
  const result: HomeArrangement[] = [];
  for (let i = 0; i < subjects.length; i++) {
    const s: Subject = subjects[i];
    const start: Date | null = s.startTime();
    if (start === null || !DateUtil.isSameDay(start, day)) {
      continue;
    }
    const stop: Date | null = s.stopTime();
    result.push(new HomeArrangement(
      `${s.subject}考试`,
      start !== null ? DateUtil.formatFull(start) : s.startTimeStr,
      stop !== null ? DateUtil.formatFull(stop) : s.endTimeStr,
      '', s.place, s.seat, i, 'exam'
    ));
  }
  return result;
}

/** 当前应展示的日程：21:25 后为明天（不过滤），今天过滤已结束。 */
export function currentSchedule(data: ClassTableData, weekSwift: number, subjects: Subject[],
  now: Date): HomepageSchedule {
  const tomorrow: boolean = isTomorrowSwitch(now);
  const targetDay: Date = new Date(now.getTime() + (tomorrow ? 1 : 0) * DateUtil.MS_PER_DAY);
  const all: HomeArrangement[] = [];
  courseArrangements(data, weekSwift, targetDay).forEach((a: HomeArrangement): void => {
    all.push(a);
  });
  examArrangements(subjects, targetDay).forEach((a: HomeArrangement): void => {
    all.push(a);
  });
  all.sort(compareHomeArrangement);
  if (tomorrow) {
    return { isTomorrow: tomorrow, targetDay: targetDay, items: all };
  }
  const items: HomeArrangement[] = [];
  for (let i = 0; i < all.length; i++) {
    if (all[i].endTime().getTime() <= now.getTime()) {
      continue;
    }
    items.push(all[i]);
  }
  return { isTomorrow: tomorrow, targetDay: targetDay, items: items };
}
