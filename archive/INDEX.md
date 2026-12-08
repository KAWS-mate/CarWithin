# 归档说明（INDEX）

本目录是**历史与说明的归档区**，与上游文档并存、互不覆盖。
目标：三年后拿到这个文件夹，仍能说清「有哪些版本、改过什么、为什么改、如何恢复」。

## 目录结构

```text
archive/
├─ INDEX.md                          ← 本文件：归档用法
├─ REFS.md                           分支/标签/提交对照表
├─ CHANGELOG.md                      版本变更史（iOS + Android + 本地）
├─ DECISIONS.md                      决策记录（ADR-001 ~ ADR-013）
├─ DOCS-INDEX.md                     全仓库文档地图
├─ ARTIFACTS.md                      构建产物、校验值、重建方法
├─ scripts/
│  └─ refresh-archive.ps1            刷新 bundle + 补丁 + MANIFEST
├─ history/
│  ├─ README.md                      如何重建历史 bundle
│  └─ carwithin-history.bundle       完整 git 历史（生成物，不纳入版本库）
└─ patches/
   ├─ README.md                      补丁序列说明
   ├─ on-main-2f17f4f/               **当前主线**（基线 origin/main，5 个补丁）
   │  ├─ 0001-5f87ef3.patch          独立包名 / 四位版本号 / 更新屏蔽
   │  ├─ 0002-794a13b.patch          省电：30 FPS + 按需持锁
   │  ├─ 0003-9373b81.patch          复制日志与私有配置
   │  ├─ 0004-346beaa.patch          延后通道用例的端口保留兜底
│  ├─ 0005-213004b.patch          发版脚本按 merge-base 取基线
   │  └─ MANIFEST.md
   ├─ on-1.0.7/                      1.0.7 时代（15 个补丁，基线 android-v1.0.7）
   │  ├─ 0001-6dfa927.patch … 0015-fed66e1.patch
   │  └─ MANIFEST.md
   └─ on-1.0.0/                      最早的小米适配（历史保留）
      ├─ 0001-9722ee1.patch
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

补丁来自 `git format-patch`，保留提交信息，可直接 `git am`。权威清单见各目录的
`MANIFEST.md`（序号、哈希、标题、规模）：

```powershell
# 当前主线：重建「上游 main + 本地私有改动」（5 个补丁）
git checkout -b try-local origin/main
git am archive\patches\on-main-2f17f4f\0001-5f87ef3.patch
git am archive\patches\on-main-2f17f4f\0002-794a13b.patch
git am archive\patches\on-main-2f17f4f\0003-9373b81.patch
git am archive\patches\on-main-2f17f4f\0004-346beaa.patch

# 历史线：1.0.7 时代的完整本地版（15 个补丁）
git checkout -b try-107 android-v1.0.7
Get-ChildItem archive\patches\on-1.0.7\*.patch | Sort-Object Name | ForEach-Object { git am $_ }
```

只检查能否干净应用：

```powershell
git apply --check archive\patches\on-main-2f17f4f\0001-5f87ef3.patch
```

> 注意：`on-main-2f17f4f` 系列建立在**上游已合并 #232（CarWith 4.1 与延后开通道）与 #239（NWG150）**
> 之后，所以补丁里看不到宿主适配与本田协议的代码——它们已经在上游 `main` 里了。
> 想复现 1.0.7 时代那份「自己带全部改动」的代码，用 `on-1.0.7` 系列。

## 四、补丁内容边界

补丁只含 `android/` 下的**代码与配置**改动，不含：

- `archive/`、`HANDOVER.md`、`DEVELOPMENT.md`（文档通过 git 历史归档）；
- 工具链与构建产物；
- 任何通信凭据。

当前 `on-main-2f17f4f` 系列涵盖（5 个补丁，基线 `origin/main 2f17f4f`）：

```text
android/README.md                                     （兼容性表加一行：小米 CarWith）
android/app/build.gradle.kts                          （applicationId / versionCode / versionName / OFFICIAL_APPLICATION_ID）
android/app/src/main/AndroidManifest.xml              （应用名用 app_name_variant）
android/app/src/main/res/values/strings.xml           （app_name_variant）
android/app/src/main/java/com/example/carwithin/AndroidUpdates.kt        （selfHosted 判断）
android/app/src/main/java/com/example/carwithin/ProjectionService.kt     （DEFAULT_CARLIFE_FPS 30 + 按需持锁）
android/app/src/main/java/com/example/carwithin/MainActivity.kt          （「复制日志」按钮）
android/app/src/test/java/com/example/carwithin/CarLifeDeferredChannelTest.kt （端口保留兜底 + 防泄漏，0004）
android/tools/release.ps1 / bump-version.ps1          （新增，发版与版本号工具）
```

`on-1.0.7` 系列（15 个补丁）另含当时尚未回流上游的宿主适配与本田协议：
`LocalCarLifeHost`（当时是 `CarLifeHost.java`）、`CarLifeLink`、`InstrumentOutput.kt`、
`StreamProfile.java`、`MirrorSession.java`、`TailingConnection.java`、`DeviceCatalog.java`、
`ProfileTest.java`。这些现在都由上游 `main` 提供。

## 五、维护约定

- 新增决策 → 追加 `DECISIONS.md` 编号，不修改历史条目。
- 新增版本 → 在 `CHANGELOG.md` 对应小节追加，并更新 `REFS.md`。
- **发版分两步**（脚本不再自己跑 Gradle，避免 daemon 占住 PowerShell 管道）：

  ```powershell
  cmd /c ".toolchain\build.cmd"                                                # 构建 + 单测 + lint
  powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "一句话说明"
  ```

  构建失败需要重打包时给 `release.ps1` 加 `-SkipBump`（不升版本号）。脚本会把补丁刷新到
  `archive/patches/on-main-<origin/main 的短哈希>/`，换基线时用 `-Base` / `-Label`。

  然后按脚本打印的三段文字更新 `CHANGELOG.md`、`ARTIFACTS.md`、`REFS.md`，
  最后 `git add archive && git commit -m "归档：刷新补丁系列（NNNN）"`。
  完整发布流程见 `../HANDOVER.md` 第 4.3 节。
- 补充文档 → 同步登记到 `DOCS-INDEX.md`，避免“有文件但没人知道”。
