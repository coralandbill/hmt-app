import { SlotItem, LogItem } from '../model/Types';
import { FudanClient, FudanSlot, FudanAuth } from '../service/FudanClient';
import { ConfigStore, SavedConfig } from '../service/ConfigStore';
import { NotificationService } from '../service/NotificationService';
import { BackgroundService } from '../service/BackgroundService';
import { common } from '@kit.AbilityKit';
import { webview } from '@kit.ArkWeb';
import { XinhuaBridge } from '../service/XinhuaBridge';
import { XinhuaClient, XinhuaSlot, XinhuaAuth } from '../service/XinhuaClient';

@Entry
@Component
struct Index {
  @State hospital: string = '上海新华医院';
  @State department: string = '儿呼吸内科';
  @State deptId: string = '12004000';
  @State dateStart: string = '2026-12-04';
  @State dateEnd: string = '2026-12-04';
  @State doctor: string = '';
  @State includeExpert: boolean = true;
  @State priceMin: string = '';
  @State priceMax: string = '';
  @State bookingMode: string = 'appointment';
  @State running: boolean = false;
  @State slots: SlotItem[] = [];
  @State logs: LogItem[] = [];
  @State activeTab: number = 0;
  @State loading: boolean = false;
  @State webReady: boolean = false;
  @State fdToken: string = '';
  @State fdAccount: string = '';
  @State fdUser: string = '';
  @State xhCookie: string = '';
  @State curlText: string = '';
  private timer: number = -1;
  private webController: webview.WebviewController = new webview.WebviewController();
  private xinhuaBridge: XinhuaBridge = new XinhuaBridge(this.webController);
  private fudan: FudanClient = new FudanClient(this.xinhuaBridge);
  private xinhua: XinhuaClient = new XinhuaClient(this.xinhuaBridge);
  private context: common.UIAbilityContext | null = null;
  private lastKeys: string[] = [];
  private notifySeq: number = 0;
  private tickCount: number = 0;

  aboutToAppear(): void {
    this.context = getContext(this) as common.UIAbilityContext;
    this.loadSaved();
  }

  aboutToDisappear(): void {
    this.stop(false);
  }

  private async loadSaved(): Promise<void> {
    if (this.context === null) {
      return;
    }
    const cfg = await ConfigStore.load(this.context);
    this.hospital = cfg.hospital;
    this.department = cfg.department;
    this.deptId = cfg.deptId;
    this.dateStart = cfg.dateStart;
    this.dateEnd = cfg.dateEnd;
    this.doctor = cfg.doctor;
    this.includeExpert = cfg.includeExpert;
    this.priceMin = cfg.priceMin;
    this.priceMax = cfg.priceMax;
    this.bookingMode = cfg.bookingMode;
    this.fdToken = cfg.fdToken;
    this.fdAccount = cfg.fdAccount;
    this.fdUser = cfg.fdUser;
    this.xhCookie = cfg.xhCookie;
    const auth = new FudanAuth();
    auth.token = cfg.fdToken;
    auth.accountId = cfg.fdAccount;
    auth.userId = cfg.fdUser;
    this.fudan.setAuth(auth);
    this.fudan.setMode(cfg.bookingMode);
    const xhAuth = new XinhuaAuth();
    xhAuth.cookie = cfg.xhCookie;
    xhAuth.sectionCode = cfg.deptId;
    this.xinhua.setAuth(xhAuth);
  }

  private async saveCurrent(): Promise<void> {
    if (this.context === null) {
      return;
    }
    const cfg = new SavedConfig();
    cfg.hospital = this.hospital;
    cfg.department = this.department;
    cfg.deptId = this.deptId;
    cfg.dateStart = this.dateStart;
    cfg.dateEnd = this.dateEnd;
    cfg.doctor = this.doctor;
    cfg.includeExpert = this.includeExpert;
    cfg.priceMin = this.priceMin;
    cfg.priceMax = this.priceMax;
    cfg.bookingMode = this.bookingMode;
    cfg.fdToken = this.fdToken;
    cfg.fdAccount = this.fdAccount;
    cfg.fdUser = this.fdUser;
    cfg.xhCookie = this.xhCookie;
    await ConfigStore.save(this.context, cfg);
  }

  private async applySettings(): Promise<void> {
    if (!this.isXinhua()) {
      const auth = new FudanAuth();
      auth.token = this.fdToken.trim();
      auth.accountId = this.fdAccount.trim();
      auth.userId = this.fdUser.trim();
      this.fudan.setAuth(auth);
    } else {
      const auth = new XinhuaAuth();
      auth.cookie = this.xhCookie.trim();
      auth.sectionCode = this.deptId;
      this.xinhua.setAuth(auth);
    }
    await this.saveCurrent();
    this.log('设置已保存：' + this.hospital + ' / ' + this.department);
    this.refresh();
  }

  private notifyNewSlots(items: SlotItem[]): void {
    const keys: string[] = [];
    const fresh: SlotItem[] = [];
    for (let i = 0; i < items.length; i++) {
      const key = items[i].date + '|' + items[i].period + '|' + items[i].doctor + '|' + items[i].fee;
      keys.push(key);
      let seen = false;
      for (let j = 0; j < this.lastKeys.length; j++) {
        if (this.lastKeys[j] === key) {
          seen = true;
          break;
        }
      }
      if (!seen) {
        fresh.push(items[i]);
      }
    }
    this.lastKeys = keys;
    if (fresh.length === 0 || this.context === null) {
      return;
    }
    this.notifySeq += 1;
    const first = fresh[0];
    NotificationService.publish(
      1000 + this.notifySeq,
      '发现号源：' + first.hospital,
      first.date + ' ' + first.period + ' ' + first.doctor + ' 余 ' + first.remaining.toString() + ' ' + first.fee
    );
    this.log('推送通知：' + fresh.length.toString() + ' 条新号源');
  }

  private isXinhua(): boolean {
    return this.hospital === '上海新华医院';
  }

  private nowTime(): string {
    const d = new Date();
    const hh = d.getHours().toString().padStart(2, '0');
    const mm = d.getMinutes().toString().padStart(2, '0');
    const ss = d.getSeconds().toString().padStart(2, '0');
    return hh + ':' + mm + ':' + ss;
  }

  private feeNumber(fee: string): number {
    const cleaned = fee.replace('元', '').trim();
    const value = Number(cleaned);
    return isNaN(value) ? 0 : value;
  }

  private priceAllowed(fee: string): boolean {
    const low = this.priceMin.trim().length > 0 ? Number(this.priceMin) : 0;
    const high = this.priceMax.trim().length > 0 ? Number(this.priceMax) : 0;
    if (low <= 0 && high <= 0) {
      return true;
    }
    if (fee.length === 0) {
      return false;
    }
    const value = this.feeNumber(fee);
    if (low > 0 && value < low) {
      return false;
    }
    if (high > 0 && value > high) {
      return false;
    }
    return true;
  }

  private extractValue(text: string, key: string, stopAtSpace: boolean): string {
    const lower = text.toLowerCase();
    const idx = lower.indexOf(key.toLowerCase());
    if (idx < 0) {
      return '';
    }
    let i = idx + key.length;
    while (i < text.length) {
      const c = text[i];
      if (c === ':' || c === ' ' || c === '\'' || c === '\\' || c === '"') {
        i += 1;
      } else {
        break;
      }
    }
    const start = i;
    while (i < text.length) {
      const c = text[i];
      if (c === '\'' || c === '"' || c === '\\' || c === '\n' || c === '\r') {
        break;
      }
      if (stopAtSpace && c === ' ') {
        break;
      }
      i += 1;
    }
    return text.substring(start, i).trim();
  }

  private importCurl(): void {
    const text = this.curlText.trim();
    if (text.length === 0) {
      this.log('请先粘贴 cURL');
      return;
    }
    if (text.includes('wdjky.com')) {
      const token = this.extractValue(text, 'token', true);
      const account = this.extractValue(text, 'accountId', true);
      const user = this.extractValue(text, 'userId', true);
      if (token.length > 0) {
        this.fdToken = token;
      }
      if (account.length > 0) {
        this.fdAccount = account;
      }
      if (user.length > 0) {
        this.fdUser = user;
      }
      this.hospital = '复旦大学附属儿科医院';
      this.department = '呼吸综合科';
      this.deptId = '1110504';
      this.bookingMode = 'appointment';
      this.log('已解析复旦 cURL：token ' + (token.length > 0 ? '有' : '未找到') +
        '，accountId ' + (account.length > 0 ? '有' : '未找到') +
        '，userId ' + (user.length > 0 ? '有' : '沿用原值'));
      return;
    }
    if (text.includes('51tingyi.com')) {
      const cookie = this.extractValue(text, 'Cookie', false);
      if (cookie.length > 0) {
        this.xhCookie = cookie;
      }
      this.hospital = '上海新华医院';
      this.department = '儿呼吸内科';
      this.deptId = '12004000';
      this.log('已解析新华 cURL：Cookie ' + (cookie.length > 0 ? '有' : '未找到'));
      return;
    }
    this.log('没识别出医院：cURL 里需要包含 wdjky.com 或 51tingyi.com');
  }

  private log(text: string): void {
    const item = new LogItem();
    item.id = Date.now().toString() + '_' + Math.random().toString(36).slice(2, 7);
    item.time = this.nowTime();
    item.text = text;
    this.logs = [item].concat(this.logs).slice(0, 120);
  }

  private applyHospital(name: string): void {
    this.hospital = name;
    if (name === '上海新华医院') {
      this.department = '儿呼吸内科';
      this.deptId = '12004000';
      this.doctor = '';
      this.bookingMode = 'appointment';
    } else {
      this.department = '呼吸综合科';
      this.deptId = '1110504';
      this.doctor = '';
      this.bookingMode = 'appointment';
    }
    this.slots = [];
    this.log('切换医院：' + name);
  }

  private mockSlot(period: string, fee: number, expert: boolean): SlotItem {
    const s = new SlotItem();
    s.id = Date.now().toString() + '_' + Math.random().toString(36).slice(2, 7);
    s.hospital = this.hospital;
    s.department = this.department;
    s.date = this.dateStart;
    s.period = period;
    s.doctor = this.doctor.length > 0 ? this.doctor : (this.isXinhua() ? '吕婕' : '田代印');
    s.remaining = 1 + Math.floor(Math.random() * 3);
    s.fee = fee.toString() + '元';
    s.isExpert = expert;
    return s;
  }

  private async refresh(): Promise<void> {
    this.tickCount += 1;
    if (!this.isXinhua()) {
      this.loading = true;
      try {
        const list: FudanSlot[] = await this.fudan.fetchSlots(this.deptId, this.dateStart, this.dateEnd, this.doctor);
        const mapped: SlotItem[] = [];
        for (let i = 0; i < list.length; i++) {
          if (!this.includeExpert && list[i].isExpert) {
            continue;
          }
          const slot = new SlotItem();
          slot.id = Date.now().toString() + '_' + i.toString();
          slot.hospital = this.hospital;
          slot.department = this.department;
          slot.date = list[i].date;
          slot.period = list[i].period;
          slot.doctor = list[i].doctor;
          slot.remaining = list[i].remaining;
          slot.fee = list[i].fee;
          slot.isExpert = list[i].isExpert;
          mapped.push(slot);
        }
        this.slots = mapped;
        this.notifyNewSlots(mapped);
        if (this.context !== null) {
          BackgroundService.update(this.context, this.tickCount % 100);
        }
        this.log('复旦真实查询：' + mapped.length.toString() + ' 条号源');
      } catch (e) {
        const msg = (e as Error).message;
        this.log('复旦查询失败：' + msg);
      } finally {
        this.loading = false;
      }
      return;
    }

    this.loading = true;
    try {
      const list: XinhuaSlot[] = await this.xinhua.fetchSlotsRange(this.deptId, this.dateStart, this.dateEnd, this.doctor);
      const mapped: SlotItem[] = [];
      for (let i = 0; i < list.length; i++) {
        if (!this.includeExpert && list[i].isExpert) {
          continue;
        }
        if (!this.priceAllowed(list[i].fee)) {
          continue;
        }
        const slot = new SlotItem();
        slot.id = Date.now().toString() + '_xh_' + i.toString();
        slot.hospital = this.hospital;
        slot.department = this.department;
        slot.date = list[i].date;
        slot.period = list[i].period;
        slot.doctor = list[i].doctor;
        slot.remaining = list[i].remaining;
        slot.fee = list[i].fee;
        slot.isExpert = list[i].isExpert;
        mapped.push(slot);
      }
      this.slots = mapped;
      this.notifyNewSlots(mapped);
      if (this.context !== null) {
        BackgroundService.update(this.context, this.tickCount % 100);
      }
      this.log('新华真实查询：' + mapped.length.toString() + ' 条号源');
    } catch (e) {
      const msg = (e as Error).message;
      this.log('新华查询失败：' + msg);
    } finally {
      this.loading = false;
    }
    return;
  }

  private start(): void {
    if (this.running) {
      this.stop(true);
      return;
    }
    this.running = true;
    this.tickCount = 0;
    this.lastKeys = [];
    this.log('开始监听：' + this.hospital + ' / ' + this.department);
    if (this.context !== null) {
      NotificationService.request(this.context);
      BackgroundService.start(this.context)
        .then(() => {
          this.log('后台长时任务已启动');
        })
        .catch((e: Error) => {
          this.log('后台长时任务失败：' + e.message + '（前台仍会继续轮询）');
        });
    }
    this.refresh();
    this.timer = setInterval(() => {
      this.refresh();
    }, 10000);
  }

  private stop(writeLog: boolean): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    if (this.context !== null) {
      BackgroundService.stop(this.context);
    }
    if (this.running && writeLog) {
      this.log('已停止监听');
    }
    this.running = false;
    this.lastKeys = [];
  }

  @Builder
  Header() {
    Row() {
      Column() {
        Text('号源监听')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#14201b')
        Text('只查询号源，收到通知你自己去挂')
          .fontSize(12)
          .fontColor('#7b8781')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column() {
        Text(this.running ? '监听中' : '已停止')
          .fontSize(12)
          .fontColor(this.running ? '#0f6e56' : '#7b8781')
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor(this.running ? '#e5f3ee' : '#eef0ef')
          .borderRadius(20)
        Button(this.running ? '停止' : '开始监听')
          .fontSize(14)
          .height(38)
          .margin({ top: 8 })
          .backgroundColor(this.running ? '#c44536' : '#0f6e56')
          .onClick(() => {
            this.start();
          })
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(18)
    .backgroundColor(Color.White)
    .borderRadius(18)
    .margin({ bottom: 12 })
  }

  @Builder
  SlotCard(item: SlotItem) {
    Column() {
      Row() {
        Text(item.hospital)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#14201b')
        Blank()
        Text('余 ' + item.remaining.toString())
          .fontSize(13)
          .fontColor(item.remaining > 0 ? '#0f6e56' : '#c44536')
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')

      Row() {
        Text(item.date + '  ' + item.period)
          .fontSize(14)
          .fontColor('#34443c')
          .layoutWeight(1)
        if (item.isExpert) {
          Text('专家')
            .fontSize(11)
            .fontColor('#8a5a00')
            .backgroundColor('#fff2d8')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(4)
        }
      }
      .width('100%')
      .margin({ top: 6 })

      Row() {
        Text(item.doctor.length > 0 ? item.doctor : '不指定医生')
          .fontSize(12)
          .fontColor('#7b8781')
          .layoutWeight(1)
        Text(item.fee)
          .fontSize(12)
          .fontColor('#7b8781')
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(14)
  }

  @Builder
  SlotsView() {
    Column() {
      Row() {
        Text('当前号源')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#14201b')
        Blank()
        Button('立即查询')
          .fontSize(12)
          .height(30)
          .backgroundColor('#e5f3ee')
          .fontColor('#0f6e56')
          .onClick(() => {
            this.refresh();
          })
      }
      .width('100%')
      .margin({ bottom: 10 })

      if (this.loading) {
        Text('正在查询复旦号源…')
          .fontSize(13)
          .fontColor('#0f6e56')
          .width('100%')
          .padding(12)
          .backgroundColor('#e5f3ee')
          .borderRadius(10)
          .margin({ bottom: 10 })
      }

      if (this.slots.length === 0) {
        Column() {
          Text('还没有号源')
            .fontSize(16)
            .fontColor('#34443c')
          Text('设置好医院、科室、日期后点“开始监听”')
            .fontSize(12)
            .fontColor('#7b8781')
            .margin({ top: 6 })
        }
        .width('100%')
        .padding({ top: 60, bottom: 60 })
        .backgroundColor(Color.White)
        .borderRadius(18)
      } else {
        List({ space: 10 }) {
          ForEach(this.slots, (item: SlotItem) => {
            ListItem() {
              this.SlotCard(item)
            }
          }, (item: SlotItem) => item.id)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }

  @Builder
  FieldLabel(label: string) {
    Text(label)
      .fontSize(12)
      .fontColor('#7b8781')
      .margin({ bottom: 6 })
  }

  @Builder
  ConfigView() {
    Scroll() {
      Column() {
        Column() {
          Text('监听设置')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#14201b')
            .width('100%')
            .margin({ bottom: 12 })

          Text('快速导入登录态')
            .fontSize(14)
            .fontColor('#14201b')
            .width('100%')
          Text('把微信里抓到的整条 cURL 粘进来，自动拆 token / Cookie。')
            .fontSize(11)
            .fontColor('#7b8781')
            .width('100%')
            .margin({ top: 2, bottom: 6 })
          TextArea({ text: this.curlText, placeholder: "curl 'https://h5.wdjky.com/...' -H 'token: ...'" })
            .height(86)
            .fontSize(11)
            .backgroundColor('#f5f6f5')
            .onChange((v: string) => {
              this.curlText = v;
            })
          Button('解析并填入')
            .height(34)
            .margin({ top: 6, bottom: 12 })
            .backgroundColor('#e5f3ee')
            .fontColor('#0f6e56')
            .onClick(() => {
              this.importCurl();
            })

          this.FieldLabel('医院')
          Select([{ value: '上海新华医院' }, { value: '复旦大学附属儿科医院' }])
            .selected(this.isXinhua() ? 0 : 1)
            .value(this.hospital)
            .width('100%')
            .onSelect((index: number, value?: string) => {
              if (value !== undefined) {
                this.applyHospital(value);
              }
            })

          Row({ space: 10 }) {
            Column() {
              this.FieldLabel('科室')
              TextInput({ text: this.department, placeholder: '科室名称' })
                .onChange((v: string) => {
                  this.department = v;
                })
            }
            .layoutWeight(1)

            Column() {
              this.FieldLabel('科室代码')
              TextInput({ text: this.deptId, placeholder: '如 12004000' })
                .onChange((v: string) => {
                  this.deptId = v;
                })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 12 })

          Row({ space: 10 }) {
            Column() {
              this.FieldLabel('开始日期')
              TextInput({ text: this.dateStart, placeholder: 'YYYY-MM-DD' })
                .onChange((v: string) => {
                  this.dateStart = v;
                })
            }
            .layoutWeight(1)

            Column() {
              this.FieldLabel('结束日期')
              TextInput({ text: this.dateEnd, placeholder: 'YYYY-MM-DD' })
                .onChange((v: string) => {
                  this.dateEnd = v;
                })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 12 })

          if (!this.isXinhua()) {
            this.FieldLabel('类型')
            Select([{ value: '自助预约' }, { value: '当日挂号' }])
              .selected(this.bookingMode === 'register' ? 1 : 0)
              .value(this.bookingMode === 'register' ? '当日挂号' : '自助预约')
              .width('100%')
              .onSelect((index: number, value?: string) => {
                this.bookingMode = index === 1 ? 'register' : 'appointment';
              })
          }

          Row({ space: 10 }) {
            Column() {
              this.FieldLabel('医生')
              TextInput({ text: this.doctor, placeholder: '不填=所有医生' })
                .onChange((v: string) => {
                  this.doctor = v;
                })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 12 })

          Row({ space: 10 }) {
            Column() {
              this.FieldLabel('最低价')
              TextInput({ text: this.priceMin, placeholder: '不限' })
                .type(InputType.Number)
                .onChange((v: string) => {
                  this.priceMin = v;
                })
            }
            .layoutWeight(1)

            Column() {
              this.FieldLabel('最高价')
              TextInput({ text: this.priceMax, placeholder: '不限' })
                .type(InputType.Number)
                .onChange((v: string) => {
                  this.priceMax = v;
                })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 12 })

          Row() {
            Column() {
              Text('查询专家号')
                .fontSize(14)
                .fontColor('#14201b')
              Text('关闭后只查普通/专科')
                .fontSize(11)
                .fontColor('#7b8781')
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Toggle({ type: ToggleType.Switch, isOn: this.includeExpert })
              .onChange((isOn: boolean) => {
                this.includeExpert = isOn;
              })
          }
          .width('100%')
          .margin({ top: 16 })

          if (!this.isXinhua()) {
            Divider()
              .margin({ top: 18, bottom: 12 })
            Text('复旦登录态')
              .fontSize(14)
              .fontColor('#14201b')
              .width('100%')
            Text('token 过期时，从微信里抓一条新请求，把 token / accountId / userId 粘进来。')
              .fontSize(11)
              .fontColor('#7b8781')
              .width('100%')
              .margin({ top: 4, bottom: 8 })

            TextInput({ text: this.fdToken, placeholder: 'token' })
              .margin({ top: 6 })
              .onChange((v: string) => {
                this.fdToken = v;
              })
            TextInput({ text: this.fdAccount, placeholder: 'accountId' })
              .margin({ top: 6 })
              .onChange((v: string) => {
                this.fdAccount = v;
              })
            TextInput({ text: this.fdUser, placeholder: 'userId' })
              .margin({ top: 6 })
              .onChange((v: string) => {
                this.fdUser = v;
              })
            Button('测试加密')
              .height(34)
              .margin({ top: 8 })
              .backgroundColor('#e5f3ee')
              .fontColor('#0f6e56')
              .onClick(async () => {
                try {
                  const result = await this.fudan.testCrypto();
                  this.log(result);
                } catch (e) {
                  this.log('加密测试失败：' + (e as Error).message);
                }
              })
          }

          if (this.isXinhua()) {
            Divider()
              .margin({ top: 18, bottom: 12 })
            Text('新华登录态')
              .fontSize(14)
              .fontColor('#14201b')
              .width('100%')
            Text('Cookie 过期时，从微信 H5 抓一条 /common/api 请求，把 Cookie 粘进来。')
              .fontSize(11)
              .fontColor('#7b8781')
              .width('100%')
              .margin({ top: 4, bottom: 8 })
            TextInput({ text: this.xhCookie, placeholder: 'JSESSIONID=...' })
              .margin({ top: 6 })
              .onChange((v: string) => {
                this.xhCookie = v;
              })
          }

          Button('应用设置并查询')
            .width('100%')
            .height(42)
            .margin({ top: 18 })
            .backgroundColor('#0f6e56')
            .onClick(() => {
              this.applySettings();
            })

          Text('复旦已接真实接口（医生/日期/专家）；新华暂为模拟数据。后台轮询和通知下一步接入。')
            .fontSize(11)
            .fontColor('#a0aaa5')
            .width('100%')
            .margin({ top: 12 })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(18)
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  LogsView() {
    Column() {
      Row() {
        Text('运行日志')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#14201b')
        Blank()
        Button('清空')
          .fontSize(12)
          .height(28)
          .backgroundColor('#eef0ef')
          .fontColor('#34443c')
          .onClick(() => {
            this.logs = [];
          })
      }
      .width('100%')
      .margin({ bottom: 10 })

      if (this.logs.length === 0) {
        Text('还没有日志')
          .fontSize(13)
          .fontColor('#7b8781')
          .width('100%')
          .padding(20)
          .backgroundColor(Color.White)
          .borderRadius(14)
      } else {
        List({ space: 6 }) {
          ForEach(this.logs, (item: LogItem) => {
            ListItem() {
              Row() {
                Text(item.time)
                  .fontSize(11)
                  .fontColor('#a0aaa5')
                  .width(64)
                Text(item.text)
                  .fontSize(12)
                  .fontColor('#34443c')
                  .layoutWeight(1)
              }
              .width('100%')
              .padding(10)
              .backgroundColor(Color.White)
              .borderRadius(8)
            }
          }, (item: LogItem) => item.id)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }

  build() {
    Column() {
      this.Header()

      Web({ src: $rawfile('crypto.html'), controller: this.webController })
        .onPageEnd(() => {
          this.webReady = true;
        })
        .javaScriptAccess(true)
        .javaScriptProxy({
          object: this.xinhuaBridge,
          name: 'hmtBridge',
          methodList: ['onResult'],
          controller: this.webController
        })
        .width(1)
        .height(1)
        .opacity(0.01)

      Tabs({ barPosition: BarPosition.Start }) {
        TabContent() {
          this.SlotsView()
        }
        .tabBar('号源')

        TabContent() {
          this.ConfigView()
        }
        .tabBar('设置')

        TabContent() {
          this.LogsView()
        }
        .tabBar('日志')
      }
      .layoutWeight(1)
      .barMode(BarMode.Fixed)
      .onChange((index: number) => {
        this.activeTab = index;
      })
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor('#f4f6f5')
  }
}
