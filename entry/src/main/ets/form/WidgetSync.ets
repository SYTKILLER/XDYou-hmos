import { formBindingData, formInfo, formProvider } from '@kit.FormKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppContext } from '../service/AppContext';
import { CardDataBuilder } from './CardDataBuilder';
import { Log } from '../utils/Log';

/**
 * 主进程侧卡片推送：数据刷新完成后把全部已添加卡片触发一轮 onUpdateForm，
 * FormExtensionAbility 读最新快照重算并 updateForm（进程隔离下的统一入口）。
 * 仅 UIAbility 主进程调用——reloadAllForms 限定 UIAbilityContext，
 * FormExtensionAbility 进程自身刷新走系统定时/定点回调，不经此类。
 */
export class WidgetSync {
  /** 首选 reloadAllForms（API 22）批量触发；失败降级为逐 formId updateForm 直接推算好的数据。 */
  static pushAll(): void {
    formProvider.reloadAllForms(AppContext.uiAbilityContext()).then((count: number): void => {
      Log.info(`widget pushAll reloadAllForms count=${count}`);
    }).catch((e: BusinessError): void => {
      Log.warn(`reloadAllForms failed, fallback updateForm: ${e.code} ${e.message}`);
      WidgetSync.pushDirectly();
    });
  }

  private static pushDirectly(): void {
    formProvider.getPublishedRunningFormInfos().then((infos: formInfo.RunningFormInfo[]): void => {
      for (let i = 0; i < infos.length; i++) {
        const data = formBindingData.createFormBindingData(
          CardDataBuilder.build(AppContext.uiAbilityContext(), new Date()));
        formProvider.updateForm(infos[i].formId, data).catch((e: BusinessError): void => {
          Log.warn(`updateForm ${infos[i].formId} failed: ${e.code} ${e.message}`);
        });
      }
    }).catch((e: BusinessError): void => {
      Log.warn(`getPublishedRunningFormInfos failed: ${e.code} ${e.message}`);
    });
  }
}
