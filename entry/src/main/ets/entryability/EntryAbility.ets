import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { resourceManager } from '@kit.LocalizationKit';
import { rpc } from '@kit.IPCKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { window } from '@kit.ArkUI';
import { Log } from '../utils/Log';
import { PreferenceService } from '../service/preference/PreferenceService';
import { AppContext } from '../service/AppContext';
import { GlobalTimerController } from '../controller/GlobalTimerController';
import { HomepageController } from '../controller/HomepageController';
import { WidgetSync } from '../form/WidgetSync';
import { AppNav } from '../service/nav/AppNav';
import { AppTheme } from '../theme/AppTheme';

/** 服务卡片 router 事件 want.parameters.params（JSON 串）的形状。 */
interface WidgetRouterParams {
  targetPage?: string;
}

/** 卡片 call 事件被叫回调要求的 Parcelable 返回（无数据，仅应答）。 */
class WidgetCallAck implements rpc.Parcelable {
  marshalling(dataOut: rpc.MessageSequence): boolean {
    return true;
  }

  unmarshalling(dataIn: rpc.MessageSequence): boolean {
    return true;
  }
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    AppContext.init(this.context);
    PreferenceService.init(this.context);
    AppStorage.setOrCreate('isLoggedIn', PreferenceService.getString('idsAccount', '').length > 0);
    this.registerWidgetCallee();
    this.handleWidgetRouterWant(want);
    try {
      const brightness: number = AppTheme.currentDarkMode();
      const colorMode: number = brightness === 1 ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT
        : (brightness === 2 ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK
          : ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
      this.context.getApplicationContext().setColorMode(colorMode);
    } catch (err) {
      Log.error(`Failed to set colorMode: ${err}`);
    }
    AppStorage.setOrCreate('isDark', this.isDarkMode());
    // 首帧前播种主题响应式 token（themePrimary 等），保证页面 @StorageProp 绑定到真实值。
    AppTheme.syncStorage();
    Log.info('EntryAbility onCreate');
  }

  onConfigurationUpdate(newConfig: Configuration): void {
    if (newConfig.colorMode !== undefined) {
      AppStorage.setOrCreate('isDark', newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
      AppTheme.syncStorage();
      this.applyWindowBackground();
    }
  }

  /**
   * 读取生效深浅色：跟随系统时 resourceManager 的 configuration 已解析为系统当前模式。
   * 注意 getConfigurationSync 返回的 colorMode 是 resourceManager.ColorMode（DARK=0/LIGHT=1），
   * 与 ConfigurationConstant.ColorMode 是两个类型，只能各自与自己的枚举值比较。
   */
  private isDarkMode(): boolean {
    try {
      const config: resourceManager.Configuration =
        this.context.getApplicationContext().resourceManager.getConfigurationSync();
      return config.colorMode === resourceManager.ColorMode.DARK;
    } catch (err) {
      Log.error(`Failed to read colorMode: ${err}`);
      return false;
    }
  }

  onDestroy(): void {
    try {
      this.callee.off('refreshCard');
    } catch (err) {
      Log.warn(`callee.off failed: ${err}`);
    }
    Log.info('Ability onDestroy');
  }

  private windowStageRef?: window.WindowStage;

  onWindowStageCreate(windowStage: window.WindowStage): void {
    Log.info('Ability onWindowStageCreate');
    this.windowStageRef = windowStage;
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        Log.error(`Failed to load the content: ${err.code}`);
        return;
      }
      Log.info('Succeeded in loading the content.');
      this.applyWindowBackground();
    });
  }

  /**
   * 主窗口背景色设为应用背景色，让状态栏/导航条安全区与页面背景无缝融合（沉浸式观感）。
   * 资源色无法直接用于窗口接口，此处的深浅色值须与 resources 中 app.color.app_bg 保持一致。
   */
  private applyWindowBackground(): void {
    if (this.windowStageRef === undefined) {
      return;
    }
    try {
      const mainWindow: window.Window = this.windowStageRef.getMainWindowSync();
      mainWindow.setWindowBackgroundColor(AppStorage.get<boolean>('isDark') ? '#121316' : '#F7F8FA');
    } catch (err) {
      Log.error(`Failed to set window background: ${err}`);
    }
  }

  onWindowStageDestroy(): void {
    Log.info('Ability onWindowStageDestroy');
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    Log.info('Ability onNewWant');
    this.handleWidgetRouterWant(want);
  }

  /**
   * 服务卡片刷新按钮（call 事件）：后台拉起本应用全量刷新（复用 refreshAll 的 inflight 去重），
   * 完成后推送全部卡片；刷新失败也推一次，让卡片至少重算已有快照。
   */
  private registerWidgetCallee(): void {
    try {
      this.callee.on('refreshCard', (data: rpc.MessageSequence): rpc.Parcelable => {
        let raw: string = '';
        try {
          raw = data.readString();
        } catch (e) {
          Log.warn(`widget call readString failed: ${e}`);
        }
        Log.info(`widget refreshCard invoked: ${raw}`);
        this.runCardRefresh();
        return new WidgetCallAck();
      });
    } catch (err) {
      Log.error(`registerWidgetCallee failed: ${err}`);
    }
  }

  /**
   * call 拉起的应用处于后台、无界面活动，随时可能被系统挂起——
   * 先申请短时任务（瞬态任务）保证刷新期间进程存活；回前台或到期后自动结束，无需显式释放。
   */
  private runCardRefresh(): void {
    try {
      const info: backgroundTaskManager.DelaySuspendInfo =
        backgroundTaskManager.requestSuspendDelay('widgetManualRefresh', (): void => {
          Log.warn('widget refreshCard suspend delay expiring before refresh done');
        });
      Log.info(`widget refreshCard suspend delay: ${info.actualDelayTime}ms`);
    } catch (e) {
      Log.warn(`requestSuspendDelay failed: ${e}`);
    }
    HomepageController.refreshAll().then((): void => {
      // pushAll 已由 refreshAll 内部统一触发，这里只记完成。
      Log.info('widget refreshCard done');
    }).catch((e: Object): void => {
      Log.warn(`widget refreshCard refresh failed: ${e}`);
      WidgetSync.pushAll();
    });
  }

  /** 卡片 router 事件携带 targetPage 时跳转对应页；无参数仅打开应用落首页。 */
  private handleWidgetRouterWant(want: Want): void {
    const params: Record<string, Object> | undefined = want.parameters;
    if (params === undefined) {
      return;
    }
    const raw: Object | undefined = params['params'];
    if (typeof raw !== 'string' || raw.length === 0) {
      return;
    }
    try {
      const parsed: WidgetRouterParams = JSON.parse(raw) as WidgetRouterParams;
      if (parsed.targetPage !== undefined && parsed.targetPage.length > 0) {
        AppNav.requestPage(parsed.targetPage);
      }
    } catch (e) {
      Log.warn(`widget router params parse failed: ${e}`);
    }
  }

  onForeground(): void {
    Log.info('Ability onForeground');
    GlobalTimerController.poke();
  }

  onBackground(): void {
    Log.info('Ability onBackground');
  }
}
