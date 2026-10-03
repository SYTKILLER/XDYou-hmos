/**
 * 全局导航栈持有者：服务层（如滑块验证码协调器）通过它拉起页面。
 * NavPathStack 是 ArkUI 全局声明类（component/navigation.d.ts），不可从 @kit.ArkUI 导入。
 * 另承载服务卡片 router 事件的目标页跳转：栈未就绪时暂存 pending，Index 就绪后消费。
 */
export class AppNav {
  private static stack: NavPathStack | null = null;
  private static pendingPage: string = '';

  static init(stack: NavPathStack): void {
    AppNav.stack = stack;
    AppNav.consumePending();
  }

  static stackOrNull(): NavPathStack | null {
    return AppNav.stack;
  }

  /** 外部入口（服务卡片 router 事件）请求打开目标页：栈就绪直接压栈，未就绪暂存。 */
  static requestPage(name: string): void {
    const stack: NavPathStack | null = AppNav.stack;
    if (stack !== null) {
      stack.pushPath({ name: name });
    } else {
      AppNav.pendingPage = name;
    }
  }

  private static consumePending(): void {
    if (AppNav.pendingPage.length === 0) {
      return;
    }
    const page: string = AppNav.pendingPage;
    AppNav.pendingPage = '';
    // init 在 Index.aboutToAppear 调用，先于 Navigation build 挂载，延后一拍压栈。
    setTimeout((): void => {
      const stack: NavPathStack | null = AppNav.stack;
      if (stack !== null) {
        stack.pushPath({ name: page });
      }
    }, 0);
  }
}
