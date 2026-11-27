# 号源监听 · HarmonyOS 7

独立鸿蒙 App（方案 B）。当前是第一阶段：

- ArkTS / ArkUI 页面：号源、设置、日志；
- 复旦真实接口已接：SM2 请求加密、RSA 回包解密、医生/日期/专家筛选；
- 新华真实接口已接：请求走 `/common/api`，回包用隐藏 WebView 跑 `xh_crypto.js` 解密；
- 配置持久化、前台轮询、本地通知已接；
- 后台长时任务尝试过 DATA_TRANSFER（normal/live view/旧 API），Mate 60 模拟器均返回 9800005「bgMode is invalid」，目前只有前台轮询有效；
- 复旦/新华加解密已用模拟器自测：SM2 密文 210 字符（04 开头），RSA 解出 RSA_OK。

## 在 DevEco 里跑

1. 打开 DevEco Studio 26，打开本目录 `harmony/`；
2. 等 Sync 完成（SDK 用 IDE 自带的 26.0.1 Beta1）；
3. 手机开启开发者模式 + USB 调试，连上 Mac；
4. File → Project Structure → Signing Configs → 勾选自动签名（登录华为账号）；
5. 选择真机，点 Run。

命令行构建（不签名）：

```bash
export PATH="/Applications/DevEco-Studio.app/Contents/tools/node/bin:$PATH"
export DEVECO_SDK_HOME="/Applications/DevEco-Studio.app/Contents/sdk"
/Applications/DevEco-Studio.app/Contents/tools/hvigor/bin/hvigorw \
  assembleHap --mode module -p product=default -p module=entry@default \
  -p buildMode=debug --no-daemon
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`

## 复旦登录态

仓库里的 token / accountId / userId / 就诊人 ID 都是空的，首次使用请在 App 里粘贴 cURL 或手动填写；不要把真实 token 提交回仓库。

复旦 token 会过期。过期后 App 查询会报 `code=11 令牌token过期`。

在 App「设置 → 复旦登录态」里填：

- `token`
- `accountId`
- `userId`

patient id（`userFamilyId` / `medicalCardId`）默认留空，不写入仓库；接口需要时在 `FudanClient.ets` 顶部常量里填自己的就诊人 ID。

抓包方式与 Mac 版相同：微信里打开复旦 H5，用 Proxyman/Charles 抓一条 `/gw/palm-hospital-*` 请求，复制 cURL，从 header 取 `token`，从 body 取 `accountId`，从登录/就诊人响应取 `userId`。

## 新华登录态

新华用 Cookie（`JSESSIONID`）。在 App「设置 → 新华登录态」里粘贴 Cookie。
过期后接口会跳登录或返回 HTML，App 会报「新华登录态失效」。

## Mate 60 模拟器

已在 `Mate 60`（HarmonyOS 7.0.0 / API 26.0.1）模拟器上安装并启动。
模拟器里的安装包用 OpenHarmony 测试证书签名，路径：

`entry/build/default/outputs/default/entry-default-signed.hap`

这个签名只适合模拟器/OpenHarmony；真机需要 DevEco 自动签名或华为正式证书。

## 已知限制

- 复旦 token、新华 Cookie 都会过期，App 只负责保存和提示，不能自动登录微信；
- 后台轮询：`DATA_TRANSFER` 连续任务在 Mate 60 模拟器被系统拒绝（9800005），目前只有前台轮询；要后台需要改 WorkScheduler 或把监听放服务器；
- 新华解密依赖隐藏 WebView，后台时 WebView 可能被挂起，后续要评估。

## 文件

- `entry/src/main/ets/pages/Index.ets`：页面、设置、日志、前台轮询；
- `entry/src/main/ets/service/FudanClient.ets`：复旦 HTTP + SM2/RSA；
- `entry/src/main/ets/service/XinhuaClient.ets`：新华 HTTP；
- `entry/src/main/ets/service/XinhuaBridge.ets` + `resources/rawfile/`：WebView 解密桥；
- `entry/src/main/ets/service/ConfigStore.ets`：配置持久化；
- `entry/src/main/ets/service/NotificationService.ets`：本地通知；
- `entry/src/main/ets/service/BackgroundService.ets`：后台长时任务；
- `entry/src/main/ets/model/Types.ets`：数据模型。
