# 文档索引（DOCS-INDEX）

全仓库的文档地图。分三块：**本地手册**（本项目新增）、**上游文档**（随版本更新）、**归档**。
「什么时候读」一栏是给接手人的建议路径。

## 1. 本地手册（本项目新增，同步上游时不会冲突）

| 文档 | 内容 | 什么时候读 |
|---|---|---|
| [../HANDOVER.md](../HANDOVER.md) | 交接手册：现状、验证矩阵、环境、坑、上机复测清单、下一步 | **第一份**，接手当天 |
| [../DEVELOPMENT.md](../DEVELOPMENT.md) | 开发手册：架构、协议、宿主层、改动 recipe | 动手改代码前 |
| [INDEX.md](INDEX.md) | 归档索引与恢复方法 | 需要找回历史版本时 |
| [REFS.md](REFS.md) | 分支/标签/提交对照、上游 PR 结果、公开镜像 | 需要定位版本时 |
| [CHANGELOG.md](CHANGELOG.md) | 版本变更史 | 想知道某功能哪版来的 |
| [DECISIONS.md](DECISIONS.md) | 决策记录（ADR-001 ~ ADR-013） | 想改已有设计前，先看为什么这样定 |
| [ARTIFACTS.md](ARTIFACTS.md) | 构建产物、SHA-256、工具链版本 | 校验手上的 APK 时 |
| [patches/README.md](patches/README.md) | 补丁序列说明与重放命令 | 想在新基线上重放本地改动时 |
| [scripts/refresh-archive.ps1](scripts/refresh-archive.ps1) | 一键刷新 bundle + 补丁 + MANIFEST | 发版前 |
| [../android/tools/bump-version.ps1](../android/tools/bump-version.ps1) | 版本号递增（versionCode +1，versionName 追加第四位） | 每次出包前 |
| [../android/tools/release.ps1](../android/tools/release.ps1) | 发版助手：升版 → 打包 → 刷新归档 → 打印归档文字（构建要先单独跑；`-SkipBump` 不升版本） | 每次发版 |

## 2. 上游文档：iOS 侧（仓库根目录）

| 文档 | 内容 |
|---|---|
| `README.md` / `README.zh-CN.md` | 中文使用说明，含当前版本更新要点 |
| `README.en.md` | 英文使用说明 |
| `SOURCE-BUILD.md` | iOS 源码构建与签名 |
| `HTTPS-SETUP.md` | 浏览器接收页的 HTTPS 证书配置 |
| `UPDATE-PROTOCOL.md` | 应用内更新清单（`update.json`）协议 |
| `THIRD_PARTY_NOTICES.txt` | iOS 侧第三方代码声明 |
| `LICENSE` | AGPL-3.0 全文 |

## 3. 上游文档：Android 侧（`android/`）

| 文档 | 内容 |
|---|---|
| `android/README.md` | **安卓主文档**：安装、使用、兼容性表、从源码构建 |
| `android/README.en.md` | 英文版 |
| `android/THIRD_PARTY_NOTICES.md` | CarNine／KCP／Ninebot Pro 等来源声明 |
| `android/九号4.3寸实车验证.md` | v1.0.7 九号 4.3 寸在 Redmi K30 5G 上的实车记录（含前两轮故障与修正） |
| `android/界面对齐.md` | 界面布局对齐约定 |
| `android/app/src/main/assets/licenses/` | CarNine、KCP 许可原文 |

## 4. 上游文档：仪表与 BMS 适配（`docs/`）

| 文档 | 内容 |
|---|---|
| `docs/车型适配整合.md` | **仪表适配总表**：已接入车型、来源 PR、验证状态 |
| `docs/摩托车协议适配调研-20261126.md` | 协议族调研与实施判断 |
| `docs/凯越仪表实验测试.md` | 凯越（625X 等）投屏实验记录 |
| `docs/首驱仪表适配-20261127.md` | 首驱 480×208 适配 |
| `docs/ns125la-adaptation.md` | 本田 NS125LA 适配（v1.0.7 新增） |
| `docs/zeeho-seplus-experimental.md`、`docs/zeeho-ae4i-proplus.md`、`docs/zeeho-bms-display.md` | 极核各型号适配与 BMS 显示 |
| `docs/ant-bms-display.md`、`docs/ant-bms-records.md`、`docs/yanyang-bms-experimental.md`、`docs/ninebot-bms-display.md`、`docs/multibrand-bms.md` | 各品牌电池数据接入 |
| `docs/shouqu-source-evidence.json` | 首驱协议来源证据 |
| `docs/contribution-integration-20261127.md` | 贡献整合与署名说明 |
| `docs/localization/en/` | 英文本地化翻译准备稿（`translations.tsv` 可直接编辑） |
| `docs/images/`、`docs/support/` | README 配图与赞赏码 |

## 5. 代码内的“活文档”

- 协议细节首选读源码里的注释，它们比文档更新得更及时：
  - `vendor/carlife/CarLifeLink.java` 顶部注释：CarLife 七通道、握手要点、延后开通道与代际守卫。
  - `LocalCarLifeHost.kt`：四个宿主的入口与协议 trait。
  - `Kcp.java` 顶部注释：ikcp 移植范围与线上格式。
  - `NinebotProtocol` / `NinebotJpegProtocol`：报文头逐字节说明。
  - `TailingConnection.java`：台铃／极核／本田 PXC 会话流程。
  - `NinebotVehicleBle.kt`：BLE 配对、MTU 协商与写入策略。
- `android/app/src/test/` 下的 **20 个测试类、108 项**本身就是协议的可执行说明，改动前后都应保持通过。
  其中 `CarLifeDeferredChannelTest` 占用真实端口，Windows 上可能因系统保留端口被跳过（交接手册 §8 #14）。
