# 归档说明（INDEX）

本目录是**历史与说明的归档区**，与上游文档并存、互不覆盖。
目标：三年后拿到这个文件夹，仍能说清「有哪些版本、改过什么、为什么改、如何恢复」。

## 目录结构

```text
archive/
├─ INDEX.md                          ← 本文件：归档用法
├─ REFS.md                           分支/标签/提交对照表
├─ CHANGELOG.md                      版本变更史（iOS + Android + 本地）
├─ DECISIONS.md                      决策记录（ADR-001 ~ ADR-010）
├─ DOCS-INDEX.md                     全仓库文档地图
├─ ARTIFACTS.md                      构建产物、校验值、重建方法
├─ scripts/
│  └─ refresh-archive.ps1            刷新 bundle + 补丁 + MANIFEST
├─ history/
│  ├─ README.md                      如何重建历史 bundle
│  └─ carwithin-history.bundle       完整 git 历史（生成物，不纳入版本库）
└─ patches/
   ├─ README.md                      补丁序列说明
   ├─ on-1.0.0/                      小米适配第一版（历史保留）
   │  ├─ 0001-9722ee1.patch
   │  └─ MANIFEST.md
   └─ on-1.0.7/                      当前主线
      ├─ 0001-6dfa927.patch         小米 CarWith 适配
      ├─ 0002-c837e51.patch         versionCode 4
      ├─ 0003-d25e629.patch         本田 NWG150（PXC）
      ├─ 0004-d6513de.patch         诊断增强（日志 200 条）
      └─ MANIFEST.md
```

## 归档原则

| 归档 | 不归档 |
|---|---|
| 完整提交历史（bundle，生成物） | 构建中间产物（`android/app/build/`、`.gradle/`） |
| 本地改动补丁（可重放） | 工具链二进制（`.toolchain/`，可按 ARTIFACTS.md 重建） |
| 版本与决策文字说明 | APK／IPA 本体（只登记 SHA-256） |
| 文档索引 | 上游已有文档的副本（避免副本过期误导） |

> bundle 属于**生成物**：每次重建都会把上一版包含进去，提交进 git 会让仓库无限膨胀，
> 因此它被 `.git/info/exclude` 排除，只保留在磁盘上。重建命令见下一节。

## 一、恢复完整历史

`history/carwithin-history.bundle` 由 `git bundle create --all` 生成，含全部分支、标签与提交。

**生成 / 重新生成**（新拉一份仓库或想更新归档时）：

```powershell
cd <仓库根>
git bundle create archive/history/carwithin-history.bundle --all
git bundle verify archive/history/carwithin-history.bundle
```

**从归档恢复**：

```powershell
# 方式 A：克隆成一个新仓库（推荐）
git clone archive\history\carwithin-history.bundle CarWithin-restored
cd CarWithin-restored
git branch -a           # 应看到 xiaomi/android-1.0.0 / xiaomi/android-1.0.7 / 上游标签

# 方式 B：并入已有仓库
cd <已有仓库>
git remote add archive <绝对路径>\archive\history\carwithin-history.bundle
git fetch archive --tags
```

校验归档是否完好：

```powershell
git bundle verify archive\history\carwithin-history.bundle
# 期望输出包含：The bundle records a complete history.
#               carwithin-history.bundle is okay
```

> 注意：bundle 内的分支名不带 `refs/remotes/`，克隆后 `xiaomi/*` 会直接成为本地分支。

## 二、只看某个版本的文件（不切换工作区）

```powershell
git show android-v1.0.0:android/app/src/main/java/com/example/carwithin/MainActivity.kt | more
git ls-tree -r --name-only android-v1.0.7 -- android/     # 列出该版本的全部文件
git diff android-v1.0.0 android-v1.0.7 -- android/        # 两个版本之间的全部改动
```

## 三、重放本地改动

补丁来自 `git format-patch`，保留提交信息，可直接 `git am`。权威清单见
`patches/on-1.0.7/MANIFEST.md`（序号、哈希、标题、规模）：

```powershell
git checkout -b try-xiaomi android-v1.0.7
git am archive\patches\on-1.0.7\0001-6dfa927.patch
git am archive\patches\on-1.0.7\0002-c837e51.patch
git am archive\patches\on-1.0.7\0003-d25e629.patch
git am archive\patches\on-1.0.7\0004-d6513de.patch
```

只检查能否干净应用：

```powershell
git apply --check archive\patches\on-1.0.7\0001-6dfa927.patch
```

> 已验证：整套四个补丁可在原始 `android-v1.0.7` 上依次应用，结果与
> `xiaomi/android-1.0.7` 的代码差异一致（2026-12-02）。

## 四、补丁内容边界

补丁只含 `android/` 下的**代码与配置**改动，不含：

- `archive/`、`HANDOVER.md`、`DEVELOPMENT.md`（文档通过 git 历史归档）；
- 工具链与构建产物；
- 任何通信凭据。

当前 `on-1.0.7` 系列涵盖（截至 `d6513de`）：

```text
android/README.md
android/app/build.gradle.kts
android/app/src/main/AndroidManifest.xml
android/app/src/main/java/com/example/carwithin/AndroidUpdates.kt
android/app/src/main/java/com/example/carwithin/CarLifeHost.java          （新增）
android/app/src/main/java/com/example/carwithin/DeviceCatalog.java
android/app/src/main/java/com/example/carwithin/InstrumentOutput.kt
android/app/src/main/java/com/example/carwithin/MainActivity.kt
android/app/src/main/java/com/example/carwithin/MirrorSession.java
android/app/src/main/java/com/example/carwithin/ProjectionService.kt
android/app/src/main/java/com/example/carwithin/StreamProfile.java
android/app/src/main/java/com/example/carwithin/vendor/carlife/CarLifeLink.java
android/app/src/main/java/com/example/carwithin/TailingConnection.java
android/app/src/main/res/values/strings.xml
android/app/src/test/java/com/example/carwithin/ProfileTest.java
```

## 五、维护约定

- 新增决策 → 追加 `DECISIONS.md` 编号，不修改历史条目。
- 新增版本 → 在 `CHANGELOG.md` 对应小节追加，并更新 `REFS.md`。
- **发版用一条命令**（升版 → 构建 → 打包 → 刷新 bundle/补丁/MANIFEST → 打印归档文字）：

  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "一句话说明"
  ```

  然后按脚本打印的三段文字更新 `CHANGELOG.md`、`ARTIFACTS.md`、`REFS.md`，
  最后 `git add archive && git commit -m "归档：刷新补丁系列（NNNN）"`。
  完整发布流程见 `../HANDOVER.md` 第 3.1 节。
- 补充文档 → 同步登记到 `DOCS-INDEX.md`，避免“有文件但没人知道”。
