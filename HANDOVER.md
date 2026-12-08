# 交接手册 · CarWithin Android（小米版 / 五羊本田 NWG150）

> 适用对象：接手这个分支的 Android 开发者（懂安卓、不熟悉本项目）。
> 快照时间：**2026-12-08**　分支：`xiaomi/android-1.0.10`　基线：上游 `origin/main 2f17f4f`　版本：**1.0.10.22（versionCode 22）**
> 配套：[开发手册](DEVELOPMENT.md) · [归档索引](archive/INDEX.md) · [决策记录](archive/DECISIONS.md) · [文档地图](archive/DOCS-INDEX.md)

---

## 0. 五分钟接手

三件事就能确认「这套东西在我手上是活的」：

```powershell
# 1. 构建 + 108 项单测 + lint（不需要系统里装 JDK/SDK，全在 .toolchain/）
cmd /c ".toolchain\build.cmd"

# 2. 装机（debug 签名，可直接侧载；包名独立，不会覆盖官方版）
adb install -r .toolchain\out\CarWithin-1.0.10.22-xiaomi-honda.apk

# 3. 看日志：应用内「设置 → 诊断与实验 → 连接日志」→ 点「复制日志」
```

**三条不能破的约定**：

1. **包名必须是 `com.xmz28.carwithin.xiaomi`**。改回官方 `com.xmz28.carwithin` 会因签名不同装不上，也会和官方版抢同一个应用身份。
2. **版本号四位制**：`versionName = 1.0.10.N`，`N` 必须等于 `versionCode`，用 `android\tools\bump-version.ps1` 改，不要手写。
3. **发版必须同时更新归档三件套**（`CHANGELOG.md` / `ARTIFACTS.md` / `REFS.md`），这是本仓库的固定流程，不是可选项。见 §4.3。

---

## 1. 现状快照

| 维度 | 值 |
|---|---|
| 分支 / 基线 | `xiaomi/android-1.0.10` / 上游 `origin/main 2f17f4f`（已含作者合并的 #232、#239） |
| 本地改动 | 只碰 10 个文件：5 个补丁（`archive/patches/on-main-2f17f4f/`），**不与上游分叉**，随时可再同步（§10） |
| 包名 / 应用名 | `com.xmz28.carwithin.xiaomi` / 「CarWithin 小米版」 |
| 版本 | `versionName 1.0.10.22` / `versionCode 22` |
| 单测 | **108 项 / 20 个测试类**；本机复跑 103 通过 + 5 跳过（跳过的是延后通道用例，原因见 §8 #14） |
| Lint | **0 error / 73 warning / 3 hint**（警告均为上游存量风格项） |
| 产物 | `.toolchain/out/CarWithin-1.0.10.22-xiaomi-honda.apk`，16,057,135 字节（15.31 MiB），debug 签名 |
| SHA-256 | `6C97161142938993A55A85FDD1169EF8C827FEA2EA2DBEC9BB75AF0F7D26F3AB` |
| 公开镜像 | <https://github.com/KAWS-mate/CarWithin>，Release `xiaomi-1.0.10.22` |
| 真机状态 | **1.0.10.22 尚未上机**；真机证据来自 1.0.7.x 那批包（§2） |

> 一句话：**代码与构建是绿的，协议也曾在真机走通，但「1.0.10.22 这个包」还没在车上验过一次。**
> 接手第一件事就是装上它，按 §9 复测。

---

## 2. 验证状态矩阵（最重要，别把编译通过当成实车通过）

| # | 项目 | 结论 | 依据 / 日期 | 证据在哪 |
|---|---|---|---|---|
| 1 | 编译、单测、lint | **已验证** | 2026-12-08 本机复跑：108 项（103 通过 + 5 跳过）、lint 0 error | 本文 §1；`archive/ARTIFACTS.md` |
| 2 | 独立安装、与官方包共存 | **已验证** | 不同 `applicationId`，两个包可同时存在 | `archive/DECISIONS.md` ADR-001 |
| 3 | 小米 CarWith 被拉起并开放 7 个端口 | **已验证**（1.0.7.x 的包） | 2026-12-02 真机日志：7240/8240/9240/9241/9242/9340/9440 全通 | `archive/CHANGELOG.md` 1.0.7 小节 |
| 4 | CarLife 4.1 版本协商 + 挑战 + RSA/AES | **已验证**（同上） | 版本 matchStatus=匹配，加密通道建立 | 同上 |
| 5 | 1024×608 画布与首帧出画 | **已验证**（同上） | `MD_VIDEO_INIT_DONE 1024×608`，收到 `VIDEO_FRAME` | 同上 |
| 6 | 小米链路在 1.0.10.22 上的复测 | **待验证** | 代码已从上游合入（#232），但本版未上机 | 需按 §9 走一遍 |
| 7 | 本田 NWG150：P2P 发现 + 凭据加入 | **已验证**（1.0.7.12） | 2026-12-02 实车：`NWG150-C885B9` 加入成功 | `archive/CHANGELOG.md` 1.0.7.12 |
| 8 | 本田 NWG150：身份核对 + 媒体协商 1024×608 + 编码器 | **已验证**（1.0.7.12–.13） | 实车日志：身份通过、协商 1024×608、编码器启动 | 同上 |
| 9 | 本田 NWG150：仪表实际出画 | **部分验证** | 会话建立、帧已发；长时稳定性、锁屏、触控未逐项验收 | 同上 |
| 10 | 投屏时音频 | **未闭环（已知问题）** | 用户反馈：连仪表投屏后声音消失 | §7.1，含 3 组对照实验 |
| 11 | 触控回传（点按/滑动） | **未逐项验收** | 代码路径存在（`ProjectionService.touch`），没有验收记录 | §9 第 6 步 |
| 12 | 其它机型/其它仪表 | **未验证** | 只有小米 + NWG150 一条链路 | — |
| 13 | 延后开通道的 5 条异常回归（#232 要求项） | **已验证**（端口可用时） | 2026-12-08 11:18 全绿；之后本机端口被系统保留，转为跳过 | §8 #14 |

**读法**：#1–#5、#7–#8 是有真机日志的事实；#9–#12 是「代码在、但没走完验收」。接手人不要因为 #1 全绿就认为 #9 已经安全。

---

## 3. 目录导航

```text
CARWITH/
├─ HANDOVER.md            ← 本文件（先读）
├─ DEVELOPMENT.md         ← 开发手册：架构、协议、改动 recipe
├─ archive/               ← 历史归档：版本史、决策、补丁、bundle、产物校验
│  ├─ INDEX.md            ← 归档用法与「从 bundle/补丁重建」
│  ├─ REFS.md             ← 分支/标签/提交对照
│  ├─ CHANGELOG.md        ← 版本变更史
│  ├─ DECISIONS.md        ← ADR-001 ~ ADR-012（为什么这么改）
│  ├─ ARTIFACTS.md        ← 产物、SHA-256、工具链版本
│  ├─ DOCS-INDEX.md       ← 全仓库文档地图
│  ├─ patches/            ← 按基线分组的补丁序列（可 git am 重放）
│  ├─ history/            ← 完整 git 历史 bundle（生成物，不入 git）
│  └─ scripts/refresh-archive.ps1
├─ android/               ← 安卓工程（真正在改的部分）
│  ├─ app/src/main/java/com/example/carwithin/
│  ├─ app/src/test/java/com/example/carwithin/   ← 108 项单测
│  ├─ tools/release.ps1   ← 发版助手（升版→打包→刷新归档，构建要先单独跑）
│  ├─ tools/bump-version.ps1
│  └─ README.md           ← 上游安卓说明（含兼容性表，本项目只加了一行）
├─ App/ Sources/ Tests/   ← iOS 源码（上游，本项目不动）
├─ docs/                  ← 仪表/BMS 适配文档（上游）
└─ .toolchain/            ← 本地工具链与产物（不进 git，用 .git/info/exclude 排除）
   ├─ build.cmd           ← 唯一构建入口
   ├─ jdk21/ android-sdk/ gradle-home/
   └─ out/                ← 构建出的 APK
```

`.toolchain/` 约 2.8 GB，已排除在 git 之外，所以 `git status` 永远是干净的。

---

## 4. 环境与构建

### 4.1 工具链（全部自带，不需要系统安装）

| 组件 | 版本 | 位置 |
|---|---|---|
| JDK | Temurin 21.0.13.1+2 | `.toolchain/jdk21` |
| Gradle | 9.4.1（wrapper） | `.toolchain/gradle-home` |
| AGP / Kotlin | 9.2.1 / 2.2.10 | `android/gradle/libs.versions.toml` |
| Android SDK | compileSdk 37 / minSdk 26 | `.toolchain/android-sdk` |
| build-tools | 36.0.0（AGP 默认）、37.0.0 | 同上 |

### 4.2 命令

```powershell
cmd /c ".toolchain\build.cmd"                          # 默认三条任务：单测 + lint + 打包
cmd /c ".toolchain\build.cmd testDebugUnitTest"        # 只跑单测
cmd /c ".toolchain\build.cmd clean assembleDebug"      # 任意 Gradle 参数
cmd /c ".toolchain\build.cmd testDebugUnitTest --tests ""*.CarLifeDeferredChannelTest"""   # 只跑某组
```

`build.cmd` 做了四件必要的事，所以**不要绕过它直接敲 `gradlew.bat`**：

- 设好 `JAVA_HOME` / `ANDROID_HOME` / `ANDROID_USER_HOME` / `GRADLE_USER_HOME`；
- 把 `TEMP` / `TMP` 指到 `.toolchain/tmp`（否则 Kotlin 编译器写系统临时目录会 `AccessDeniedException`）；
- 加 `--no-watch-fs`（文件监视器在当前环境开不了线程）；
- 只用 `call gradlew.bat --console=plain`，不受交互终端影响。

产物：`android/app/build/outputs/apk/debug/app-debug.apk`；分发前拷到 `.toolchain/out/` 并改名。

### 4.3 一次完整发布（固定流程，每次必做）

```powershell
# 1) 升版本 + 构建 + 打包 + 刷新补丁/MANIFEST/bundle，并打印待粘贴的归档文字
powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "一句话说明本版改了什么"

# 2) 按脚本打印的三段文字更新归档
#    archive/CHANGELOG.md   追加一条
#    archive/ARTIFACTS.md   替换「当前产物」，上一版移到历史行
#    archive/REFS.md        发布版本对照表 +1 行

# 3) 分两次提交
git commit -m "feat(android): …"            # 代码
git commit -m "归档：刷新补丁系列（NNNN）"    # 归档

# 4) 校验
git bundle verify archive\history\carwithin-history.bundle
```

> `release.ps1` **不自己跑构建**（Gradle daemon 会拖住 PowerShell 管道）。正确顺序是：
> 先 `cmd /c ".toolchain\build.cmd"`，再跑 `release.ps1 -Note "…"`。
> 构建失败需要重打包时用 `-SkipBump`（沿用当前版本号，不白烧一个号）。
> 归档步骤会自动以 `origin/main` 的 merge-base 为基线，把补丁写进 `archive/patches/on-main-<短哈希>/`；
> 换基线时用 `-Base` / `-Label` 覆盖。
> 脚本文件必须是 **UTF-8 带 BOM**，否则 PowerShell 5.1 会按 GBK 解析中文而报错。

### 4.4 归档原则（history/ 与 patches/）

- `archive/history/carwithin-history.bundle`：`git bundle --all` 的生成物，含全部分支/标签/提交，**不入 git**，只留在磁盘与 Release 附件里；
- `archive/patches/<基线>/`：本地改动以补丁形式保存，可 `git am` 重放；**只含 `android/` 下的代码与配置**，文档走 git 历史；
- 每次刷新后 `git bundle verify` 必须输出 `is okay`。

---

## 5. 小米这条链路是怎么走通的

```text
CarWithin（本 App，扮演 HU）              小米 CarWith（MD）              仪表
─────────────────────────                ─────────────────             ────
点「启动本机 CarLife」
  ├─ 起前台服务，连 127.0.0.1:7240
  ├─ startActivity 拉起 CarWith 的
  │   CarlifeAdbActivity ──────────────► CarWith 启动 CarLife 引擎
  │                                      打开 7240/8240/9240/9241/
  │                                      9242/9340/9440 七个端口
  ├─ CMD 连上 → 立刻发 CarLife 4.1 ─────► 回 MD_VERSION（匹配）
  ├─ 再逐个开其余通道 ◄─────────────────  这时才监听 VIDEO 等
  ├─ 挑战 → 准入 → RSA/AES → 请求画布 1024×608
  ├─ 收到 H.264 关键帧 → 本机预览 + 触控回传
  └─ 若已连仪表 → 重编码后按 transport 发出 ──────────────────► 仪表
```

四个必须知道的点（改代码前务必读）：

1. **入口**：`com.miui.carlink/com.miui.carlink.castfwk.usb.CarlifeAdbActivity`。名字里的 `Adb` 是历史命名，
   普通 `startActivity` 就能拉起，不需要 root／adb 客户端／系统签名。
2. **协议 4.1**：CarWith 走 4.1（OPPO 走 4.0）。发错版本会被拒（日志 `版本协商：不匹配`）。
3. **延后开通道**：CarWith 在收到 HU 版本前不监听 VIDEO 等端口，先全连必然卡到超时。
   所以小米路径是「连 CMD → 发版本 → 起 CMD 读线程 → 再逐个开其余通道」，每通道 2 秒上限、失败可重试。
4. **MIUI 限制**：没给「后台弹出界面」权限时，`startActivity` 不报错但界面不出现，
   表现与「端口没监听」完全一样。这是最高频的假故障。

代码位置：`LocalCarLifeHost.kt`（宿主表与入口）、`vendor/carlife/CarLifeLink.java`（协议与开通道顺序）、
`ProjectionService.kt`（编排与会话生命周期）。

---

## 6. 本田 NWG150 链路（亿连 / PXC）

| 环节 | 事实 |
|---|---|
| 车 | 五羊本田 NWG150，7 英寸 TFT，**1024×608** |
| 协议族 | 亿连 / PXC，与台铃、极核共用 10920/10921/10922 + 出向 10930 骨架 |
| 组网 | Wi-Fi Direct，设备名 `NWG150-C885B9`（无 `DIRECT-go-` 前缀；`DIRECT-go-…` 是热点 SSID） |
| 凭据 | 只接受 WPA2 密码，**不吃 WPS PBC**；代码先按 `SSID + 密码` 加入，失败回退 WPS |
| 身份 | 打官方包名 `com.sundirohonda.app`，只要求给出 `HUName` + `HUID` |
| 画布 | **以仪表 `0x10` 报的尺寸为准**（`negotiatedWidth/Height`），预设尺寸只兜底 |
| 帧封装 | `[u32 长度][Annex-B]`，无 8 字节前缀（与极核不同） |
| 通道静默 | 媒体配置后仪表不再发消息是正常的，**不能当超时判死** |
| `0x201D0 SWITCH_FRONT` | 部分车型需要；等逐帧 `0x72` 超时 3 秒才补发 |

历史坑（按踩到的顺序，都已修）：P2P 扫不到 → 设备名带不带前缀 → WPS 不被接受 →
1024×608 被压成 1024×576（需要 `DISABLE_RESOLUTION_OPTION`）→ 控制通道 10 秒读超时误判 →
锁屏后 CPU/Wi-Fi 挂起导致 socket 断。详见 `archive/CHANGELOG.md` 的 1.0.7.10–1.0.7.16。

---

## 7. 已知问题与风险

### 7.1 投屏到仪表时声音消失（未闭环，优先级最高）

**现象**：连上仪表开始投屏后，声音消失；停止投屏后恢复。

**代码层面的事实**（已核对，可作为排查起点）：

- 本应用**不做任何静音或音频路由操作**：`CarLifeAudio` 只是把收到的 PCM 用 `AudioTrack` 本地播放
  （`USAGE_MEDIA` / `USAGE_ASSISTANCE_NAVIGATION_GUIDANCE`）；只有 `model == BROWSER` 且开了
  `browserSound` 时才改走浏览器；
- 因此「声音消失」更可能来自**链路共存**或**对端策略**，而不是本应用静音。

**三组对照实验（做完就能定性，请务必按顺序记日志）**：

| 组 | 条件 | 若声音正常 → 指向 |
|---|---|---|
| A | 手机连蓝牙耳机，**不投屏**，只用 CarWith 导航 | 基线；不正常说明与投屏无关 |
| B | 同一副耳机，**有线/无线投屏到仪表** | 投屏本身触发（P2P 与 A2DP 抢 2.4G / 对端暂停媒体） |
| C | **关掉蓝牙**，投屏到仪表，声音走手机外放 | 外放也不响 → 应用内音频链路；外放正常 → 蓝牙共存 |

补充观察点：投屏期间 CarWith 是否自动暂停媒体、`AudioTrack` 是否报 `DEAD_OBJECT`、
`AudioManager.getDevices()` 里输出设备是否被切走。

### 7.2 1.0.10.22 未上机

本版是「重建到上游 main」后的第一个包：代码来源、版本号、私有改动都变了，**真机行为需要重走一遍**（§9）。
特别是 30 FPS 默认值（上游 60）与「只在投屏期间持唤醒锁」这两处本地改动。

### 7.3 仪表只开普通热点时扫不到

若仪表不亮 Wi-Fi Direct（只有普通热点），P2P 发现拿不到设备。当前可用「直连当前 Wi-Fi 网关」绕过；
根治需要补 `WifiNetworkSpecifier` 联网（见 `archive/DECISIONS.md` ADR-010 的「影响」）。

### 7.4 两个 CarWithin 同时投屏会抢 UDP 5012

官方版与本版可以共存，但同时向仪表投屏会抢同一个端口，表现为仪表无画面。同一时间只运行一个。

---

## 8. 已知坑（按踩到概率排序）

| # | 症状 | 原因 | 处理 |
|---|---|---|---|
| 1 | 点「启动本机 CarLife」后一直「等待手机端监听超时」，CarWith 界面没出现 | MIUI 未允许「后台弹出界面」，入口被静默丢弃 | 设置 → 应用管理 → CarWithin 小米版 → 权限 → 后台弹出界面 → 允许 |
| 2 | `adb install` 报 `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | 装了同包名的官方包 | 本版包名不同，正常不会遇到；确认 APK 是不是官方包 |
| 3 | 构建报 `AccessDeniedException: …\Temp\kotlin-compiler-*.alive` | 系统临时目录对子进程不可写 | 只用 `.toolchain\build.cmd`（已把 TEMP/TMP 指到工作区） |
| 4 | 构建报 SDK 许可未接受 / `AndroidLocationsBuildService` | 环境变量缺失或互相矛盾 | 只用 `build.cmd`；不要同时设 `ANDROID_SDK_HOME` 和 `ANDROID_USER_HOME` |
| 5 | 构建莫名卡住、daemon 无输出 | 改了环境变量却复用旧 daemon | `android\gradlew.bat --stop` 后重跑 |
| 6 | `release.ps1` 卡住不返回 | Gradle daemon 继承了 PowerShell 管道 | 先 `build.cmd`，再跑 `release.ps1`（脚本自己不再调 Gradle） |
| 7 | `release.ps1` 报中文乱码/语法错 | 文件被存成 UTF-8 无 BOM | 另存为 **UTF-8 with BOM** |
| 8 | `git fetch` 报 `schannel: AcquireCredentialsHandle failed` | 本机 schannel TLS 不可用 | git 加 `-c http.sslBackend=openssl`；下载改用 Python（自带 OpenSSL） |
| 9 | 推分支被拒：`refusing to allow a Personal Access Token to create or update workflow` | 分支含 `.github/workflows`，PAT 缺权限 | fine-grained PAT 开 **Workflows: Read and write**（连打 tag 也会被拒） |
| 10 | 构建日志出现 `Observed package id 'platforms;android-37.0' in inconsistent location` | SDK 目录里有多余副本 | 删掉 `.toolchain/android-sdk/platforms/` 下非标准目录 |
| 11 | 扫描不到 `NWG150-*` | 仪表没亮 Wi-Fi Direct，或手机已连别的热点 | 先看日志「P2P 发现 N 台」；必要时用「直连当前 Wi-Fi 网关」 |
| 12 | 锁屏几十秒后投屏断（`Software caused connection abort`） | 息屏后 CPU 挂起、Wi-Fi 省电 | 已在投屏期间持 `PARTIAL_WAKE_LOCK` + `WIFI_MODE_FULL_HIGH_PERF`；若仍断，查是否被系统省电策略杀掉 |
| 13 | 连接日志看不到关键行 | 旧版本只留 30 条 | 本版 200 条 + 时间戳 + 「复制日志」 |
| 14 | 单测里 5 条延后通道用例变成「跳过」，或直接报 `BindException: Address already in use` 但 `netstat` 看不到监听 | Windows 的 Hyper-V/HNS/WinNAT 会动态保留一段 TCP 端口，可能正好压住 7240/8240 | 查 `netsh interface ipv4 show excludedportrange protocol=tcp`；管理员执行 `net stop winnat` → 跑测试 → `net start winnat`；或换一台没开 Hyper-V 的机器 / Linux |

---

## 9. 上机复测清单（1.0.10.22 的第一次验收）

按顺序做，每步记录「预期日志关键字」，任何一步不符就停下来查 §11。

| 步 | 操作 | 预期 | 不符时先查 |
|---|---|---|---|
| 1 | 装包，允许「附近设备」+「后台弹出界面」 | 「关于」页显示 `1.0.10.22（22）` | §8 #1 |
| 2 | 设置 → 诊断与实验 → 车联入口诊断 | 输出宿主包名 `com.miui.carlink` 与版本 | 入口是否改名（§11） |
| 3 | 点「启动本机 CarLife」，进 CarWith 的百度 CarLife 无线连接 | CarWith 界面被拉起；日志出现 7240 已连接、版本匹配 | §8 #1、`版本协商` 行 |
| 4 | 等首帧 | 出现「画布 W×H 1024×608」「首帧」 | §11 表 |
| 5 | 本机预览里点按/滑动 | 车机端有响应（触控回传） | 画布尺寸是否为 0、TOUCH 通道是否打开 |
| 6 | 锁屏 2 分钟 | 会话不断、预览恢复 | §8 #12 |
| 7 | 选「本田 NWG150」→ 扫描 → 连接 | 日志：P2P 发现 → 凭据加入成功 → 身份通过 → 媒体 1024×608 → 编码器启动 | §8 #11 |
| 8 | 仪表看画面 | 仪表出现投屏画面 | §6 的画布/封装项 |
| 9 | 播放导航语音 + 音乐 | **记录声音是否正常**（§7.1 的 A/B/C 三组） | §7.1 |
| 10 | 停止投屏、退出应用 | 唤醒锁释放，无残留前台通知 | — |

做完把日志贴进 `archive/CHANGELOG.md` 的新版本条目，并把 §2 矩阵对应行改成「已验证」。

---

## 10. 同步上游新版本

上游迭代很快（`main` 几乎每天有提交），本项目**不与上游分叉**，同步成本很低：

```powershell
git -c http.sslBackend=openssl fetch --tags origin
git log --oneline HEAD..origin/main -- android/        # 看上游改了哪些
git merge origin/main                                  # 冲突只可能出现在本地补丁碰过的那 10 个文件
cmd /c ".toolchain\build.cmd"
```

冲突热点（按经验排序）：`build.gradle.kts`（versionCode/versionName）、`AndroidManifest.xml`（label/queries）、
`AndroidUpdates.kt`（selfHosted）、`ProjectionService.kt`（fps 默认值与锁）、`MainActivity.kt`（页面结构）。

**移植后必查**：① `LocalCarLifeHost` 仍被 `ProjectionService` 使用；② 首页不再硬编码 `com.oplus.ocar`；
③ `strings.xml` 里 `app_name_variant` 还在；④ `BuildConfig.OFFICIAL_APPLICATION_ID` 仍指向官方包名。

### 10.1 向上游提 PR（推荐做法）

本地改动里凡是对所有用户都成立的（宿主适配、本田支持、异常路径修复），**先提上游**，再在本地保留独立包名这类私有改动。
本次就是这条路：**#232 已合并**（CarWith 4.1 协商 + 延后开通道 + 启动修复 + 异常路径回归），
**#231 → #239 已合并**（NWG150 预设 + 极核握手兼容），本地随后重建到 `main`，私有改动只剩三类。

- 提 PR 前：跑 `testDebugUnitTest`，异常路径要有确定性测试（不靠时序碰运气）；
- 提交信息用中文、一句话说清「做了什么 + 为什么」，与上游风格一致；
- 作者 review 过的点（例如「重试时重置握手状态」）会由他自行跟进提交，不要重复改。

---

## 11. 排障与自救

```powershell
# 应用日志（协议握手 + 投屏统计）
adb logcat -s CarWithin CarWithinPreview

# 应用内：设置 → 诊断与实验 → 连接日志（200 条，带时间戳，「复制日志」一键拷出）
```

| 现象 | 首先看 | 结论方向 |
|---|---|---|
| 「等待手机端监听超时」 | 宿主是否被拉起、7240 是否 `ECONNREFUSED` | 后台弹出界面权限 / 入口改名 / 包名判断 |
| 「版本协商：不匹配(n)」 | `MD_VERSION` 返回值 | 协议版本号（4.0 vs 4.1） |
| 「手机身份证明：失败」 | proof 的 brand/model/sdk 来源 | `MD_INFO` 解析或 challenge 拼接 |
| 卡在「已声明内容加密能力」 | 是否收到 `MD_RSA_KEY_REQUEST` | 对端不接受该能力声明 |
| 卡在「请求画布」 | `MD_ENCRYPT_READY`、`MD_VIDEO_INIT_DONE` | 加密未就绪 / 画布参数被改 |
| 有握手无画面 | `VIDEO_FRAME` 计数 | 未推流、关键帧请求无效 |
| 有画面无触控 | 画布尺寸是否 > 0 | 坐标换算或 TOUCH 通道 |
| 仪表无画面 | 是否另一个 CarWithin 也在投屏 | 抢 UDP 5012 |

**回退**：

```powershell
git checkout xiaomi/android-1.0.7      # 1.0.7 时代那批真机验证过的代码
git checkout android-v1.0.10           # 完全回到上游某个标签
```

**从归档重建**：见 [archive/INDEX.md](archive/INDEX.md)（bundle 克隆 + 补丁重放）。

---

## 12. 术语表

| 术语 | 含义 |
|---|---|
| HU / MD | Head Unit（车机）／Mobile Device（手机）。本应用扮演 HU，手机上的车联组件扮演 MD |
| CarLife | 百度车联协议，本项目通过本机 7 个 TCP 端口通信 |
| Car+ | OPPO 的车联应用（`com.oplus.ocar`），上游最早验证过的宿主 |
| CarWith | 小米车联应用（`com.miui.carlink`），本项目主要的宿主 |
| 延后开通道 | 先协商版本再连其余端口，CarWith 必须如此（`defersChannels`） |
| 代际守卫（generation） | 每次重试 `generation++`，旧读线程发现代际不符即静默退出，避免旧连接污染新会话 |
| PXC | 亿连系仪表的私有协议（台铃/极核/本田共用骨架） |
| transport | 仪表输出方式：`DIRECT`、`KCP`、`JPEG`、`TAILING_TCP`、`ZEEHO_TCP`、`HONDA_TCP` |
| 显示区域 | 按仪表型号裁剪画面边距（`OutputDisplayArea`） |

---

## 13. 责任边界与许可

- **上游（xmz28）**：CarLife 协议栈、各仪表协议、编码链路、iOS 全部功能、构建脚本。本地分支不改其协议实现，只做宿主适配与少量私有改动。
- **本地分支**：宿主适配（已回流上游）、本田 NWG150、独立包名/版本规则/更新屏蔽、30 FPS 与按需持锁、复制日志、归档与手册。
- 分界线就是 `archive/patches/on-main-2f17f4f/` 里的 5 个补丁；补丁之外的都是上游代码。
- 许可：**AGPL-3.0**（`LICENSE`）。注意 [carone](https://github.com/taksssss/carone) 是 GPL-3.0，只可对照思路，不可复制代码（见 `DEVELOPMENT.md` §4.6）。
