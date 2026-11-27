import { http } from '@kit.NetworkKit';
import { XinhuaBridge } from './XinhuaBridge';

const BASE: string = 'https://xinhua.51tingyi.com';
const UA: string = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/144.0.0.0 Safari/537.36 NetType/WIFI MicroMessenger/7.0.20.1781(0x6700143B) MacWechat/3.8.7(0x13080712) UnifiedPCMacWechat(0xf2642036) XWEB/26154 Flue';

interface XinhuaDoctor {
  id?: string;
  name?: string;
}

interface XinhuaListResponse {
  list?: XinhuaDoctor[];
}

interface XinhuaClinicItem {
  date?: string;
  status?: number;
  accuratenum?: string;
  time?: string;
  type?: string;
  regfee?: string;
  ctid?: string;
  statustext?: string;
}

interface XinhuaDetail {
  cliniclist?: Record<string, Record<string, XinhuaClinicItem[]>>;
  name?: string;
}

interface Envelope {
  d?: string;
  t?: string;
}

export class XinhuaAuth {
  cookie: string = '';
  hospitalId: string = '34';
  sectionCode: string = '12004000';
  campus: string = '杨浦院区';
}

export class XinhuaSlot {
  date: string = '';
  period: string = '';
  doctor: string = '';
  remaining: number = 0;
  fee: string = '';
  isExpert: boolean = false;
  slotId: string = '';
}

function looksExpert(text: string): boolean {
  if (text.includes('普通') || text.includes('专科')) {
    return false;
  }
  return text.includes('专家') || text.includes('特需') || text.includes('主任') || text.includes('高级');
}

function encodeParams(params: Record<string, string>): string {
  const keys = Object.keys(params);
  let out = '';
  for (let i = 0; i < keys.length; i++) {
    if (i > 0) {
      out += '&';
    }
    out += encodeURIComponent(keys[i]) + '=' + encodeURIComponent(params[keys[i]]);
  }
  return out;
}

export class XinhuaClient {
  private bridge: XinhuaBridge;
  private auth: XinhuaAuth = new XinhuaAuth();

  constructor(bridge: XinhuaBridge) {
    this.bridge = bridge;
  }

  setAuth(auth: XinhuaAuth): void {
    this.auth = auth;
  }

  private async get(params: Record<string, string>, referer: string): Promise<string> {
    if (this.auth.cookie.trim().length === 0) {
      throw new Error('没有配置新华 Cookie');
    }
    const headers: Record<string, string> = {
      'Cookie': this.auth.cookie,
      'User-Agent': UA,
      'Accept': 'application/json, text/javascript, */*; q=0.01',
      'X-Requested-With': 'XMLHttpRequest',
      'Referer': referer
    };
    const req = http.createHttp();
    try {
      const resp = await req.request(BASE + '/common/api?' + encodeParams(params), {
        method: http.RequestMethod.GET,
        header: headers,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 25000
      });
      if (resp.responseCode !== 200) {
        throw new Error('新华接口 HTTP ' + resp.responseCode.toString());
      }
      const result = resp.result;
      let raw = typeof result === 'string' ? result : JSON.stringify(result);
      raw = raw.trim();
      if (raw.length === 0) {
        throw new Error('新华接口返回空，登录态可能失效');
      }
      if (raw.startsWith('{')) {
        const envelope = JSON.parse(raw) as Envelope;
        if (envelope.d !== undefined && envelope.t !== undefined) {
          raw = await this.bridge.decrypt(raw);
        }
      }
      if (raw.trim().startsWith('<')) {
        throw new Error('新华登录态失效，请更新 Cookie');
      }
      return raw;
    } finally {
      req.destroy();
    }
  }

  private formatDate(d: Date): string {
    const y = d.getFullYear().toString();
    const m = (d.getMonth() + 1).toString().padStart(2, '0');
    const day = d.getDate().toString().padStart(2, '0');
    return y + '-' + m + '-' + day;
  }

  async fetchSlotsRange(deptId: string, startDate: string, endDate: string, doctor: string): Promise<XinhuaSlot[]> {
    const out: XinhuaSlot[] = [];
    const start = new Date(startDate + 'T00:00:00');
    const end = new Date(endDate + 'T00:00:00');
    if (isNaN(start.getTime()) || isNaN(end.getTime())) {
      throw new Error('日期格式应为 YYYY-MM-DD');
    }
    const cursor = new Date(start.getTime());
    let guard = 0;
    while (cursor.getTime() <= end.getTime() && guard < 31) {
      const day = this.formatDate(cursor);
      const one = await this.fetchSlots(deptId, day, doctor);
      for (let i = 0; i < one.length; i++) {
        out.push(one[i]);
      }
      cursor.setDate(cursor.getDate() + 1);
      guard += 1;
    }
    return out;
  }

  async fetchSlots(deptId: string, date: string, doctorWanted: string): Promise<XinhuaSlot[]> {
    const doctorParams: Record<string, string> = {
      'cmd': 'DoctorList',
      'hospitalid': this.auth.hospitalId,
      'hissectioncode': deptId,
      'nowday': '0',
      'keyword': '',
      'clinictypeid': '0',
      'ipage': '1',
      'pagesize': '100',
      'type': '100',
      'sourcetype': '0',
      'ordertype': '',
      'selectday': date
    };
    const doctorRaw = await this.get(doctorParams, BASE + '/doctor/listnew');
    const doctorBody = JSON.parse(doctorRaw) as XinhuaListResponse;
    const doctors = doctorBody.list ?? [];
    const out: XinhuaSlot[] = [];
    const seen: string[] = [];
    for (let i = 0; i < doctors.length; i++) {
      const doctorId = doctors[i].id ?? '';
      if (doctorId.length === 0) {
        continue;
      }
      const detailParams: Record<string, string> = {
        'cmd': 'DoctorDetailMerge',
        'doctorid': doctorId,
        'nowday': '0',
        'platform': 'm',
        'md5ParamNames': 'doctorid'
      };
      const detailRaw = await this.get(detailParams, BASE + '/doctor/detail?id=' + doctorId);
      const detail = JSON.parse(detailRaw) as XinhuaDetail;
      const clinics = detail.cliniclist;
      if (clinics === undefined) {
        continue;
      }
      const districts = Object.keys(clinics);
      for (let d = 0; d < districts.length; d++) {
        const types = clinics[districts[d]];
        const typeKeys = Object.keys(types);
        for (let t = 0; t < typeKeys.length; t++) {
          const items = types[typeKeys[t]] ?? [];
          for (let k = 0; k < items.length; k++) {
            const item = items[k];
            if ((item.date ?? '') !== date) {
              continue;
            }
            const status = item.status ?? 0;
            let remain = 0;
            try {
              remain = parseInt(item.accuratenum ?? '0');
            } catch (e) {
              remain = 0;
            }
            if (status !== 2 && remain <= 0) {
              continue;
            }
            const time = (item.time ?? '').trim();
            const type = (item.type ?? typeKeys[t]).trim();
            const period = (time + ' ' + type).trim();
            const doctorName = doctors[i].name ?? detail.name ?? '';
            const wanted = doctorWanted.trim();
            if (wanted.length > 0 && !doctorName.includes(wanted) && !wanted.includes(doctorName)) {
              continue;
            }
            const fee = item.regfee ?? '';
            const key = date + '|' + period + '|' + doctorName + '|' + fee;
            let dup = false;
            for (let s = 0; s < seen.length; s++) {
              if (seen[s] === key) {
                dup = true;
                break;
              }
            }
            if (dup) {
              continue;
            }
            seen.push(key);
            const slot = new XinhuaSlot();
            slot.date = date;
            slot.period = period;
            slot.doctor = doctorName;
            slot.remaining = Math.max(1, remain);
            slot.fee = fee.length > 0 ? fee + '元' : '';
            slot.isExpert = looksExpert(period);
            slot.slotId = item.ctid ?? '';
            out.push(slot);
          }
        }
      }
    }
    return out;
  }
}
