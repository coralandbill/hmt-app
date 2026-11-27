import { http } from '@kit.NetworkKit';
import { XinhuaBridge } from './XinhuaBridge';

const BASE: string = 'https://h5.wdjky.com/gw/';
const TOKEN: string = '';
const ACCOUNT_ID: string = '';
const USER_ID: string = '';
const CHANNEL_CODE: string = '210601';
const APP_ID: string = '90d9dd08835b437b881cb5d9ebf3520a';
const LIGHT_APP_CODE: string = '430108';
const HOSPITAL_ID: string = 'e93c80ce8df14aa1a05ad22d3812704d';
const BRANCH_CODE: string = '1000';
const USER_FAMILY_ID: string = '';
const MEDICAL_CARD_ID: string = '';
const RSA_PUBLIC_B64: string = 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAyh1cjfBUGCDu2M8eYxq8IoIW0X1Up8RFIvLTfq5YspgF1SZ3sbCAESsNobbMnjRl1cCpceBng2Wu2hwTdC7QTBPIG7z42PkW9QP9X435fICr3FGJ4CPl6wAULwVVxinyZ8jn9WMfNh7u3LkxMAVX+8g9rKv6IaYLBiQSGREuZIowsQPotTev8UJGiTSz0Iw28S3/r5lKsP0LzC5scbUrJqfKL34B5KgV+Fv1JRazrkqiG+wbZp+7D8PZ1Obe3SicL2FdmMPN3FEoGYg8JcHEXXq9lj2CbMPoXQBdGeROmNVuhL0w1lpPyMPc9GIRxGkxsHHgmJMHBtwWqEz1iEa3OwIDAQAB';
const RSA_TEST_CIPHER: string = 'm+N6TAvJKVcx07LHePhRDEPaZHwpHf7VhyoCZwbKMSgDBUQVZKm0vBX5aX+v5BI//I9hEHOHJS0r7GeN3guujya88pyX0yU8LJJdT68NIi3j+zS/lqw6Hp8+sS0Q7yYchaKH1jSVUvWmfAIF0eHqKhYLPd8kJOZ2U20iSmlyP3L9WWU37Ykm8TauDLKFJQ6+EzL3RpUfhBdzvM+HfRYOHra0WJpSc0fMV4v0qfCMgRMyj8qJreju0HcN1V2BPdob2mzD0z3znG9xCDHFy4oK/dGfLWcqysRvnn4zqQRcwMFogtmJiOAKuiMztrXXaGRAh9nVy50eGFudOMB7MH84/Q==';
const RSA_PRIVATE_PEM: string = [
  '-----BEGIN PRIVATE KEY-----',
  'MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQDKHVyN8FQYIO7Y',
  'zx5jGrwighbRfVSnxEUi8tN+rliymAXVJnexsIARKw2htsyeNGXVwKlx4GeDZa7a',
  'HBN0LtBME8gbvPjY+Rb1A/1fjfl8gKvcUYngI+XrABQvBVXGKfJnyOf1Yx82Hu7c',
  'uTEwBVf7yD2sq/ohpgsGJBIZES5kijCxA+i1N6/xQkaJNLPQjDbxLf+vmUqw/QvM',
  'LmxxtSsmp8ovfgHkqBX4W/UlFrOuSqIb7Btmn7sPw9nU5t7dKJwvYV2Yw83cUSgZ',
  'iDwlwcRder2WPYJsw+hdAF0Z5E6Y1W6EvTDWWk/Iw9z0YhHEaTGwceCYkwcG3Bao',
  'TPWIRrc7AgMBAAECggEAHctYQoBEFU59hy55H0jopPmiXX1pRlXzjyRWsx0GbEVm',
  'zrYd/O604lMDbmxhG41D2c/N6sCW4dLShMqQv5bLE/vyisw/rtSBYtsUtcpbFdRu',
  'AUtv1L/V+9+GGixiKZUza8M9FnpnNnY25gjSzG5tOuuY0+SCOgWdKGmW1WUn/p/x',
  'Ws0gUZUfTPV2OkpB5FeG6ceq1tl+/FhnhT24DRV3yOxxjPpNxGvGOrYcScJ7bfv5',
  'fQzuS+xjr4ktxZjSohkBly/+FyG5zUqWm+yN1C7Rct4RhczfhgKRm9pPGW0oP3Py',
  '8ijy+1YTYbX9cZmN7HSNx+DByFBHKL9+w0ohGGhPqQKBgQDoo8kV562mNoncMhyF',
  'ZgQnnrOfUr9fEuSgvaJRrrCGJqTZVnI51myiDtNeRTmDlQWP81xlgqYgmmHBsZTg',
  'YV4Rwqv3LdhhGkRXYzG0xAPGhLCIjPqWsZLZJj0tgg+pH0TeMwe4KrqhVi35SJa8',
  '7yc92iebXZBMWeuLXoYgmjN+ZwKBgQDeaOawLWX6F95AAKTorumX4uDa+6xSOSBl',
  '0c6N9IDRqnFEYsLxxW1U8wmVQvJ8zIUhmzVXlkOLQCANaX+eN6Wp0eqnfoG5k3ty',
  'wyHiHnIjAXpAYYRIlZaO2FMgOyjJfxI1lgz90Rc/y9/5dqpM9nlNGS8eYdQ9GXWU',
  'F2E6I6TUDQKBgQDkYx7fjWHR4or3DI8pexyrFMd8q0zK9o5TK7h1/ky4dqmx4Icl',
  'NtfRRULGsqki/6LFToIv+dJEAavk7wScP5qNTxNqB6z8rz/WlsBOmXynYM66T8UX',
  'Od9TpZG74oqjWtpOVcTHTdOI3kUmDNhHRXW96DSn93PZMRHn8fU1foz9EwKBgBYe',
  'rMLc4QWMligbaEtUCht3DxH4cd0DnXtC8J4hsSYpI3a/s8/D6OnH+i4EKIXM+Xis',
  'LRP29+TDjeyHj4+2zR0kqYfbBx/j0SVKzvXkPUnJ/dSlXjix1/WBAlN0TswrfS4j',
  'LEuaHgvURQRUjv90i//k/1CwPiGNhKoj4SGdJemJAoGATiDgORYWVMtwQYtyGz+W',
  'blZztp1ydeX4l/ZZOs4EGCb2mCrFuNluLRCb4oGnY1xM4QAdpa/p/gZIhFuGknf8',
  'DGb62FD31315oEmyw4/lErCYRB95m8+C5s6Mdkt7cyeQawFDmzkehLsDMIfgX2iN',
  'ugoxUNRqVKbzE6G4ft8erJs=',
  '-----END PRIVATE KEY-----'
].join('\n');

interface PublicKeyData {
  sm2PublicSecret: string;
  secretKey: string;
}

interface PublicKeyResponse {
  code: number;
  msg?: string;
  data?: PublicKeyData;
}

interface ResourceItem {
  resourceCode?: string;
  resourceName?: string;
}

interface DetailItem {
  scheduleDate?: string;
  startTime?: string;
  endTime?: string;
  amount?: string;
  status?: number;
  remainNum?: string;
  scheduleTypeName?: string;
  scheduleId?: string;
}

interface BranchItem {
  branchName?: string;
  detailList?: DetailItem[];
}

interface GroupItem {
  branchList?: BranchItem[];
  detailList?: DetailItem[];
}

interface ScheduleResponse {
  code: number;
  msg?: string;
  data?: GroupItem[];
}

export class FudanSlot {
  date: string = '';
  period: string = '';
  doctor: string = '';
  remaining: number = 0;
  fee: string = '';
  isExpert: boolean = false;
  slotId: string = '';
}

export class FudanAuth {
  token: string = TOKEN;
  accountId: string = ACCOUNT_ID;
  userId: string = USER_ID;
  userFamilyId: string = USER_FAMILY_ID;
  medicalCardId: string = MEDICAL_CARD_ID;
}

class PlainData {
  accountId: string = ACCOUNT_ID;
  userId: string = USER_ID;
  channelCode: string = CHANNEL_CODE;
  hospitalId: string = HOSPITAL_ID;
  branchCode: string = BRANCH_CODE;
  secondDeptCode: string = '';
  resourceType: number = 1;
  resourceCode: string = '';
  outpatientTypeCode: string = '1';
  scheduleType: string = '99';
  planDays: string = '28';
  scheduleDate: string = '';
  teamCode: string = '';
  scheduleTypeCodeList: string[] = [];
  userFamilyId: string = USER_FAMILY_ID;
  medicalCardId: string = MEDICAL_CARD_ID;
  publicKey: string = RSA_PUBLIC_B64;
  secretKey: string = '';
}

function looksExpert(text: string): boolean {
  if (text.includes('普通') || text.includes('专科')) {
    return false;
  }
  return text.includes('专家') || text.includes('特需') || text.includes('主任') || text.includes('高级');
}

function delay(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => {
    setTimeout(() => {
      resolve();
    }, ms);
  });
}

export class FudanClient {
  private cachedKeys: PublicKeyData | null = null;
  private keysAt: number = 0;
  private lastRequest: number = 0;
  private auth: FudanAuth = new FudanAuth();
  private mode: string = 'appointment';
  private bridge: XinhuaBridge;

  constructor(bridge: XinhuaBridge) {
    this.bridge = bridge;
  }

  setAuth(auth: FudanAuth): void {
    this.auth = auth;
    this.cachedKeys = null;
  }

  setMode(mode: string): void {
    this.mode = mode;
  }

  async testCrypto(): Promise<string> {
    let keys: PublicKeyData;
    try {
      keys = await this.getKeys();
    } catch (e) {
      throw new Error('GETKEY: ' + (e as Error).message);
    }
    let sm2 = '';
    try {
      sm2 = await this.sm2Encrypt('hello', keys.sm2PublicSecret);
    } catch (e) {
      throw new Error('SM2: ' + (e as Error).message);
    }
    let rsa = '';
    try {
      rsa = await this.rsaDecrypt(RSA_TEST_CIPHER);
    } catch (e) {
      throw new Error('RSA: ' + (e as Error).message);
    }
    return 'SM2 密文 ' + sm2.length.toString() + ' 字符，前缀 ' + sm2.substring(0, 2) + '；RSA 解密 ' + rsa;
  }

  private async getKeys(): Promise<PublicKeyData> {
    if (this.cachedKeys !== null && Date.now() - this.keysAt < 300000) {
      return this.cachedKeys;
    }
    const req = http.createHttp();
    try {
      const resp = await req.request(BASE + 'palm-hospital-get-public-key', {
        method: http.RequestMethod.POST,
        header: { 'Content-Type': 'application/json' },
        extraData: JSON.stringify({ channelCode: CHANNEL_CODE, hospitalId: HOSPITAL_ID }),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 20000
      });
      const body = JSON.parse(resp.result.toString()) as PublicKeyResponse;
      if (body.code !== 0 || body.data === undefined) {
        throw new Error('拿不到复旦加密公钥');
      }
      this.cachedKeys = body.data;
      this.keysAt = Date.now();
      return body.data;
    } finally {
      req.destroy();
    }
  }

  private async sm2Encrypt(text: string, derBase64: string): Promise<string> {
    const payload = JSON.stringify({ text: text, der: derBase64 });
    const cipher = await this.bridge.fudanSm2(payload);
    if (cipher.length < 20) {
      throw new Error('SM2 加密返回异常');
    }
    return cipher;
  }

  private async rsaDecrypt(cipherBase64: string): Promise<string> {
    const payload = JSON.stringify({ data: cipherBase64, pem: RSA_PRIVATE_PEM });
    const plain = await this.bridge.fudanRsa(payload);
    if (plain.length === 0) {
      throw new Error('RSA 解密返回空');
    }
    return plain;
  }

  private async post(endpoint: string, plain: PlainData): Promise<ScheduleResponse> {
    const keys = await this.getKeys();
    plain.accountId = this.auth.accountId;
    plain.userId = this.auth.userId;
    plain.userFamilyId = this.auth.userFamilyId;
    plain.medicalCardId = this.auth.medicalCardId;
    plain.secretKey = keys.secretKey;
    const json = JSON.stringify(plain);
    const timestamp = Date.now().toString();
    let nonce = '';
    for (let i = 0; i < 32; i++) {
      nonce += Math.floor(Math.random() * 16).toString(16);
    }
    const signText = timestamp + '_' + nonce + '_' + json;
    const sign = await this.sm2Encrypt(signText, keys.sm2PublicSecret);
    const data = await this.sm2Encrypt(json, keys.sm2PublicSecret);

    const wait = 700 - (Date.now() - this.lastRequest);
    if (wait > 0) {
      await delay(wait);
    }
    this.lastRequest = Date.now();

    const headers: Record<string, string> = {
      'token': this.auth.token,
      'channelCode': CHANNEL_CODE,
      'appid': APP_ID,
      'lightAppCode': LIGHT_APP_CODE,
      'timestamp': timestamp,
      'palmTimestamp': timestamp,
      'nonceStr': nonce,
      'palmSign': sign,
      'palmKey': keys.secretKey,
      'Content-Type': 'application/json'
    };
    const req = http.createHttp();
    try {
      const resp = await req.request(BASE + endpoint, {
        method: http.RequestMethod.POST,
        header: headers,
        extraData: JSON.stringify({ accountId: this.auth.accountId, data: data }),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 25000
      });
      const body = JSON.parse(resp.result.toString()) as ScheduleResponse;
      if (body.code !== 0) {
        throw new Error('复旦接口 code=' + body.code.toString() + ' ' + (body.msg ?? ''));
      }
      return body;
    } finally {
      req.destroy();
    }
  }

  private async fetchResources(deptId: string): Promise<ResourceItem[]> {
    const plain = new PlainData();
    plain.secondDeptCode = deptId;
    const endpoint = this.mode === 'register'
      ? 'palm-hospital-register-resource-list'
      : 'palm-hospital-appointment-resource-list';
    const body = await this.post(endpoint, plain);
    const data = body.data as ResourceItem[];
    return data ?? [];
  }

  private async fetchPicker(deptId: string, code: string): Promise<GroupItem[]> {
    const plain = new PlainData();
    plain.secondDeptCode = deptId;
    plain.resourceCode = code;
    const endpoint = this.mode === 'register'
      ? 'palm-hospital-register-resource-scheduling-list-days'
      : 'palm-hospital-appointment-resource-scheduling-list-by-picker-days';
    const body = await this.post(endpoint, plain);
    return body.data ?? [];
  }

  private async decryptDetail(detail: DetailItem): Promise<DetailItem> {
    if (detail.scheduleDate !== undefined && detail.scheduleDate.length > 100) {
      try {
        detail.scheduleDate = await this.rsaDecrypt(detail.scheduleDate);
      } catch (e) {
      }
    }
    if (detail.remainNum !== undefined && detail.remainNum.length > 100) {
      try {
        detail.remainNum = await this.rsaDecrypt(detail.remainNum);
      } catch (e) {
      }
    }
    return detail;
  }

  async fetchSlots(deptId: string, startDate: string, endDate: string, doctor: string): Promise<FudanSlot[]> {
    const resources = await this.fetchResources(deptId);
    let selected: ResourceItem[] = [];
    const wanted = doctor.trim();
    for (let i = 0; i < resources.length; i++) {
      const name = resources[i].resourceName ?? '';
      if (wanted.length === 0 || name.includes(wanted) || wanted.includes(name)) {
        selected.push(resources[i]);
      }
    }
    const out: FudanSlot[] = [];
    for (let i = 0; i < selected.length && i < 40; i++) {
      const code = selected[i].resourceCode ?? '';
      if (code.length === 0) {
        continue;
      }
      const groups = await this.fetchPicker(deptId, code);
      for (let g = 0; g < groups.length; g++) {
        const group = groups[g];
        let branches: BranchItem[] = group.branchList ?? [];
        if (branches.length === 0) {
          const single = new Object() as BranchItem;
          single.branchName = '';
          single.detailList = group.detailList ?? [];
          branches = [single];
        }
        for (let b = 0; b < branches.length; b++) {
          const details = branches[b].detailList ?? [];
          for (let d = 0; d < details.length; d++) {
            const detail = await this.decryptDetail(details[d]);
            const date = detail.scheduleDate ?? '';
            if (date < startDate || date > endDate) {
              continue;
            }
            const status = detail.status ?? 0;
            let remain = 0;
            try {
              remain = parseInt(detail.remainNum ?? '0');
            } catch (e) {
              remain = 0;
            }
            if (status !== 0 && remain <= 0) {
              continue;
            }
            const start = detail.startTime ?? '';
            const end = detail.endTime ?? '';
            const typeName = detail.scheduleTypeName ?? '';
            const slot = new FudanSlot();
            slot.date = date;
            slot.period = start + '-' + end + (typeName.length > 0 ? ' ' + typeName : '');
            slot.doctor = selected[i].resourceName ?? '';
            slot.remaining = status === 0 && remain <= 0 ? 1 : remain;
            slot.fee = (detail.amount ?? '') + '元';
            slot.isExpert = looksExpert(typeName);
            slot.slotId = detail.scheduleId ?? '';
            out.push(slot);
          }
        }
      }
    }
    return out;
  }
}
