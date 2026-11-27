export class TargetConfig {
  hospital: string = '上海新华医院';
  adapter: string = 'xinhua';
  department: string = '儿呼吸内科';
  deptId: string = '12004000';
  campus: string = '杨浦院区';
  dateStart: string = '2026-12-04';
  dateEnd: string = '2026-12-04';
  doctor: string = '';
  includeExpert: boolean = true;
  priceMin: string = '';
  priceMax: string = '';
  bookingMode: string = 'appointment';
}

export class SlotItem {
  id: string = '';
  hospital: string = '';
  department: string = '';
  date: string = '';
  period: string = '';
  doctor: string = '';
  remaining: number = 1;
  fee: string = '';
  isExpert: boolean = false;
}

export class LogItem {
  id: string = '';
  time: string = '';
  text: string = '';
}
