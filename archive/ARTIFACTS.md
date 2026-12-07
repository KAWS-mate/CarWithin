# 构建产物与校验（ARTIFACTS）

只登记**实际构建出来**的安装包，并记录工具链版本与校验值，便于日后确认「手上这个 APK 是哪来的」。

## 当前产物

| 项目 | 值 |
|---|---|
| 文件 | `CarWithin-1.0.10.20-xiaomi-honda.apk` |
| 位置 | `.toolchain/out/`（不入库，见下方「为什么不提交二进制」） |
| 大小 | 15.24 MB |
| SHA-256 | `5FAC32B5DCF7A8CC7065E091350C146151DD420534C87316DB255042014F3834` |
| 包名 | `com.xmz28.carwithin.xiaomi` |
| 应用名 | CarWithin 小米版 |
| versionName / versionCode | 1.0.10.20 / 20 |
| 构建类型 | debug（debug 签名，可直接侧载） |
| 构建日期 | 2026-12-02 |
| 源码 | 分支 `xiaomi/android-1.0.10`（基线 `android-v1.0.10`），含 CarWith 协议与本田 NWG150 |

校验命令：

```powershell
Get-FileHash .toolchain\out\CarWithin-1.0.7.16-xiaomi-honda.apk -Algorithm SHA256
& .toolchain\android-sdk\build-tools\36.0.0\aapt2.exe dump badging `
  .toolchain\out\CarWithin-1.0.7.16-xiaomi-honda.apk | Select-String '^package:|application-label:'
```

版本与哈希也可以让刷新脚本直接打印：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1
```

## 历史产物

| 产物 | 版本 | 状态 |
|---|---|---|
| `CarWithin-1.0.7.16-xiaomi-honda.apk`（当前） | 1.0.7.9（9） | 本田设备名按实车修正；版本号改为四位制 |
| `CarWithin-1.0.7-xiaomi-honda.apk`（vc8） | 1.0.7（8） | 修正 `NWG150-C885B9` 匹配；SHA-256 `DCCCCADE…` |
| `CarWithin-1.0.7-xiaomi-honda.apk`（vc7） | 1.0.7（7） | P2P 发现日志 + 未匹配列出 + 直连网关 |
| `CarWithin-1.0.7-xiaomi-honda.apk`（vc5/6） | 1.0.7（5/6） | 首版本田支持 / 诊断增强 |
| `CarWithin-1.0.7-xiaomi.apk` | 1.0.7（4） | 小米 CarWith 适配版，已被取代；未保留文件 |
| `CarWithin-1.0.1-xiaomi.apk` | 1.0.1（3） | 已被 1.0.7 取代，未保留文件；可由 `xiaomi/android-1.0.0` 分支重建 |
| 官方 `CarWithin-1.0.7` APK | 1.0.7（3） | 上游发布，包名 `com.xmz28.carwithin`，与本项目包共存 |

## 构建环境（重建所需）

| 组件 | 版本 | 位置 |
|---|---|---|
| JDK | Temurin 21.0.13.1+2 | `.toolchain/jdk21` |
| Gradle | 9.4.1 | `.toolchain/gradle-home`（wrapper 缓存） |
| AGP | 9.2.1 | 由 `gradle/libs.versions.toml` 指定 |
| Kotlin | 2.2.10 | 同上 |
| Compose BOM | 2026.02.01 | 同上 |
| Android SDK Platform | 37.0 | `.toolchain/android-sdk/platforms/android-37.0` |
| Build-Tools | 36.0.0（AGP 默认）、37.0.0 | `.toolchain/android-sdk/build-tools/` |
| platform-tools | 37.0.3 | `.toolchain/android-sdk/platform-tools` |

重建：

```powershell
.toolchain\build.cmd                       # testDebugUnitTest lintDebug assembleDebug
Copy-Item android\app\build\outputs\apk\debug\app-debug.apk .toolchain\out\CarWithin-1.0.7-xiaomi.apk
```

构建结果基线：56 项单元测试全部通过，lint `0 errors / 40 warnings`（警告均为存量风格项，如
`UnusedResources`、`UseTomlInstead`）。

## 为什么不把 APK 提交进仓库

- 二进制会永久占用仓库体积，且每次构建都产生新 blob；
- APK 不可逐字节复现（签名时间戳、压缩顺序），存哈希与构建参数比存文件更有意义；
- 归档里已保存**完整 git 历史**（`archive/history/*.bundle`），任何版本都能重新构建出来。

如需长期保存某个 APK，建议放外部存储并在此登记 SHA-256 与构建提交号。
