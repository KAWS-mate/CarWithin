# 交接手册 · CarWithin Android（小米 CarWith 分支）

> 适用对象：接手这个本地改造的人（包括几个月后的自己）。
> 快照时间：**2026-12-07**　当前分支：`xiaomi/android-1.0.10`　基线：上游 `android-v1.0.10`
> 配套文档：[开发手册](DEVELOPMENT.md) · [归档索引](archive/INDEX.md) · [决策记录](archive/DECISIONS.md)

---

## 1. 三十秒了解

CarWithin 让手机「扮演车机」：接管本机 CarLife，把画面再投给摩托车仪表。
本项目在官方 Android 版基础上做了一件官方没做的事：**让「接管本机 CarLife」这一步支持小米 CarWith**，
并把成品做成**独立安装的 App**，与官方版本共存。

| 维度 | 状态 |
|---|---|
| 代码 | 可编译，分支 `xiaomi/android-1.0.7`，工作区干净 |
| 单测 | **56 项全部通过** |
| Lint | **0 error / 40 warning**（存量风格项） |
| 产物 | `.toolchain/out/CarWithin-1.0.10.17-xiaomi-honda.apk`（1.0.7 / versionCode 6 / debug 签名） |
| **真机验证** | **未完成**：小米 CarWith 出画、本田 NWG150 投屏都还没在我们手上跑通一次 |

> 一句话风险提示：**代码层面全部就绪，卡点在真机联调**。接手第一件事就是装机看日志。

---

## 2. 目录导航

```text
CARWITH/
├─ HANDOVER.md            ← 本文件
├─ DEVELOPMENT.md         ← 开发手册（架构与协议）
├─ archive/               ← 历史归档（bundle、补丁、版本史、决策）
│  └─ scripts/refresh-archive.ps1   ← 发版前刷新 bundle + 补丁
├─ android/               ← 安卓工程（真正在改的部分）
│  ├─ app/src/main/java/com/example/carwithin/
│  ├─ README.md           ← 上游安卓说明（含兼容性表）
│  └─ 九号4.3寸实车验证.md
├─ App/ Source/ Tests/    ← iOS 源码（上游，本项目不改）
├─ docs/                  ← 仪表/BMS 适配文档（上游）
└─ .toolchain/            ← 本地工具链与产物（不进 git）
   ├─ build.cmd           ← 唯一构建入口
   ├─ jdk21/ android-sdk/ gradle-home/
   └─ out/                ← 构建出的 APK
```

`.toolchain/` 通过 `.git/info/exclude` 排除，`git status` 永远是干净的。

---

## 3. 环境与构建（一页）

**不需要在系统里装任何东西**：JDK 21、Android SDK、Gradle 缓存都在 `.toolchain/`。

```powershell
.toolchain\build.cmd                                  # 默认三条任务
.toolchain\build.cmd clean assembleDebug              # 任意 Gradle 参数
```

等价于（脚本已设好环境变量）：

```powershell
$env:JAVA_HOME=".toolchain\jdk21"; $env:ANDROID_HOME=".toolchain\android-sdk"
$env:ANDROID_USER_HOME=".toolchain\android-user-home"; $env:GRADLE_USER_HOME=".toolchain\gradle-home"
$env:TEMP="$PWD\.toolchain\tmp"; $env:TMP=$env:TEMP
cd android; .\gradlew.bat --no-watch-fs testDebugUnitTest lintDebug assembleDebug
```

产物：`android/app/build/outputs/apk/debug/app-debug.apk`，拷贝到 `.toolchain/out/` 后改名分发。

工具链版本、SHA-256、重建步骤见 [archive/ARTIFACTS.md](archive/ARTIFACTS.md)。

### 3.1 一次完整发布（固定流程，每次必做）

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "一句话说明本版改了什么"
```

脚本依次完成：升版本（`versionCode` +1，`versionName` 追加第四位）→ 构建 + 58 项单测 + lint →
打包到 `.toolchain/out/CarWithin-<版本>-xiaomi-honda.apk` → 刷新补丁 / MANIFEST / bundle，
最后打印三段待粘贴的归档文字（CHANGELOG 条目、ARTIFACTS 当前产物块、REFS 发布行）。

**归档与说明文档是发版的一部分，不是可选的收尾**：

1. `archive/CHANGELOG.md`：追加一条，写清改了什么 + 版本号；
2. `archive/ARTIFACTS.md`：替换「当前产物」，把上一版移到历史行；
3. `archive/REFS.md`：发布版本对照表加一行、功能提交表加一行；
4. `HANDOVER.md` / `DEVELOPMENT.md`：**行为或约定变了才改**（纯功能改动不必动手册）；
5. 提交分两次：代码一个提交、`归档：刷新补丁系列（NNNN）` 一个提交；
6. 每次刷新后 `git bundle verify` 必须通过。

`-SkipBuild` / `-SkipBump` 用于构建失败后重跑打包与归档，避免多烧一个版本号。

---

## 4. 小米这条链路是怎么走的

```text
CarWithin（本 App）                       小米 CarWith                仪表
─────────────────                        ───────────                ────
点「启动本机 CarLife」
  ├─ 起前台服务，开始连 127.0.0.1:7240
  ├─ 拉起 CarWith 的
  │   CarlifeAdbActivity ───────────────► CarWith 启动 CarLife 引擎
  │                                        打开 7240/8240/9240/9241/
  │                                        9242/9340/9440 七个端口
  ├─ CMD 连上 → 立刻发 CarLife 4.1 版本 ──► 返回 MD_VERSION（匹配）
  ├─ 再逐个开其余通道 ◄──────────────────  这时才监听 VIDEO 等
  ├─ 挑战 → 准入 → RSA/AES 加密 → 请求画布
  ├─ 收到 H.264 关键帧 → 本机预览
  └─ 若已连仪表 → 转码后按 transport 发出 ───────────────────────► 仪表
```

关键点（改代码前务必知道）：

1. **入口 Activity**：`com.miui.carlink/com.miui.carlink.castfwk.usb.CarlifeAdbActivity`。
   名字里的 `Adb` 是历史命名，普通 `startActivity` 就能拉起，不需要 root／adb 客户端／系统签名。
2. **协议版本 4.1**：官方安卓版固定发 4.0，CarWith 走 4.1。
3. **开通道顺序**：CarWith 收到 HU 版本前不监听 VIDEO；必须先协商再开通道，否则卡 45 秒超时。
4. **MIUI 限制**：没给「后台弹出界面」权限时，`startActivity` 不报错但界面不出现，表现与端口未监听完全相同。

---

## 5. 已验证 / 未验证（请勿混淆）

**已验证（可复现）**
- 编译通过；58 项单元测试通过；lint 无 error。
- 产物包名/名称/版本正确，可与官方包共存（不同 applicationId）。
- `archive/patches/on-1.0.7/` 四个补丁可在原始 `android-v1.0.7` 上依次 `git am`，结果与分支代码一致。

**未验证（下一步的全部工作）**
- 小米手机上 CarWith 能否被成功拉起并开放端口。
- CarLife 4.1 握手在 CarWith 4.0.23-20261016 上是否被接受（版本号、HU 设备信息字段）。
- 出画、触控回传是否正常。
- 仪表投屏（Wi-Fi Direct + 各 transport）在小米机型上的表现。
- **本田 NWG150**：热点名已确认同族（`DIRECT-go-`），但 PXC 准入、媒体配置、逐帧拉取全部待实车。

> 上游文档里“Redmi K30 5G 已验证九号 4.3 寸”指的是**投屏侧**（BLE 配对 + 仪表），
> 那一轮的 CarLife 来源仍是 OPPO Car+，不能当作 CarWith 出画已验证。

---

## 6. 已知坑（按踩到概率排序）

| # | 症状 | 原因 | 处理 |
|---|---|---|---|
| 1 | 点「启动本机 CarLife」后一直「等待手机端监听超时」，CarWith 界面没出现 | MIUI 未允许「后台弹出界面」，入口被静默丢弃 | 设置 → 应用管理 → CarWithin 小米版 → 权限 → 后台弹出界面 → 允许 |
| 2 | 安装失败 `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | 装的是同包名的官方包 | 本项目包名不同，正常不会遇到；如遇，确认 APK 是不是官方包 |
| 3 | 构建报 `AccessDeniedException: ...\Temp\kotlin-compiler-*.alive` | 系统临时目录对子进程不可写 | 用 `.toolchain\build.cmd`（已把 TEMP/TMP 指到工作区） |
| 4 | 构建报 SDK 许可未接受 / `AndroidLocationsBuildService` | 环境变量缺失或自相矛盾 | 只用 `build.cmd`；不要同时设 `ANDROID_SDK_HOME` 和 `ANDROID_USER_HOME` |
| 5 | 构建莫名卡住、daemon 无输出 | 改了环境变量但复用了旧 daemon | `android\gradlew.bat --stop` 后重跑 |
| 6 | 两个 App 同时投屏，仪表无画面 | 抢同一个 UDP 5012 | 同一时间只运行一个 CarWithin |
| 7 | `git fetch` 报 `schannel: AcquireCredentialsHandle failed` | 本机 schannel TLS 不可用 | git 加 `-c http.sslBackend=openssl`；curl/Invoke-WebRequest 同样不可用，下载改用 Python（自带 OpenSSL） |
| 8 | 构建日志出现 `Observed package id 'platforms;android-37.0' in inconsistent location` | SDK 目录里有多余副本 | 删除 `.toolchain/android-sdk/platforms/android-37.0-*` 中非标准目录 |
| 9 | 扫描不到 `DIRECT-go-*` 仪表 | 仪表只开普通热点，不是 Wi-Fi Direct | 现阶段需手动在系统 Wi-Fi 连接；代码侧下一步补 `WifiNetworkSpecifier` |
| 10 | 连接日志看不到关键行 | 旧版本只保留 30 条 | 用 versionCode ≥ 6 的包：200 条 + 「复制全部日志」 |

---

## 7. 交接检查清单（换机器时照做）

- [ ] 复制整个工作区（含 `.toolchain/`，约 2.8 GB）；或只复制仓库后重跑 `.toolchain/bootstrap_*.py` 重建工具链
- [ ] `.toolchain\build.cmd` 能跑出 BUILD SUCCESSFUL
- [ ] `android\gradlew.bat --stop` 清干净旧 daemon
- [ ] 确认 `git branch --show-current` = `xiaomi/android-1.0.7`，`git status` 干净
- [ ] `git bundle verify archive\history\carwithin-history.bundle` 输出 `is okay`
- [ ] 装机：允许「附近设备」与「后台弹出界面」
- [ ] 应用内「设置 → 诊断与实验 → 车联入口诊断」能输出一行包含包名与版本号的日志

---

## 8. 下一步建议（按优先级）

1. **装机取一条基线日志**：点「启动本机 CarLife」→ 截图「连接日志」。
   - 若卡在「等待手机端监听超时」→ 先查坑 #1，再确认 CarWith 版本与入口 Activity 是否改名。
   - 若出现「已打开小米 CarWith」但无后续 → 用 `adb logcat -s CarWithin` 看 7240 是否连上。
2. **握手阶段失败**（连上 7240 但版本/挑战不通过）：
   - 试把版本从 4.1 改回 4.0，对比日志中的 `MD_VERSION` 返回值；
   - 若收到 `matchStatus=0/2`，说明版本被拒，需要按 CarWith 的期望调整。
3. **握手通过但无画面**：确认是否收到 `VIDEO_INIT_DONE`、`VIDEO_FRAME`（日志会打印视频帧计数）。
4. **出画后**：验证触控回传（坐标归一化 → 画布像素换算在 `ProjectionService.touch`）。
5. **仪表**：先把「动态测试图」投到仪表（不依赖 CarLife），确认仪表链路，再接 CarLife。
   - 本田 NWG150：仪表停在「手机互联」页 → 当前输出选「本田 NWG150（实验）」→ 扫描 → 连接 → 动态测试图。
   - 日志里应有 `本田身份：…` → `本田媒体配置：仪表要求 W×H` → 逐帧拉取。
6. **再往后**：九号 BLE 配对（需要蓝牙权限）、多机型回归。
7. 稳定后：更新 `README.md` 兼容性表、把 versionName 提到与上游对齐、考虑向上游提 PR。

---

## 9. 同步上游新版本

```powershell
git -c http.sslBackend=openssl fetch --tags origin
git log --oneline android-v1.0.7..<新标签> -- android/      # 看看改了哪些文件
git checkout -b xiaomi/<新版本> <新标签>
git cherry-pick xiaomi/android-1.0.7                       # 两个提交一起摘
# 或：git am archive\patches\0001-xiaomi-carwith-on-1.0.7.patch
.\gradlew.bat --stop; .toolchain\build.cmd
```

**冲突热点**（按经验排序）：
`MainActivity.kt`（页面结构与首页卡片）→ `build.gradle.kts`（versionCode/versionName）→
`AndroidManifest.xml`（queries/label）→ `AndroidUpdates.kt`（selfHosted 判断）→ `ProjectionService.kt`（一行 configure）。

移植后务必确认：① `CarLifeHost` 仍被 `ProjectionService` 调用；② 首页不再出现 `com.oplus.ocar` 硬编码；
③ `strings.xml` 里 `app_name_variant` 还在。

---

## 10. 出问题怎么自救

```powershell
# 应用日志（含协议握手与投屏统计）
adb logcat -s CarWithin CarWithinPreview

# 应用内：设置 → 诊断与实验 → 连接日志（保留最近 30 条）
#         设置 → 诊断与实验 → 车联入口诊断（包名/版本/入口是否可解析）
```

**回退到 1.0.0 版适配**：`git checkout xiaomi/android-1.0.0 && .toolchain\build.cmd`

**完全回到上游原版**：`git checkout android-v1.0.7`（丢弃本地分支不影响上游标签）

**从归档重建**：见 [archive/INDEX.md](archive/INDEX.md)（bundle 克隆 + 补丁重放）

---

## 11. 术语表

| 术语 | 含义 |
|---|---|
| HU / MD | Head Unit（车机）／Mobile Device（手机）。CarWithin 扮演 HU，手机上的车联组件扮演 MD |
| CarLife | 百度车联协议，本项目通过本机 7 个 TCP 端口通信 |
| Car+ | OPPO 的车联应用（`com.oplus.ocar`），官方验证过的宿主 |
| CarWith | 小米车联应用（`com.miui.carlink`），本项目新增支持 |
| CarLifeHost | 本项目新增的宿主识别层，决定入口、协议版本、开通道顺序 |
| transport | 仪表输出方式：`DIRECT`（UDP 5012）、`KCP`、`JPEG`、`TAILING_TCP`、`ZEEHO_TCP` |
| BLE 配对 | 九号车辆蓝牙配对，用于唤醒车辆导航（v1.0.7 新增） |
| 显示区域 | 按仪表型号裁剪画面边距的设置（v1.0.7 新增） |

---

## 12. 谁改了什么（责任边界）

- **上游（xmz28）**：CarLife 接收协议栈、各仪表协议、编码链路、iOS 全部功能。本项目未改动其协议实现，只增加了宿主适配分支。
- **本项目（本地分支）**：宿主识别与小米路径、独立包名、版本控制、构建工具链、归档与手册。
- 两者的分界就是 `archive/patches/` 里的补丁：补丁之外的都是上游代码。
