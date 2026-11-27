import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const STORE_NAME: string = 'hmt_config';
const CONFIG_KEY: string = 'config';

export class SavedConfig {
  hospital: string = '上海新华医院';
  department: string = '儿呼吸内科';
  deptId: string = '12004000';
  dateStart: string = '2026-12-04';
  dateEnd: string = '2026-12-04';
  doctor: string = '';
  includeExpert: boolean = true;
  priceMin: string = '';
  priceMax: string = '';
  bookingMode: string = 'appointment';
  fdToken: string = '';
  fdAccount: string = '';
  fdUser: string = '';
  xhCookie: string = '';
}

export class ConfigStore {
  static async load(context: common.UIAbilityContext): Promise<SavedConfig> {
    try {
      const store = await preferences.getPreferences(context, STORE_NAME);
      const raw = await store.get(CONFIG_KEY, '');
      const text = String(raw);
      if (text.length === 0) {
        return new SavedConfig();
      }
      const parsed = JSON.parse(text) as SavedConfig;
      const cfg = new SavedConfig();
      cfg.hospital = parsed.hospital ?? cfg.hospital;
      cfg.department = parsed.department ?? cfg.department;
      cfg.deptId = parsed.deptId ?? cfg.deptId;
      cfg.dateStart = parsed.dateStart ?? cfg.dateStart;
      cfg.dateEnd = parsed.dateEnd ?? cfg.dateEnd;
      cfg.doctor = parsed.doctor ?? cfg.doctor;
      cfg.includeExpert = parsed.includeExpert ?? cfg.includeExpert;
      cfg.priceMin = parsed.priceMin ?? cfg.priceMin;
      cfg.priceMax = parsed.priceMax ?? cfg.priceMax;
      cfg.bookingMode = parsed.bookingMode ?? cfg.bookingMode;
      cfg.fdToken = parsed.fdToken ?? cfg.fdToken;
      cfg.fdAccount = parsed.fdAccount ?? cfg.fdAccount;
      cfg.fdUser = parsed.fdUser ?? cfg.fdUser;
      cfg.xhCookie = parsed.xhCookie ?? cfg.xhCookie;
      return cfg;
    } catch (e) {
      return new SavedConfig();
    }
  }

  static async save(context: common.UIAbilityContext, cfg: SavedConfig): Promise<void> {
    const store = await preferences.getPreferences(context, STORE_NAME);
    await store.put(CONFIG_KEY, JSON.stringify(cfg));
    await store.flush();
  }
}
