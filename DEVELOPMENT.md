# 开发手册 · CarWithin Android

> 适用版本：本地分支 `xiaomi/android-1.0.10`（基线 `origin/main 2f17f4f`），版本 `1.0.10.22`
> 配套：[交接手册](HANDOVER.md) · [决策记录](archive/DECISIONS.md) · [文档索引](archive/DOCS-INDEX.md)

**改代码前先读这三段**：

1. 本项目只在**宿主适配层**做了分叉，CarLife 协议栈与仪表协议保持上游原样——改协议前先确认是不是宿主问题。
2. 所有「能不能出画」的判断都要以日志里的握手阶段为准，不要凭界面现象猜。
3. `StreamProfile`、`InstrumentModel` 是配置入口；`MirrorSession` 是发送循环；`CarLifeLink` 是接收协议。三者职责不要混。

---

## 1. 项目定位

一句话：**手机当车机（HU），接管本机 CarLife，把画面再转投给仪表。**

两条链路，彼此独立，可以单独跑：

```text
链路 A（接收）  CarLife 引擎(MD) ──7×TCP──► CarWithin ──解码──► 本机预览 + 触控回传
链路 B（发送）  CarWithin 的画面源 ──编码──► 各 transport ──► 仪表（Wi-Fi Direct / TCP）
```

- 链路 A 的难点在协议与加密；链路 B 的难点在每家仪表的私有封装与节奏控制。
- 两条链路通过 `VideoPreview`（Bitmap 帧）交接：A 侧解码出 Bitmap，B 侧把它当画面源重编码。

---

## 2. 运行时架构

### 2.1 进程与线程

| 执行体 | 职责 | 约束 |
|---|---|---|
| 主线程（Handler） | Compose UI、`ProjectionState` 更新、P2P 回调 | 所有状态写入都 `main.post {}` |
| `receiver`（单线程池） | `CarLifeLink.connect()`、请求关键帧 | 不阻塞主线程 |
| `sender`（单线程池） | `MirrorSession.run()` 发送循环 | 同一时刻只允许一个会话 |
| `carlife-*`（守护线程×7） | 每通道一个读循环 | 只在 `CarLifeLink` 内部创建 |
| `carlife-touch` | 触控队列串行写入 | 避免多线程拼 socket |
| `tailing-*` | 台铃/极核 PXC 的 accept 与处理线程 | 见 `TailingConnection` |

### 2.2 状态流

```text
ProjectionService.mutableState (MutableStateFlow<ProjectionState>)
        │  collectAsState()
        ▼
MainActivity 各页面（HOME / SETTINGS / OUTPUT / DIAGNOSTICS …）
```

`ProjectionState` 关键字段：`source`（CarLife 状态文案）、`connection`、`output`、`connected`、
`connecting`、`carLifeRunning`、`outputRunning`、`testPattern`、`width/height`、`fps`、`model`、`logs`（最近 30 条）。

**约定**：任何后台线程改状态都必须经由 `main.post { mutableState.update { … } }`，否则 Compose 可能读到撕裂状态。

---

## 3. 模块地图

| 文件 | 职责 | 备注 |
|---|---|---|
| `MainActivity.kt` | Compose UI、页面切换、权限申请、触控转发 | 页面：HOME/SETTINGS/OUTPUT/ABOUT/HISTORY/DIAGNOSTICS/FULLSCREEN/COFFEE/THANKS/SUPPORT_INFO |
| `ProjectionService.kt` | 前台服务，编排 P2P、BLE、CarLife 会话与投屏会话 | `CarLifeSession` 是内部类 |
| `P2pController.java` | Wi-Fi Direct 发现、连接、身份核验、`Route` 产出 | 全部回调在主线程 |
| `LocalCarLifeHost.kt` | **本项目新增（已回流上游 #232）**：宿主枚举（OPPO／小米／vivo／百度）、入口、协议小版本、是否延后开通道、是否官方设备信息 | 见第 6 节 |
| `vendor/carlife/CarLifeLink.java` | CarLife 七通道协议、握手、AES、触控 | 上游代码 + 本项目分支 |
| `SurfaceAvcDecoder.kt` | H.264 → 预览 Surface | 给 `SurfaceView` 用 |
| `vendor/media/H264Decoder.java` | H.264 → Bitmap | 给投屏用（软件路径） |
| `InstrumentOutput.kt` | `InstrumentModel` 枚举、`VideoPreview`、投屏会话装配 | 型号→预设在这里 |
| `MirrorSession.java` | 编码 + 分包 + 发送 + 统计的综合循环 | 最核心的发送实现 |
| `GpuEncoderSurface.java` | Bitmap → EGL/GLES → MediaCodec 输入 Surface | 失败回退 CPU YUV |
| `StreamProfile.java` | 分辨率/帧率/码率/旋转/缩放/编码/传输 的参数对象 | 含合法性校验与 H.264 level 推导 |
| `FramePacing.java` | 提交节奏（不补帧、不堆积延迟） | 纯函数，单测覆盖 |
| `NinebotProtocol.java` | 九号 5/7 寸 RTP 封装 | 20 字节头、1380 分片 |
| `NinebotJpegProtocol.java` | 九号 4.3 寸 JPEG over RTP | 1400 分片 |
| `Kcp.java` | ikcp 可靠 UDP 移植 | 七寸用，conv 由心跳回包协商 |
| `TailingProtocol.java` | 台铃/极核 PXC 帧格式 | 16 字节控制头、8 字节配套头 |
| `TailingConnection.java` | 台铃/极核/本田 PXC 会话（三品牌共用一套骨架，按 transport 分支） | RSA-1024 身份回显；本田见 5.7 |
| `NinebotVehicleBle.kt` | **v1.0.7**：九号车辆 BLE 配对、密钥、导航唤醒 | MTU 协商后整帧写入 |
| `NinebotBleProtocol.kt` | **v1.0.7**：BLE 帧组装、V2 加密、导航 ACK 判定 | 纯逻辑，单测覆盖 |
| `NinebotJpegHeartbeat.java` | **v1.0.7**：JPEG 会话的心跳门控 | 4 秒无有效回应停发 |
| `OutputDisplayArea.kt` | **v1.0.7**：按型号的显示边距设置 | 纯数据 + Compose 对话框 |
| `AndroidUpdates.kt` | GitHub Release + `update.json` 更新检查 | 独立包已禁用 |
| `SupportContent.kt` / `SupporterStore.kt` | 赞赏与支持者页 | v1.0.7 新增 |
| `TestPattern.java` | 动态测试图 | 无仪表时自检用 |
| `CarLifeAudio.kt` | CarLife 音频（MEDIA／TTS／VR）本地播放 | `AudioTrack`，不做路由/静音，见 4.8 |
| `LanPreviewServer.kt` | 局域网浏览器预览页 | 与仪表输出无关 |
| `EasyConnBleLink.kt` / `EasyConnBleProtocol.kt` | 亿连系仪表的 BLE 辅助通道 | 纯逻辑部分有单测 |
| `BmsMeterProtocols.kt` / `BmsDlProtocol.kt` / `BmsJbdSession.kt` | 多品牌 BMS 只读接入 | 上游 1.0.9 起 |
| `InstrumentOutput.kt` | `InstrumentModel` 枚举、预设装配、型号匹配 | 新型号入口 |
| `Target.java` | 手工指定的仪表目标（设备名 + MAC 的 record，含格式校验与匹配） | 找不到自动发现时用 |

---

## 4. CarLife 接收协议

### 4.1 端口与帧头

| 通道 | 端口 | 帧头 | 用途 |
|---|---|---|---|
| CMD | 7240 | 8 字节 | 版本、身份、挑战、准入、功能、加密、编码控制 |
| VIDEO | 8240 | 12 字节 | H.264 画面 |
| MEDIA | 9240 | 12 字节 | 音乐 PCM（本应用丢弃） |
| TTS | 9241 | 12 字节 | 导航提示音 PCM（丢弃） |
| VR | 9242 | 12 字节 | 语音回复 PCM（丢弃） |
| TOUCH | 9340 | 8 字节 | 触摸与硬键 |
| DATA | 9440 | 8 字节 | 附加数据（丢弃） |

- 8 字节头：`u16 长度 | u16 保留 | u32 消息号`（大端）。
- 12 字节头：`u32 长度 | u32 时间戳 | u32 消息号`（大端）。
- 本应用是**客户端**：连 `127.0.0.1`，由手机侧车联组件监听。

### 4.2 握手时序

```text
HU → MD  HU_VERSION 0x18001 {1:major, 2:minor}
HU → MD  HU_PHONE_CHALLENGE 0x18048 {1:"2.0;"+32hex}      ← 收到 MD_VERSION 与 MD_INFO 后
MD → HU  MD_AUTHEN_RESPONSE 0x10049 {1:proof}             proof = MD5("CARLIFE"+brand+model+sdk+challenge)
HU → MD  HU_VERIFIED_PHONE_RESULT 0x1804A {1:bool}
HU → MD  HU_INFO 0x18003（设备信息）、HU_STAT 0x18027 {1:uuid}
HU → MD  HU_FEATURE 0x18052 {1:1, 2:{1:"CONTENT_ENCRYPTION", 2:1}}
MD → HU  MD_RSA_KEY_REQUEST 0x1006A
HU → MD  HU_RSA_PUBLIC_KEY 0x1806B {1:base64(X509)}
MD → HU  MD_AES_SEED 0x1006C {1:base64(RSA 密文，256 字节)}
HU → MD  HU_AES_RECEIVED_ACK 0x1806D（空 body，加密后 16 字节）
MD → HU  MD_ENCRYPT_READY 0x1006E
HU → MD  HU_VIDEO_INIT 0x18007 {1:w, 2:h, 3:fps}
MD → HU  MD_VIDEO_INIT_DONE 0x10008 {1:w, 2:h, 3:fps}
HU → MD  HU_VIDEO_START 0x18009
MD → HU  VIDEO_FRAME 0x20001（持续）
```

其他消息号：`MD_VERSION 0x10002`、`MD_INFO 0x10004`（4=brand，14=model，20=sdk）、
`MD_PHONE_ELIGIBLE 0x1004B`、触控 `0x68002/0x68003/0x68004`（DOWN/UP/MOVE）。

### 4.3 加密

- 协商后 **CMD / TOUCH / VIDEO / MEDIA 的 body** 用 `AES/ECB/PKCS5Padding`；**帧头始终明文**。
- RSA 用 2048 位，PKCS1Padding，仅用于传 AES 密钥。
- 解密失败时按明文处理（最多记 5 条日志），因为对端可能对个别消息不加密。

### 4.4 触控

- 坐标以**画布像素**为单位（`CarLifeLink.getCanvasWidth/Height`）。
- UI 侧把触摸归一化到 `[0,1]`，`ProjectionService.touch()` 再乘回画布尺寸。
- 触控写入走独立线程 + 队列；积压时丢弃过时的 `MOVE`（保证跟手）。

### 4.5 关键帧请求

协议没有独立的关键帧请求消息，**重发 `HU_VIDEO_START`** 是官方车机的做法，也是本项目的实现
（`requestKeyframe()`）。收到首帧前会重试，超时由 `ProjectionService` 的两个定时器控制（50s 请求、75s 放弃）。

### 4.6 参考实现对照（carone，2026-12 核对）

[carone](https://github.com/taksssss/carone) 是另一个「Android 当 CarLife 车机端」的开源实现，
明确支持小米 CarWith。核对后与本项目相关的点：

| 事项 | carone 的做法 | 本项目的处理 |
|---|---|---|
| 控制通道空闲 | `SO_TIMEOUT_MS=5000`，超时只代表「通道安静」，继续等 | 本田路径同样忽略空闲超时（1.0.7.14） |
| 分辨率被改写 | `0x18052` 必须带 `DISABLE_RESOLUTION_OPTION=1`，否则车机按自己的策略改 `0x18007` 的宽 | 本田宿主已追加该能力（1.0.7.15） |
| `0x18027` 统计信息 | `1=id, 2=CarLife 版本, 3=versionCode, 4=车机渠道号, 5=1, 6=0, 7=0` | 本田宿主补齐（1.0.7.15）；OPPO 仍只发 `{1:uuid}` |
| 通知类消息 | `0x10018 / 0x1001b(心跳) / 0x10022(保活) / 0x10031/35/36 / 0x1006e` 只记日志、**不回包** | `onCmd` 的 `default` 分支已只记日志、不回包，行为一致 |
| 入口 | `com.miui.carlink` + `...castfwk.usb.CarlifeAdbActivity` | 与本项目完全一致（独立验证） |

> 只对照思路，未引入其代码：carone 是 GPL-3.0，CarWithin 是 AGPL-3.0，直接复制会改变许可义务。

### 4.7 延后开通道与代际守卫（#232 的核心）

**为什么**：CarWith 在收到 HU 版本协商之前**不监听** VIDEO／MEDIA／TTS／VR／TOUCH／DATA。
原实现先把 7 个端口全连上再发版本，在小米上必然卡到超时（45 秒后失败）。

**怎么开**（`CarLifeLink.connect()`）：

```text
connect CMD(7240) → sendVersion()（只发一次）→ startCmdLoop() 起 CMD 读线程 → openRemaining()
                                                                    ├─ VIDEO/TOUCH：必需
                                                                    └─ MEDIA/TTS/VR/DATA：8 秒内尽力而为
```

- 每通道独立上限 `CHANNEL_WAIT_MS = 2000`，超时按「可重试」处理，不直接判死整个会话；
- 版本只发一次：重复协商会被对端当作异常（作者 review 后在上游补了「重试时重置握手状态」）；
- OPPO 等宿主 `defersChannels=false`，仍走原顺序（先全开再协商），行为零改动。

**代际守卫（generation）**：会话可能因超时/停止而重来，而旧的读线程还活着。

```java
private volatile int generation;          // 每次尝试一个代际
abandonAttempt();                         // generation++ 后关旧 socket，不结束会话
readLoop(Channel ch, Socket socket, int attemptGeneration) {
    while (running && !closed && attemptGeneration == generation) { … }   // 代际不符即静默退出
}
```

没有这道守卫时，旧 CMD 读线程会把**上一次**的 `MD_VERSION`／挑战回包当作当前会话的证据，
表现为「重试后版本协商走了两遍」「新会话被旧 socket 写脏」。回归测试
`CarLifeDeferredChannelTest` 有 4 个用例覆盖：协商只发生一次、端口晚开时重试、延后开通道期间停止、
以及用反射构造「CMD 读线程仍存活时放弃本次尝试」的确定性场景（去掉守卫必挂）。

### 4.8 音频（目前只在本地播放）

- 通道：MEDIA 9240（音乐）、TTS 9241（导航）、VR 9242（语音），body 均为 PCM；
- `CarLifeAudio.kt` 用 `AudioTrack` 在本机播放（`USAGE_MEDIA` / `USAGE_ASSISTANCE_NAVIGATION_GUIDANCE`），
  **不转发给仪表**；
- 全代码**没有任何静音或音频路由调用**；只有 `model == BROWSER` 且开启 `browserSound` 时才改走浏览器；
- 「投屏到仪表后声音消失」是未闭环问题，排查方案见 [HANDOVER.md](HANDOVER.md) §7.1（三组对照实验）。



---

## 5. 仪表输出

### 5.1 五种 transport

| Transport | 用于 | 端口 | 封装 | 备注 |
|---|---|---|---|---|
| `DIRECT` | 九号 5 寸 | UDP 5012 视频 / 5013 控制 | 私有 RTP，20 字节头，1380 分片 | 心跳 20 字节 `85 cc` |
| `KCP` | 九号 7 寸 | 同上 5012 | 心跳回包协商 `conv`，再走 ikcp | MTU 1400，窗口 10240 |
| `JPEG` | 九号 4.3 寸 | 同上 | JPEG 切片，1400 分片 | v1.0.7 起需先收到有效 RTCP 心跳 |
| `TAILING_TCP` | 台铃 4.3 寸 | TCP 10920/10921/10922，出向 10930 | PXC：每帧「请求 114 → 回 JPEG」 | RSA-1024 身份回显 |
| `ZEEHO_TCP` | 极核 6.2 寸 | 同上 | PXC + H.264，逐帧反馈 `0x72` | 需 1024×480 H.264 |
| `HONDA_TCP` | 本田 7 寸（NWG150 / NS150 系） | 同上 | PXC + H.264，`[u32 长度][Annex-B]`，无前缀 | 画布由仪表 `0x10` 决定；`0x201D0` 按需补发 |

### 5.2 编码链路

```text
画面源（Bitmap 或 TestPattern 直接画 Canvas）
   └─ GpuEncoderSurface：Bitmap → GL 纹理 → MediaCodec 输入 Surface   （首选）
        └─ 失败时回退：getPixels → writeYuv → dequeueInputBuffer        （兼容路径）
   └─ MediaCodec（video/avc, Baseline, level 由 avcLevel() 推导）
        └─ 输出 Annex-B（必要时拼 csd SPS/PPS）
   └─ 按 transport 分包发送
```

要点：`KEY_I_FRAME_INTERVAL=1`（秒）、每 500ms 主动 `PARAMETER_KEY_REQUEST_SYNC_FRAME`、
在途帧最多 2 个（`inFlight.size() < 2`），避免延迟堆积。

### 5.3 帧节奏

`FramePacing` 三条规则：

1. `shouldSubmit`：到点且（有新帧 或 距上次提交超过 2 个间隔）才提交 —— 静态画面不空转，也不塞陈旧帧。
2. `nextDeadline`：正常情况下按固定网格推进（不累积抖动）；停顿超过半个间隔则重新对齐。
3. `delayMs`：把处理耗时从间隔里扣掉。

### 5.4 九号车辆 BLE（v1.0.7）

- 流程：扫描 → GATT 建连 → **先协商 MTU（247）** → 发现服务 → 订阅通知 → 认证（43 字节）→
  配对（45 字节，P 键确认）→ 保存密钥 → 之后用密钥认证 → 收到导航 ACK（`src 0x23 → dst 0x3e, cmd 0x71`）。
- 写入策略：按协商 MTU 计算上限，能整帧写入时一次写完，优先无响应写入（Write Command）。
- 适用范围：`InstrumentModel.supportsVehicleBle` 为真的型号（九号 4.3/5/7 寸）。
- 调试：`NinebotBleProtocol` 有 3 个单测覆盖帧组装与 ACK 判定；实车日志格式见 `android/九号4.3寸实车验证.md`。

### 5.5 九号 4.3 寸 JPEG 心跳门控（v1.0.7）

`NinebotJpegHeartbeat`：收到当前会话的**有效 RTCP 心跳回应**后才开始发 JPEG；已建立的会话连续
4 秒无有效回应则结束仪表输出。没有这条门控，仪表现在不显示时图像会被一直白推。

### 5.6 显示区域（v1.0.7）

`OutputDisplayArea(left, right, top, bottom)`，单位是**输出像素**，最小保留 64px，编码为 `"l,r,t,b"`。
按型号存 Preference，绘制时通过 `StreamProfile.rect(sourceW, sourceH, w, h)` 的重载换算。
用途：仪表屏有圆角/黑边，或某些车型的画面被裁掉一截时手动补偿。

---

### 5.7 本田 PXC 方言（NWG150 / NS150 系）

与台铃/极核共用同一套端口骨架，差异集中在准入与帧封装：

| 环节 | 台铃 / 极核 | 本田 |
|---|---|---|
| 预握手包名 | 本 App 包名 | `com.sundirohonda.app`（官方 App） |
| 身份校验 | 必须等于 `TL-DASH-V2` / `ZEEHO-xxxx` | 只要求有 `HUName` 与 `HUID`，名称原样记录 |
| 本机信息 | `supportFunction=128` 或 `supportFunctionEx` | `supportFunction=0`、`supportFunctionEx=0`、`appVersionFingerPrint=carwithin` |
| SN 校验 `0x103E0` | 无 | 只回 `0x201C0 {"isOk":true,…}`，不回 `cmd+1` |
| 媒体配置 `0x10` | 尺寸必须等于预设，否则断开 | **以仪表报的尺寸为准**，回 `[u32 3][u16 w][u16 h]` |
| 视频帧 | JPEG（台铃）／`[8B 前缀][u32 长度][Annex-B]`（极核） | `[u32 长度][Annex-B]`，无前缀 |
| `0x201D0 SWITCH_FRONT` | 不需要 | 部分车型需要；本项目**等逐帧请求超时 3 秒才补发** |

`TailingConnection` 记录 `negotiatedWidth/Height`，`MirrorSession` 用它建立编码器，
预设尺寸只作兜底；日志会打印「媒体协商画布 W×H」。
本田分支详见 `archive/DECISIONS.md` 的 ADR-010。

---

## 6. 宿主适配层（`LocalCarLifeHost`）

### 6.1 为什么需要

上游把 OPPO 的包名写死在 `MainActivity` 与 `AndroidManifest` 里。不同 ROM 的车联组件不同，
且**入口 Activity、协议小版本、开通道顺序、设备信息字段号**都可能不同，所以抽成一个枚举，
每个枚举值携带三项协议 trait：

| trait | 含义 |
|---|---|
| `protocolMinor` | 要协商的 CarLife 小版本（OPPO `0` → 4.0；小米 `1` → 4.1） |
| `defersChannels` | 是否「先协商版本、再开其余通道」 |
| `officialDeviceInfo` | `0x18003` 是否按官方 `CarlifeDeviceInfo` 字段号发 |

### 6.2 四个宿主

| 枚举 | 包名 | 入口 | 协议 | 开通道 | 设备信息 |
|---|---|---|---|---|---|
| `OPPO` | `com.oplus.ocar` | `com.oplus.ocar.CarlifeActivity` | 4.0 | 先全开 | 旧字段 |
| `XIAOMI` | `com.miui.carlink` | `CarlifeAdbActivity` → `UCAR_CONNECT_SETTINGS` → `UCarScreenSettingsActivity` → 桌面入口（逐级回退） | **4.1** | **先协商** | **官方** |
| `VIVO_JOVI` | `com.vivo.carlauncher`（另需 `com.baidu.carlife.vivo`） | `CARLIFE_WLAN` / `CarLifeWlanConnectActivity` / `WIRELESS_CONNECT_GUIDE` | 4.0 | 先全开 | 旧字段 |
| `BAIDU_CARLIFE` | `com.baidu.carlife` | `CarlifeActivity` / 桌面入口 | 4.0 | 先全开 | 旧字段 |

- 检测与选择：`installed(activity)` 过滤已装宿主，`resolve(preferred, installed)` 定当前宿主（用户可在设置里改）；
- 会话侧一次注入：`ProjectionService` 调 `configureHost(protocolMinor, defersChannels, officialDeviceInfo)`；
- 荣耀 `com.baidu.carlife.honor` 只做提示（`honorAdapterNeedsSeparateHost`），没有可用入口；
- **加新 ROM**：枚举加一行 + `AndroidManifest.xml` 的 `<queries>` 声明包名（否则检测恒为「未安装」）+ 补一条单测。

> 官方 `CarlifeDeviceInfo` 字段号：`1=os 2=board 3=bootloader 4=brand 5=cpu_abi … 13=manufacturer
> 14=model 15=product`。小米宿主按此发 15 个字段，OPPO 仍发旧的 5 个字段（零改动）。

---

## 7. 构建与验证

```powershell
cmd /c ".toolchain\build.cmd"                 # 单测 + lint + 打包
cmd /c ".toolchain\build.cmd clean assembleDebug"
cmd /c ".toolchain\build.cmd testDebugUnitTest --tests ""*.CarLifeDeferredChannelTest"""
```

- 工具链、SDK 版本、SHA-256 见 [archive/ARTIFACTS.md](archive/ARTIFACTS.md)。
- 构建脚本做了四件必要的事：设 `JAVA_HOME`/`ANDROID_HOME`/`ANDROID_USER_HOME`/`GRADLE_USER_HOME`、
  把 `TEMP`/`TMP` 指到工作区、加 `--no-watch-fs`、统一 `--console=plain`。
- 改过环境变量后先 `android\gradlew.bat --stop`，否则旧 daemon 可能沿用旧值导致诡异失败。

**验证门槛**（提交前至少做到）：

1. `testDebugUnitTest` 无失败（当前 **108 项 / 20 个套件**；Windows 上 5 条延后通道用例可能因系统保留端口被跳过，见交接手册 §8 #14）；
2. `lintDebug` 无 error（当前 0 error / 73 warning，warning 为上游存量，允许）；
3. `aapt2 dump badging` 核对包名、版本、应用名。

---

## 8. 调试手册

### 8.1 三层日志

| 层 | 位置 | 看什么 |
|---|---|---|
| 应用内 | 设置 → 诊断与实验 → 连接日志 | 最近 **200 条**（带 `HH:mm:ss` 时间戳），页面顶部有「复制日志」 |
| 应用内 | 设置 → 诊断与实验 → 车联入口诊断 | 宿主包名、版本号、入口是否可解析 |
| 系统 | `adb logcat -s CarWithin CarWithinPreview` | 完整日志，含 `Log.i("CarWithin", …)` 与预览帧率 |

### 8.2 常见故障定位表

| 现象 | 首先看 | 结论方向 |
|---|---|---|
| 「等待手机端监听超时」 | 宿主是否被拉起、7240 是否 `ECONNREFUSED` | MIUI 后台弹出界面 / 入口改名 / 包名判断错误 |
| 「版本协商：不匹配(n)」 | `MD_VERSION` 返回 0/2 | 协议版本号不对（试 4.0/4.1） |
| 「手机身份证明：失败」 | proof 的 brand/model/sdk 来源 | `MD_INFO` 解析或 challenge 拼接错 |
| 卡在「已声明内容加密能力」 | 是否收到 `MD_RSA_KEY_REQUEST` | 对端不接受该能力声明 |
| 卡在「请求画布」 | `MD_ENCRYPT_READY`、`MD_VIDEO_INIT_DONE` | 加密未就绪或画布参数被拒 |
| 有握手无画面 | `VIDEO_FRAME` 计数 | 未推流 / 关键帧请求无效 |
| 有画面无触控 | 画布尺寸是否 >0 | 坐标换算或 TOUCH 通道未开 |

### 8.3 抓包

CarLife 全在本机回环，`tcpdump` 需 root。可行替代：在 `CarLifeLink` 的 `readFrame` / `writeFrame`
临时打字节摘要（已有 `d()` 日志，`cmdLogCount < 60` 限制）。改完记得去掉或降级。

---

## 9. 常见改动 recipe

### 9.1 新增一款仪表型号

1. `StreamProfile` 加静态工厂（分辨率/帧率/码率/transport）。
2. `InstrumentModel` 枚举加一项，并在 `matches()` 里给设备名正则。
3. 若是全新封装：`MirrorSession.run()` 里加分支 + 新建 `XxxProtocol.java`；若是 TCP：仿 `TailingConnection`。
4. `DeviceCatalog` 补设备名正则（仅提示用，真正校验在 `P2pController`）。
5. 单测：`ProfileTest` 加预设断言；协议加 `XxxProtocolTest`。

### 9.2 改画面参数

- 全局帧率：`ProjectionService.carLifeFrameRates`（20/30/60）+ 设置页下拉；**默认 30**
  （`DEFAULT_CARLIFE_FPS`，上游为 60，本地为省电下调，见 ADR-012）；只有 `output`/`source` 都空闲时才允许切换。
- 单型号参数：对应 `StreamProfile` 工厂。
- 关键帧间隔：`MirrorSession` 的 `KEY_I_FRAME_INTERVAL` 与 500ms 同步请求。

### 9.3 改包名 / 应用名 / 版本

- 包名：`android/app/build.gradle.kts` 的 `applicationId`（`namespace` 不用动）。
- 应用名：`res/values/strings.xml` 的 `app_name_variant`。
- **版本（固定规则）**：每出一版，`versionCode` +1，`versionName` 在三位基线上
  追加第四位，且**第四位等于 versionCode**：

  ```text
  1.0.7        versionCode 8    ← 旧规则（第四位未启用）
  1.0.10.21    versionCode 21
  1.0.10.22    versionCode 22   ← 当前
  ```

  用脚本改，不要手写：

  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\bump-version.ps1
  ```

  这样「关于」页显示的 `1.0.10.N` 就是安装编号，出问题时让用户报版本一目了然。
  改完仍需同步 `archive/ARTIFACTS.md`（版本号 + SHA-256）。

  整套发布（升版 → 构建 → 打包 → 刷新归档 → 打印归档文字）用一条命令跑完：

  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "一句话说明"
  ```

  `release.ps1` 不自己跑 Gradle：先 `cmd /c ".toolchain\build.cmd"`，再跑脚本；
构建失败要重打包时加 `-SkipBump`。它的归档步骤以 `origin/main` 的 merge-base 为基线
（可用 `-Base` / `-Label` 覆盖），补丁落在 `archive/patches/on-main-<短哈希>/`。
  脚本本身必须是 UTF-8 **带 BOM**。流程与必做的归档项见 `HANDOVER.md` 第 4.3 节。

### 9.4 加新宿主（新 ROM）

1. `LocalCarLifeHost` 枚举加一行（包名、入口、协议小版本、是否延后开通道、是否官方设备信息）。
2. `AndroidManifest.xml` 的 `<queries>` 加包名——否则 `installed()` 恒为「未安装」。
3. 补一条 `LocalCarLifeHostTest` 用例（协议 trait 与选择规则）。
4. 先跑「车联入口诊断」确认入口可解析，再谈协议。

### 9.5 加界面语言

当前文案直接写在 Compose 里（中文）。要国际化：抽到 `strings.xml`（或 `values-en/`），
按 `docs/localization/en/translations.tsv` 的既有翻译复用，避免另起一套术语。

---

## 10. 代码约定

- **注释**：解释「为什么」，不解释「是什么」；协议字节偏移必须有依据（抓包/上游实现）。
- **异常**：会话级错误一律走 `listener.log(...)` + `finished()`，不要静默吞掉；只有「可回退」的分支才 try/catch 后继续。
- **线程**：跨线程改 UI 状态必须 `main.post`；socket 写入串行化（每通道一个锁或一个写线程）。
- **资源**：`MediaCodec`、`Surface`、`Bitmap`、`Socket` 必须在 `finally` 或 `close()` 里释放，`Bitmap.recycle()` 后不得再用。
- **兼容**：`minSdk 26`，API 分支用 `Build.VERSION.SDK_INT` 判断，不要用反射兜底。
- **提交**：一次提交一件事；提交信息写「做了什么 + 为什么」，与上游中文风格保持一致。

---

## 11. 测试

共 **20 个测试类、108 项**（部分类用参数化展开成多条）。协议类测试都在
`android/app/src/test/java/com/example/carwithin/`，与源码同包，可直接引用包内可见的类型。

| 测试类 | 覆盖 |
|---|---|
| `CarLifeDeferredChannelTest` | **#232 的异常回归**：延后开通道五条路径——后续通道超时只结束一次、端口晚开重试成功、开通道期间 stop、放弃本轮而 CMD 读线程仍活着、重试换新挑战 |
| `LocalCarLifeHostTest` | 宿主枚举与选择规则、自动选择保持 OPPO、vivo 需双包、荣耀适配层不当同机宿主、三项协议 trait |
| `HondaNwg150Test` | 本田预设画布与亿连方言、设备名与热点 SSID 双形态匹配 |
| `ProfileTest` | 预设参数、裁剪/填充、像素上限、H.264 level、候选提示不暗示身份 |
| `FramePacingTest` | 帧节奏、迟到帧、静态补帧、长停顿重对齐 |
| `ProtocolTest` | 九号 7 寸 RTP/KCP 头 |
| `JpegProtocolTest` | 九号 4.3 寸 JPEG 分片与序号回绕 |
| `NinebotJpegHeartbeatTest` | JPEG 会话心跳门控与探测过期 |
| `NinebotBleProtocolTest` | BLE 加密导航帧（对齐 iOS 向量）、重放拒绝、分片重组 |
| `TailingProtocolTest` | PXC 控制帧/粘包/长度前缀与逐帧反馈 |
| `EasyConnBleProtocolTest` | 亿连 BLE 握手帧、10 字节分片重组、凯越 450RR 配置、画布自适应 |
| `ThinkerRideProtocolTest` | 思考者骑行协议（JSON 握手 + 视频流） |
| `ZeehoIdentityTest` | 极核 HU 名称族校验 |
| `BmsMeterProtocolTest` | 多品牌 BMS Modbus 帧、CRC 与分页读取 |
| `P2pScanFilterTest` | P2P 设备名过滤与「显示全部」 |
| `LanPreviewServerTest` | 局域网预览服务的路由与电池叠加图尺寸 |
| `BatteryCardFrameTest` | 电池卡片帧选择与显隐 |
| `AmapDockTest` | 高德图标在 dock 槽位的命中判定 |
| `AndroidReleaseNotesTest` | 更新说明按平台筛选 |
| `ExampleUnitTest` | 冒烟 |

原则：**协议逻辑先写纯函数再写单测**，不要在 `MirrorSession` 这种大循环里塞不可测的分支。

> 占用真实端口（7240/8240…）的用例只有 `CarLifeDeferredChannelTest`。若系统保留了这些端口，
> 该类的 5 条会用 JUnit `Assume` 跳过并在报告里写明恢复命令，不会误报为失败。
