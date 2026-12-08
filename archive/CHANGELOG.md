# 版本变更史（CHANGELOG）

本文件只记录**已经发生**的版本事实，来源为上游 tag 的提交历史与当时的 README。
写作口径：先版本、后要点；未验证的内容一律标注「未验证」，不把编译通过写成实车通过。

## 版本对齐表

| iOS 版本 | 安卓版本 | 说明 |
|---|---|---|
| `v1.0.6`（18） | — | 安卓 1.0.0 从这里分支 |
| `v1.0.7`（19） | `android-v1.0.7` | 安卓 1.0.7 以 iOS 1.0.7 为基础追加安卓侧改动 |
| — | `android-v1.0.0` | 安卓首个独立发布，早于 iOS 1.0.7 |

iOS 与安卓共享同一份仓库：`App/`、`Sources/`、`Tests/` 是 iOS 侧，`android/` 是安卓侧，`docs/` 两侧共用。

---

## 上游 iOS 版本

### 1.0.7（19）· 2026-12-01
- 修复凯越 625X 仪表投屏握手，一台实车确认出画。
- 九号 4.3 寸支持蓝牙配对与自动唤醒导航；收到有效仪表心跳才发送画面，失联后自动停发。
- 新增「设置 → 画面 → CarPlay 显示区域」，可为不同输出单独设置显示边距。
- 新增本田 NS150LA、NS125LA ABS 5 寸 TFT、张雪 500RR 25／26 款实验预设。
- BMS 卡片新增大字、拖动布局、剩余／总容量；新增电岭只读与小哈广播电量。
- 修复画中画关闭后有时无法重新开启。

### 1.0.6（18）· 2026-11-27
- 新增首驱 480×208 仪表投屏。
- 新增极核 AE4i Pro+ 仪表入口，改进春风尺寸协商、连接重试与编码恢复。
- 扩展可选 BMS 卡片与多品牌电池接入（新品牌、板型仍需对应硬件验证）。
- 新增其他摩托车仪表方案，改善连接诊断。

### 1.0.5（17）· 2026-11-25
- 新增极核 SE+ 5／5.5 寸、AE2 Pro 5 寸、春风 5／6.2 寸适配入口，调整仪表菜单顺序。
- 新增可选蚂蚁 ANT BMS 实时读取与电池卡片，默认关闭。
- App 与浏览器接收页支持中英文。
- 改进 Wi-Fi 密码保存、CarLife 发现、AirPlay 连接恢复；完善赞赏支持与贡献者名单。
- 设置新增「反馈与建议」。

### 1.0.4 · 2026-11-23
- 新增九号仪表适配，改进投屏连接。
- README 增加连接示意图与赞赏区。

### 1.0.3 · 2026-11-22
- 发布完整源码与中文首页。

### 1.0.2 · 2026-11-20 / 1.0.1 · 2026-11-19 / 1.0.0 · 2026-11-17
- 以文档与安装说明为主：双语 README、徽章、语言切换、侧载指引。

### 0.2 · 2026-11-14
- 首个可侧载的 IPA 与说明。

---

## 上游 Android 版本

### android-v1.0.7 · 2026-12-01
在 iOS 1.0.7 的能力之上，安卓侧独有改动：

- **九号车辆蓝牙配对与自动导航**：`NinebotVehicleBle.kt` / `NinebotBleProtocol.kt`。GATT 建连后先协商 MTU，再发现服务与订阅通知；按协商 MTU 计算写入上限，能整帧写入时一次写入并优先无响应写入。配对后保存密钥，后续启动用密钥认证并唤醒车辆导航。
- **九号 4.3 寸 JPEG 心跳门控**：`NinebotJpegHeartbeat.java`，收到当前会话的有效 RTCP 心跳回应后才开始发 JPEG，连续 4 秒无有效回应则结束仪表输出。
- **显示区域**：`OutputDisplayArea.kt`，按仪表型号设置左／右／上／下边距（像素），带可视化预览，最小保留 64px。
- **赞赏与支持者页**：`SupportContent.kt`、`SupporterStore.kt`、`assets/supporters.json`。
- 单元测试从 50 个增加到 **56** 个（新增 BLE 协议、JPEG 心跳测试）。
- 实车记录：Redmi K30 5G（Android 13）+ 九号 4.3 寸，覆盖首次 BLE 配对、密钥复用、导航唤醒与投屏。详见 `android/九号4.3寸实车验证.md`。

### android-v1.0.0 · 2026-11-27
- 安卓首个独立发布：同机 CarLife 接收（OPPO Car+ 组件）、本机预览与触控回传、Wi-Fi Direct 仪表投屏。
- 仪表预设：九号 5 寸、九号 7 寸（实验）、九号 4.3 寸（实验）、台铃 4.3 寸、极核 6.2 寸。
- 实车验证：OPPO PHB110（Android 16）+ 九号 KZ110 5 寸。

---

## 本地分支（本仓库改动，不属上游）

### `xiaomi/android-1.0.7` · 2026-12-02（当前工作分支）
- 新增 `CarLifeHost.java`：识别手机侧车联组件（OPPO Car+ / 小米 CarWith / 通用），决定入口、协议版本与开通道顺序。
- `CarLifeLink`：小米路径改为「先连 CMD → 发 CarLife 4.1 版本 → 再开其余通道」，其余宿主保持原顺序与 4.0。
- HU 设备信息在小米宿主上改用官方 `CarlifeDeviceInfo` 字段号；OPPO 路径保持原样。
- MEDIA／TTS／VR／DATA 若手机不开放则 8 秒后跳过；CMD／VIDEO／TOUCH 仍为必需。
- 独立安装包：`applicationId = com.xmz28.carwithin.xiaomi`、应用名「CarWithin 小米版」、versionCode 4，可与官方包共存。
- 独立包不参与官方更新检查（`AndroidUpdates.selfHosted`）。
- **本田 NWG150（实验）**：新增 `Transport.HONDA_TCP`、`StreamProfile.hondaNwg150()`（896×768@30/4 Mbps）
  与 `InstrumentModel.HONDA_NWG150`；`TailingConnection` 增加本田分支（官方包名、编码字段 3、
  `[u32 len][Annex-B]` 帧、SN 回 `0x201C0`、SWITCH_FRONT 超时补发），媒体尺寸以仪表 `0x10` 为准。
  `DeviceCatalog.hondaCandidate` 识别 `DIRECT-go-*-xxxxxx` / `DIRECT-LA-xxxxxx`。versionCode 5。
- **现场诊断增强**：连接日志从 30 条扩到 200 条并加 `HH:mm:ss` 时间戳，诊断页新增「复制全部日志」（剪贴板）。
  versionCode 6。
- **仪表发现失败排查**：P2P 每次发现变化都写一条 `P2P 发现 N 台：名称 [地址]`；当前输出页列出**全部**发现到的设备，
  未匹配当前型号的置灰并标注；新增「直连当前 Wi-Fi 网关」，在仪表只开普通热点时绕过 Wi-Fi Direct。versionCode 7。
- **按实车日志修正本田设备名**：NWG150 的 Wi-Fi Direct 设备名是 `NWG150-C885B9`（无 `DIRECT-go-` 前缀，
  那是热点 SSID），`hondaCandidate` 增加该形态。versionCode 8。
- **版本编号规则（2026-12-02 起）**：每出一版 `versionCode` +1，`versionName` 追加第四位且与
  `versionCode` 同值（`1.0.7` → `1.0.7.9`）。工具：`android/tools/bump-version.ps1`。
  本版为 `versionName 1.0.7.9 / versionCode 9`。
- **P2P 组网失败诊断**：连接请求参数（WPS/groupOwnerIntent）写入日志；失败原因码翻译为文字；
  P2P 设备行附状态（可用/不可用/已连接）；组网超时提示改为引导「手动加入热点 + 直连网关」；
  扫描时若手机已连仪表热点，直接报出网关地址。`versionName 1.0.7.10 / versionCode 10`。
- **本田改用凭据加入 P2P**：仪表只接受 WPA2 密码（二维码里），不接受 WPS PBC。选择本田型号时，
  连接改用 `SSID + 密码` 加入（默认 `DIRECT-go-<设备名>` / `12345678`），失败自动回退 WPS；
  当前输出页新增「仪表热点」可改 SSID 与密码。`versionName 1.0.7.11 / versionCode 11`。
- **真机首次出画（NWG150）**：P2P 凭据加入成功，身份核对通过，媒体协商到 **1024×608**，编码器正常。
  两处修正：① 按协商画布（而非预设尺寸）排布画面，消除黑边；② 仪表暂停逐帧拉取时不再结束会话，
  改为每 5 秒补发一次 `0x201D0` 并继续等待。`versionName 1.0.7.12 / versionCode 12`。
- **CarLife 画布对齐仪表**：本田型号改为向 CarLife 请求 **1024×608**（原先固定 848×480），
  源分辨率与编码器一致，端到端不再缩放；本田预设同步改为 1024×608。`versionName 1.0.7.13 / versionCode 13`。
- **控制通道静默不再判死会话**：仪表在媒体配置后不再向 10922 发消息，原 10 秒读超时会把整条会话判失败
  （日志 `SocketTimeoutException / Read timed out`，每次精确 10 秒）。本田路径改为把空闲视为正常。
  同时把本田缩放改为 STRETCH：CarWith 把画布夹到 1024×576，拉伸铺满仪表的 1024×608。
  `versionName 1.0.7.14 / versionCode 14`。
- **吸收 carone 参考实现的两处细节**：按上游参考项目 carone 的做法，本田宿主在 0x18052 里追加
  `DISABLE_RESOLUTION_OPTION=1`（否则车机按自己的分辨率策略改画布，正是 1024×608 被改成 1024×576 的原因）；
  0x18027 补齐 `2=CarLife 版本、3=versionCode、4=车机渠道号` 等字段。OPPO 路径不变。
  `versionName 1.0.7.15 / versionCode 15`。
- **锁屏保持 CPU 与 Wi-Fi**：真机验证发现锁屏后约数十秒会 `SocketException / Software caused connection abort`，
  原因是息屏后 CPU 挂起与 Wi-Fi 省电，编码与仪表 socket 被搁置。服务在会话运行期间持有
  `PARTIAL_WAKE_LOCK` 与 `WIFI_MODE_FULL_HIGH_PERF` Wi-Fi Lock，空闲时释放；清单新增 `WAKE_LOCK`。
  `versionName 1.0.7.16 / versionCode 16`。
- 验证状态：**小米 CarWith 4.1 握手已在真机走通**（七通道、加密、画布、首帧均成功，2026-12-02 日志）；
  本田仪表：P2P 能被发现（`NWG150-C885B9`），连接与 PXC 准入仍待验证。

### `xiaomi/android-1.0.0` · 2026-12-02
- 同一套适配的第一版（versionName 1.0.1）。被 `xiaomi/android-1.0.7` 取代，保留作对照与回退。
### `xiaomi/android-1.0.10` · 2026-12-07（当前工作分支）

基线从 `android-v1.0.7` 前移到 **`android-v1.0.10`**（上游 108 个提交：BMS 多品牌、电池卡片与骑行记录、
局域网浏览器、CarLife 20/30/60 FPS、十余个新仪表档、应用内更新安装）。上游这一版已自带
`LocalCarLifeHost`（仅拉起界面）与三款本田（NS150LA / NS150GX / NS125LA），因此本分支只保留仍有价值的三项：

- **小米 CarWith 协议适配**：`LocalCarLifeHost` 增加协议特征（4.1 / 延后开通道 / 官方设备信息），
  `CarLifeLink` 按宿主分支；已在 CarWith 4.0.23 + HyperOS 实机验证七通道、4.1 匹配、加密、1024×608、首帧。
- **五羊本田 NWG150**：新增型号档（1024×608@30/4Mbps），设备名同时接受 `NWG150-xxxxxx` 与
  `DIRECT-go-NWG150-xxxxxx`；实机全屏出画。
- **本地私有配置**：独立包名 `com.xmz28.carwithin.xiaomi`、桌面名「CarWithin 小米版」、
  `versionCode 17` / `versionName 1.0.10.17`、`AndroidUpdates.selfHosted` 屏蔽官方更新检查。

前两项已作为两个独立 PR 提交上游（`feature/carwith-protocol`、`feature/honda-nwg150`）。

`versionName 1.0.10.17 / versionCode 17`，83 项单元测试通过。
- **省电修正（1.0.10.18）**：上游把 CarLife 默认帧率提到 60，本分支默认改回 **30**（设置里仍可选 20/60，
  想更省电选 20）。1.0.10 原本没有任何唤醒锁，现按「只在往仪表推流时持有」补回：预览 CarLife 或只开着
  CarLife 不发仪表时，不再保持 CPU/Wi-Fi 唤醒，停止推流即释放（日志会写「已释放 CPU 与 Wi-Fi 唤醒」）。
  `versionName 1.0.10.18 / versionCode 18`。
- **修复 CarWith 拉不起来（1.0.10.19）**：上游 1.0.10 用 `miui.intent.action.UCAR_CONNECT_SETTINGS`
  或桌面图标拉起 CarWith，真机上只会停在桌面或蓝牙配对页，进而卡在「等待手机端监听」直到超时。
  改为优先拉起 `com.miui.carlink.castfwk.usb.CarlifeAdbActivity`（真机验证可进「百度 CarLife 无线连接」），
  再依次回退到 action、`com.carwith.launcher` 设置页与桌面图标。
  `versionName 1.0.10.19 / versionCode 19`。
- **新增「复制日志」（1.0.10.20）**：诊断页「连接日志」标题行加入复制按钮，一键把全部日志写入剪贴板，
  并自动附上版本号、机型、Android 版本、当前输出档位与状态，方便直接粘贴反馈。
  `versionName 1.0.10.20 / versionCode 20`。
- **延后开通道的异常路径加固（1.0.10.21）**：按上游 review 意见，CMD 读线程在后续通道之前启动，
  一轮被放弃时旧读线程会把关闭误判成整条会话断开。新增 `generation` 世代标记：放弃一轮或结束会话时
  递增，`readLoop` 世代不匹配即安静退出；放弃一轮改走 `abandonAttempt()`（只关 socket，不结束会话）。
  后续通道等待从「等到总 deadline」改为每通道 2 秒独立预算，超时按可重试失败处理。
  新增 `CarLifeDeferredChannelTest` 4 项回归（去掉世代保护后第 4 项确定性失败，报「CMD 通道被本端关闭」）。
  `versionName 1.0.10.21 / versionCode 21`。