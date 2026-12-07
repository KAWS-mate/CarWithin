# 补丁序列（patches）

本目录保存本项目的**本地改动**，按基线版本分组。补丁只包含 `android/` 下的代码与配置；
`archive/`、`HANDOVER.md`、`DEVELOPMENT.md` 属于文档，通过 git 历史归档，不打补丁。

| 目录 | 基线 | 内容 |
|---|---|---|
| `on-1.0.0/` | `android-v1.0.0` | 小米 CarWith 适配的第一版（历史保留，不再更新） |
| `on-1.0.7/` | `android-v1.0.7` | 当前主线：小米适配 → versionCode → 本田 NWG150 → 诊断增强 |

每个目录里的 `MANIFEST.md` 是**权威清单**（序号、提交哈希、标题、规模、重放命令）。

- `on-1.0.7/MANIFEST.md` 由 `archive/scripts/refresh-archive.ps1` 自动生成，不要手改；
- `on-1.0.0/MANIFEST.md` 是历史冻结文件，脚本不会重写它。

文件名规则：`NNNN-<7 位提交哈希>.patch`，例如 `0003-d25e629.patch`。

## 重放

```powershell
git checkout -b replay android-v1.0.7
git am archive/patches/on-1.0.7/0001-6dfa927.patch
git am archive/patches/on-1.0.7/0002-c837e51.patch
git am archive/patches/on-1.0.7/0003-d25e629.patch
git am archive/patches/on-1.0.7/0004-d6513de.patch
```

只检查能否干净应用：

```powershell
git apply --check archive/patches/on-1.0.7/0001-6dfa927.patch
```

## 已验证

- `on-1.0.7/` 整套四个补丁可在原始 `android-v1.0.7` 上依次 `git am`，结果与
  `xiaomi/android-1.0.7` 的代码差异一致（15 个文件、+550/−62 行，2026-12-02 验证）。
- 重放后需自行确认 `CarLifeHost.java` 存在、`applicationId` 为
  `com.xmz28.carwithin.xiaomi`、`versionCode` 为预期值。

## 何时重新生成

发版前、或同步上游新版本后：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1 -Base android-v1.0.7
```
