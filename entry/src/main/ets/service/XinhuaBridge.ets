import { webview } from '@kit.ArkWeb';

interface BridgeResult {
  ok: boolean;
  data?: string;
  error?: string;
}

export class XinhuaBridge {
  private controller: webview.WebviewController;
  private resolveFn: ((value: string) => void) | null = null;
  private rejectFn: ((reason: Error) => void) | null = null;
  private timer: number = -1;

  constructor(controller: webview.WebviewController) {
    this.controller = controller;
  }

  onResult(result: string): void {
    let parsed: BridgeResult;
    try {
      parsed = JSON.parse(result) as BridgeResult;
    } catch (e) {
      this.finishError(new Error('解密返回格式错误'));
      return;
    }
    if (parsed.ok && parsed.data !== undefined) {
      this.finishOk(parsed.data);
    } else {
      this.finishError(new Error(parsed.error ?? '解密失败'));
    }
  }

  private finishOk(value: string): void {
    const fn = this.resolveFn;
    this.clear();
    if (fn !== null) {
      fn(value);
    }
  }

  private finishError(error: Error): void {
    const fn = this.rejectFn;
    this.clear();
    if (fn !== null) {
      fn(error);
    }
  }

  private clear(): void {
    if (this.timer >= 0) {
      clearTimeout(this.timer);
      this.timer = -1;
    }
    this.resolveFn = null;
    this.rejectFn = null;
  }

  call(script: string): Promise<string> {
    return new Promise<string>((resolve: (value: string) => void, reject: (reason: Error) => void) => {
      this.clear();
      this.resolveFn = resolve;
      this.rejectFn = reject;
      this.timer = setTimeout(() => {
        this.finishError(new Error('解密超时'));
      }, 10000);
      this.controller.runJavaScript(script).catch((e: Error) => {
        this.finishError(new Error('解密脚本执行失败：' + e.message));
      });
    });
  }

  decrypt(encrypted: string): Promise<string> {
    return this.call('decryptToJson(' + JSON.stringify(encrypted) + ')');
  }

  fudanSm2(payload: string): Promise<string> {
    return this.call('fudanSm2(' + JSON.stringify(payload) + ')');
  }

  fudanRsa(payload: string): Promise<string> {
    return this.call('fudanRsa(' + JSON.stringify(payload) + ')');
  }
}
