# 补丁序列（patches）

本目录保存本项目的**本地改动**，按基线版本分组。补丁只包含 `android/` 下的代码与配置；
`archive/`、`HANDOVER.md`、`DEVELOPMENT.md` 属于文档，通过 git 历史归档，不打补丁。

| 目录 | 基线 | 补丁数 | 内容 |
|---|---|---|---|
| `on-main-2f17f4f/` | `origin/main 2f17f4f` | 5 | **当前主线**：独立包名/四位版本号/更新屏蔽 → 省电（30 FPS + 按需持锁）→ 复制日志 → 延后通道用例的端口保留兜底 |
| `on-1.0.7/` | `android-v1.0.7` | 15 | 1.0.7 时代：小米适配 → 本田 NWG150 → 诊断增强 → 锁屏保活（历史保留） |
| `on-1.0.0/` | `android-v1.0.0` | 1 | 最早的 1.0.0 版小米适配（历史保留，不再更新） |

每个目录里的 `MANIFEST.md` 是**权威清单**（序号、提交哈希、标题、规模、重放命令），由
`archive/scripts/refresh-archive.ps1` 自动生成，不要手改。

> `on-main-2f17f4f` 的补丁建立在「上游已合并 #232（CarWith 4.1 协商与延后开通道）与 #239（NWG150 预设）」
> 之上，因此**不含**宿主适配与本田协议的改动——那些已经在 `main` 里了。

文件名规则：`NNNN-<7 位提交哈希>.patch`，例如 `0003-9373b81.patch`。

## 重放

```powershell
# 当前主线：从上游 main 重建本地版
git checkout -b replay origin/main
git am archive/patches/on-main-2f17f4f/0001-5f87ef3.patch
git am archive/patches/on-main-2f17f4f/0002-794a13b.patch
git am archive/patches/on-main-2f17f4f/0003-9373b81.patch
git am archive/patches/on-main-2f17f4f/0004-346beaa.patch
git am archive/patches/on-main-2f17f4f/0005-213004b.patch
```

```powershell
# 历史线：1.0.7 时代的完整本地版
git checkout -b replay-107 android-v1.0.7
Get-ChildItem archive/patches/on-1.0.7/*.patch | Sort-Object Name | ForEach-Object { git am $_ }
```

只检查能否干净应用：

```powershell
git apply --check archive/patches/on-main-2f17f4f/0001-5f87ef3.patch
```

## 已验证

- `on-main-2f17f4f/`：五个补丁可在原始 `origin/main` 上依次 `git am`，重放后 `android/` 与
  `xiaomi/android-1.0.10` **完全一致**（2026-12-08 用临时 worktree 实测：`git diff` 无输出）。
- `on-1.0.7/`：十五个补丁可在原始 `android-v1.0.7` 上依次应用（2026-12-02/03 分批验证）。
- 重放后需自行确认：`LocalCarLifeHost.kt` 存在、`applicationId` 为 `com.xmz28.carwithin.xiaomi`、
  `versionCode`/`versionName` 与 `archive/REFS.md` 的对照表一致。

## 何时重新生成

发版前、或同步上游新版本后（`-Base` 指定基线标签/提交，`-Label` 指定输出目录名）：

```powershell
# 当前基线
powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1 -Base origin/main -Label on-main-<短哈希>

# 1.0.7 历史线（仅在需要补历史补丁时）
powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1 -Base android-v1.0.7 -Label on-1.0.7
```

脚本同时刷新 `archive/history/carwithin-history.bundle`，跑完用 `git bundle verify` 确认。
