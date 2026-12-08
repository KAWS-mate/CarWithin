# 决策记录（ADR）

只记录**已经落地**的决定，格式：背景 → 决定 → 影响 → 放弃的方案。
新决策请追加编号，不要改写历史条目。

---

## ADR-001 用独立包名安装，不替换官方 CarWithin

**背景**：官方 APK 由维护者签名，本地 debug 包签名不同，无法覆盖安装；用户也不希望卸掉官方版本。

**决定**：`applicationId = com.xmz28.carwithin.xiaomi`，应用名「CarWithin 小米版」，`versionCode` 从 4 起。

**影响**：
- 两个 App 可同时存在，互不干扰；卸载其一不影响另一。
- 两者数据（SharedPreferences、Wi-Fi Direct 记忆）各自独立，需要分别配置。
- 同时向仪表投屏会抢同一个 UDP 5012 端口，必须只开一个。

**放弃的方案**：改官方签名（拿不到私钥）；用同一包名 + 降级安装（签名校验必然失败）。

---

## ADR-002 用 `CarLifeHost` 识别宿主，而不是继续硬编码 OPPO

**背景**：1.0.0/1.0.7 都在 `MainActivity` 里写死 `com.oplus.ocar`，且 1.0.7 还新增了
`getLaunchIntentForPackage("com.oplus.ocar") != null` 作为首页状态判断。小米手机上这两处都会失败。

**决定**：新增 `CarLifeHost`，按已安装组件检测：

| 宿主 | 包名 | 入口 Activity | 协议 | 开通道顺序 |
|---|---|---|---|---|
| OPPO Car+ | `com.oplus.ocar` | `com.oplus.ocar.CarlifeActivity` | 4.0 | 先全开再协商 |
| 小米 CarWith | `com.miui.carlink` | `com.miui.carlink.castfwk.usb.CarlifeAdbActivity` | 4.1 | 先协商再开 |
| 通用 | `com.baidu.carlife*` 等 | 桌面入口 | 4.0 | 先全开再协商 |

**影响**：新增机型只需在枚举里加一行；`queries` 必须同步声明包名，否则检测恒为「未安装」。

**放弃的方案**：把包名做成用户填写的设置项（易填错，且入口 Activity 名仍需要内置知识）。

---

## ADR-003 小米路径改为「先连 CMD、发版本、再开其余通道」

**背景**：CarWith 在收到 HU 版本协商之前不监听 VIDEO／MEDIA 等端口。原实现先把 7 个端口全部
连上才发版本，在小米上必然卡到 45 秒超时。

**决定**：新增 `openRemaining()`：CMD 连接成功后立刻 `sendVersion()`，启动 CMD 读线程，再逐个
打开其余通道（带重试，直到 deadline）。版本号只发一次——重复的版本协商会被对端当作异常。

**影响**：小米路径的连接耗时取决于 CarWith 开放端口的速度；超时提示会写出「去 CarWith 进
CarLife 连接 + 允许后台弹出界面」，因为 MIUI 静默丢弃入口的表现与「端口没监听」完全一样。

**放弃的方案**：无条件改成新顺序（会改动唯一经过真机验证的 OPPO 路径）。

---

## ADR-004 HU 设备信息只在严格宿主上使用官方字段号

**背景**：原 `receiverInfo()` 发送 `1=Android, 2=厂商, 3=型号, 4=SDK, 5=CarLocal`。
官方 `CarlifeDeviceInfo` 是 `1=os 2=board 3=bootloader 4=brand 5=cpu_abi … 13=manufacturer
14=model 15=product`。OPPO Car+ 不校验，所以一直能用；CarWith 是否校验未知。

**决定**：`CarLifeHost.officialDeviceInfo()` 为真（小米）时按官方字段发完整设备信息，否则保持旧格式。

**影响**：OPPO 行为零改动；小米侧更接近官方实现。若 CarWith 仍拒绝，下一步才是抓包对比。

**放弃的方案**：全局改成官方字段（无法在 OPPO 设备上复验，风险不对称）。

---

## ADR-005 MEDIA／TTS／VR／DATA 改为尽力而为

**背景**：本应用不转发音频，这四条通道只读并丢弃。若手机延迟开放它们，阻塞等待会拖死整个会话。

**决定**：CMD／VIDEO／TOUCH 为必需；其余四条 8 秒内打不开就跳过，读循环也不启动。

**影响**：少四条通道不影响出画与触控；日志会记录「跳过尚未开放的 X 通道」。

**放弃的方案**：坚持七路齐全（与上游注释一致，但会把「能出画」的会话变成失败）。

---

## ADR-006 独立包不参与官方更新检查

**背景**：官方 Release 的 APK 属于另一个应用，对本包不是「更新」。

**决定**：`AndroidUpdates.selfHosted = BuildConfig.APPLICATION_ID == OFFICIAL_APPLICATION_ID`；
为假时不自动检查、手动点检查时提示「独立安装版」。

**影响**：不会误导用户下载并安装第二个 CarWithin；官方包名下的逻辑一行未改。

---

## ADR-007 构建工具链放在 `.toolchain/`，随工作区自带

**背景**：机器上原本没有 JDK、Android SDK、Gradle 缓存；且当前环境禁止写系统目录、系统 TLS
（schannel）不可用。

**决定**：JDK 21 + Android SDK + Gradle 发行包 + Gradle 缓存 + 临时目录全部放在工作区
`.toolchain/`，用 `.toolchain\build.cmd` 一条命令构建；该目录通过 `.git/info/exclude` 排除，不进仓库。

**影响**：换机器只需重新执行 `bootstrap_*.py`；仓库保持干净。
`build.cmd` 会把 `TEMP`／`TMP` 指向工作区，否则 Kotlin 编译器写系统临时目录会 `AccessDeniedException`。

**放弃的方案**：改注册表/装系统级 JDK（需要管理员权限，且污染环境）。

---

## ADR-008 历史归档用 git bundle + patch，而非复制源码快照

**背景**：需要把「历史文件」长期留存，又不想在仓库里堆几份源码副本。

**决定**：
- `archive/history/carwithin-history.bundle`：`git bundle --all`，含全部分支、标签与提交，2.9 MB；
- `archive/patches/*.patch`：本地改动以补丁形式保存，可单独审阅与重放。

**影响**：恢复历史只需一个 `git clone <bundle>`；补丁可直接 `git apply`。
源码快照可以随时从 bundle 导出，不必额外存一份。

**放弃的方案**：把每个版本的源码目录复制进仓库（体积膨胀、容易与实际代码不一致）。

---

## ADR-009 归档文档与手册放在仓库根和 `archive/`，不改上游 README

**背景**：上游 README 会随新版本变化，改它会在同步上游时反复冲突。

**决定**：新增 `HANDOVER.md`、`DEVELOPMENT.md` 与 `archive/`，全部是纯新增文件；上游文档原样保留，
由 `archive/DOCS-INDEX.md` 统一索引。

**影响**：同步上游时这批文件不会冲突（除非上游新增同名文件）。
`archive/` 的补丁与 bundle 属于本项目自有内容，不随上游更新。

---

## ADR-010 本田 NWG150 复用 PXC 会话，而不是另写一套连接

**背景**：iOS 已支持两款本田（NS125LA 800×480、NS150LA 896×768），都走亿连/EasyConnection PXC；
安卓侧此前没有任何本田支持。用户的五羊本田 NWG150 热点名为 `DIRECT-go-NWG150-C885B9`，
与新大洲 NS150LA 的 `DIRECT-go-SDH-…` 同族命名（NS125LA 是 `DIRECT-LA-…`），因此判断为同一协议族。

**决定**：
- `Transport` 新增 `HONDA_TCP`，`StreamProfile.hondaNwg150()` 预设 896×768@30 / 4 Mbps / H.264。
- 不新建连接类：`TailingConnection` 增加 `honda()` 分支，复用 10920/10921/10922/10930 骨架与 RSA 身份。
- **媒体尺寸以仪表 `0x10` 配置为准**：`TailingConnection` 记录 `negotiatedWidth/Height`，
  `MirrorSession` 用它建立编码器，预设尺寸只是兜底。
- 帧封装 `[u32 len][Annex-B]`（无 8 字节前缀，与极核不同）；回复编码字段固定 3。
- `0x201D0 SWITCH_FRONT` 采用**超时补发**：先等逐帧 `0x72`，3 秒没等到才补发，避免对不需要它的车型多发。
- 身份校验放宽为「有 HUName 且给出 HUID 即通过」，并把 HUName/channel/flavor 记入日志。

**影响**：实车验证到「仪表出画」：P2P 凭据加入成功、身份核对通过、媒体协商 1024×608、编码器正常
（1.0.7.12–1.0.7.13，2026-12-02 实车日志）；长时稳定性、锁屏与触控未逐项验收。
若仪表只开普通热点（非 Wi-Fi Direct），现有 P2P 流程扫不到，需要补 `WifiNetworkSpecifier` 联网。

**放弃的方案**：新建 `HondaConnection`（会重复 200+ 行 accept/RSA 骨架，两处逻辑容易走偏）。

---

## ADR-011 改动回流上游，本地只保留「私有」补丁

**背景**：1.0.7 时代本地分支积累了 15 个补丁，同步上游时冲突多、review 成本高；而宿主适配、
本田支持这些改动对所有用户都成立，没有理由长期留在私有分支。

**决定**：
- 向作者提 PR：#232（CarWith 4.1 协商与延后开通道 + 异常路径回归）、#231（NWG150 预设，作者整理进 #239）；
- 两者合并后，把本地分支**重建**在上游 `main 2f17f4f` 之上，只保留 3 个私有功能提交 + 1 个测试兜底提交；
- 补丁序列按基线分目录（`on-1.0.7/` 15 个、`on-main-2f17f4f/` 5 个）。

**影响**：本地与上游不再分叉，后续 `git merge origin/main` 基本无冲突；同步成本从「移 15 个补丁」降到「合一条主线」。

**放弃的方案**：继续在 1.0.7 基础上叠补丁（每次上游发版都要重解一遍冲突，且贡献无法回流）。

---

## ADR-012 省电优先：CarLife 默认 30 FPS，唤醒锁只在投屏期间持有

**背景**：上游默认 60 FPS、会话期间常驻持锁。摩托车场景是手机放兜里/支架上长时间亮屏投屏，
60 FPS 对「静态导航画面」没有收益，却显著增加功耗与发热；锁常驻还会让「只连 CarLife 不看仪表」时白白耗电。

**决定**：
- `ProjectionService.DEFAULT_CARLIFE_FPS = 30`（设置里仍可选 20/30/60）；
- `holdLocks()`/`releaseLocks()` 以 `output != null` 为准：只有真正向仪表投屏时才持有
  `PARTIAL_WAKE_LOCK` 与 `WIFI_MODE_FULL_HIGH_PERF`；`onDestroy` 兜底释放。

**影响**：`1.0.10.22` 起默认 30 FPS；切换帧率仅在 source/output 都空闲时允许（避免中途改参数导致会话崩）。
**待验证**：30 FPS 下仪表观感与音频问题是否相关，需真机复测（交接手册 §7.1、§9）。

**放弃的方案**：把帧率写进每个 `StreamProfile`（型号多、维护散）；彻底去掉唤醒锁（锁屏必断流，1.0.7.16 已验证）。

---

## ADR-013 固定端口的回归测试在「端口被系统保留」时跳过，而不是失败

**背景**：`CarLifeDeferredChannelTest` 必须占用 7240/8240 等真实端口。Windows 上 Hyper-V/HNS/WinNAT
会动态保留若干 TCP 端口段（本机实测 7238–7337、8155–8254），此时 bind 报
`Address already in use`，但 `netstat` 看不到任何监听——5 条用例会整片变红，看起来像代码坏了。

**决定**：
- 类初始化时探测这些端口能否 bind，不能则用 JUnit `Assume` 跳过，并在报告里写明确认与恢复命令；
- 测试自己设 `SO_REUSEADDR` 再 bind，避免上一轮 socket 的 TIME_WAIT 造成假失败；
- 延迟绑定端口的线程登记到 `lateBinders`，`@After` 先 join 再关闭，避免端口泄漏到下一个用例。

**影响**：`git bundle`／CI（Linux）上仍会真实执行这 5 条；本机在端口被保留时显示「跳过」而不是「失败」。
**放弃的方案**：让 `CarLifeLink` 的端口可注入（要改已被上游合并的生产代码，收益不抵风险）。

**放弃的方案（补记）**：把测试改成随机端口（`CarLifeLink` 里端口是枚举常量，改造成本大于收益）。
