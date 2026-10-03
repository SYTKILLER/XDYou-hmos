import { formBindingData, FormExtensionAbility, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppContext } from '../service/AppContext';
import { PreferenceService } from '../service/preference/PreferenceService';
import { CardData, CardDataBuilder } from './CardDataBuilder';
import { Log } from '../utils/Log';

/**
 * 服务卡片扩展（2x2 当前事项 / 2x4 信息概览共用）。
 * 进程与主应用内存隔离、共享文件沙箱：数据一律读主应用落盘快照重算（不联网），
 * 系统定点刷新（form_config multiScheduledUpdateTime）与主进程 reloadAllForms 都进 onUpdateForm。
 * import 链红线见 CardDataBuilder（严禁引入 NetworkSession/Image Kit 等重模块）。
 */
export default class WidgetCardFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    this.bootstrap();
    const cardData: CardData = CardDataBuilder.build(this.context, new Date());
    Log.info(`widget onAddForm: ${WidgetCardFormAbility.digest(cardData)}`);
    return formBindingData.createFormBindingData(cardData);
  }

  onUpdateForm(formId: string): void {
    this.bootstrap();
    const cardData: CardData = CardDataBuilder.build(this.context, new Date());
    Log.info(`widget onUpdateForm ${formId}: ${WidgetCardFormAbility.digest(cardData)}`);
    const data = formBindingData.createFormBindingData(cardData);
    formProvider.updateForm(formId, data).catch((e: BusinessError): void => {
      Log.error(`widget updateForm ${formId} failed: ${e.code} ${e.message}`);
    });
  }

  /** 卡片端重算结果摘要：排查"刷新了但界面没变化"时对比两次内容是否一致。 */
  private static digest(d: CardData): string {
    return `hero=${d.heroState}|${d.heroTitle}|${d.heroTime} exam=${d.examTileMain}|${d.examTileSub}` +
      ` energy=${d.energyTileMain}|${d.energyDataTime}`;
  }

  onFormEvent(formId: string, message: string): void {
    Log.info(`widget onFormEvent ${formId}: ${message}`);
  }

  onRemoveForm(formId: string): void {
    Log.info(`widget onRemoveForm ${formId}`);
  }

  onCastToNormalForm(formId: string): void {
    Log.info(`widget onCastToNormalForm ${formId}`);
  }

  /** 卡片进程冷启动自引导（EntryAbility.onCreate 不会运行）：注入上下文与偏好。 */
  private bootstrap(): void {
    AppContext.init(this.context);
    PreferenceService.init(this.context);
  }
}
