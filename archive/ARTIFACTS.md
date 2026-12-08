# 构建产物与校验（ARTIFACTS）

只登记**实际构建出来**的安装包，记录工具链版本与校验值，便于日后确认「手上这个 APK 是哪来的」。

## 当前产物

| 项目 | 值 |
|---|---|
| 文件 | `CarWithin-1.0.10.22-xiaomi-honda.apk` |
| 位置 | `.toolchain/out/`（不入库，见下方「为什么不提交二进制」）；线上副本见 Release |
| 大小 | 16,057,135 字节（15.31 MiB） |
| SHA-256 | `6C97161142938993A55A85FDD1169EF8C827FEA2EA2DBEC9BB75AF0F7D26F3AB` |
| 包名 | `com.xmz28.carwithin.xiaomi` |
| 应用名 | CarWithin 小米版 |
| versionName / versionCode | 1.0.10.22 / 22 |
| 构建类型 | debug（debug 签名，可直接侧载） |
| 构建日期 | 2026-12-08 |
| 源码 | 分支 `xiaomi/android-1.0.10`（基线 `origin/main 2f17f4f`） |
| 线上地址 | <https://github.com/KAWS-mate/CarWithin/releases/tag/xiaomi-1.0.10.22> |

校验命令：

```powershell
Get-FileHash .toolchain\out\CarWithin-1.0.10.22-xiaomi-honda.apk -Algorithm SHA256
& .toolchain\android-sdk\build-tools\36.0.0\aapt2.exe dump badging `
  .toolchain\out\CarWithin-1.0.10.22-xiaomi-honda.apk | Select-String '^package:|application-label:'
```

期望：`package: name='com.xmz28.carwithin.xiaomi' versionCode='22' versionName='1.0.10.22'`、
`application-label:'CarWithin 小米版'`。

## 历史产物

| 产物 | 版本（code） | 状态 / 要点 |
|---|---|---|
| `CarWithin-1.0.10.22-xiaomi-honda.apk` | 1.0.10.22（22） | 当前。重建到上游 `main`（含 #232/#239），30 FPS 默认、按需持锁、复制日志 |
| `CarWithin-1.0.7.16-xiaomi-honda.apk` | 1.0.7.16（16） | 最后一次在真机验证过的小米 + 本田版本；锁屏保活 |
| `CarWithin-1.0.7-xiaomi-honda.apk`（vc8 及更早） | 1.0.7（5–8） | 本田首版到设备名修正，未保留文件 |
| `CarWithin-1.0.7-xiaomi.apk` | 1.0.7（4） | 小米适配首版，未保留文件 |
| `CarWithin-1.0.1-xiaomi.apk` | 1.0.1（3） | 最早的小米适配，可由 `xiaomi/android-1.0.0` 重建 |
| 官方 `CarWithin` APK | 随上游 | 包名 `com.xmz28.carwithin`，与本项目包共存 |

> 二进制不入库：需要旧版本时按下方「重建」用对应提交重新构建，或从 Release 取。
> 各版本的提交号见 [REFS.md](REFS.md)，行为差异见 [CHANGELOG.md](CHANGELOG.md)。

## 构建环境（重建所需）

| 组件 | 版本 | 位置 |
|---|---|---|
| JDK | Temurin 21.0.13.1+2 | `.toolchain/jdk21` |
| Gradle | 9.4.1（wrapper） | `.toolchain/gradle-home` |
| AGP | 9.2.1 | `android/gradle/libs.versions.toml` |
| Kotlin | 2.2.10 | 同上 |
| Compose BOM | 2026.02.01 | 同上 |
| Android SDK Platform | 37.0（compileSdk 37 / minSdk 26） | `.toolchain/android-sdk/platforms/android-37.0` |
| Build-Tools | 36.0.0（AGP 默认）、37.0.0 | `.toolchain/android-sdk/build-tools/` |
| platform-tools | 37.0.3 | `.toolchain/android-sdk/platform-tools` |

重建：

```powershell
cmd /c ".toolchain\build.cmd"          # testDebugUnitTest + lintDebug + assembleDebug
Copy-Item android\app\build\outputs\apk\debug\app-debug.apk .toolchain\out\CarWithin-<版本>-xiaomi-honda.apk
```

构建结果基线（2026-12-08）：**108 项单测，0 失败**（本机 5 条延后通道用例因系统保留端口跳过，
见交接手册 §8 #14）、lint **0 error / 73 warning / 3 hint**（警告均为上游存量风格项）。

## 为什么不把 APK 提交进仓库

- 二进制会永久占用仓库体积，且每次构建都产生新 blob；
- APK 不可逐字节复现（签名时间戳、压缩顺序），存哈希与构建参数比存文件更有意义；
- 归档里已有**完整 git 历史**（`archive/history/*.bundle`）与 Release 附件，任何版本都能重新构建或直接下载。

如需长期保存某个 APK，建议放外部存储/Release，并在此登记 SHA-256 与构建提交号。
