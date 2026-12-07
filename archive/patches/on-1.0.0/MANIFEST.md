# 补丁清单 · on-1.0.0（已冻结）

> 这一版是最初在 `android-v1.0.0` 上做的小米适配，**不再更新**，仅作历史对照。
> 现行主线见 [`../on-1.0.7/MANIFEST.md`](../on-1.0.7/MANIFEST.md)。

基线：`android-v1.0.0`（`456ee54`，2026-11-27）

| 序号 | 提交 | 说明 | 规模 |
|---|---|---|---|
| 0001 | `9722ee1` | 适配小米 CarWith：入口识别、CarLife 4.1 协商、独立安装包 | 9 files changed, 379 insertions(+), 36 deletions(-) |

## 重放

```powershell
git checkout -b replay-100 android-v1.0.0
git am archive/patches/on-1.0.0/0001-9722ee1.patch
```

产物对应 `CarWithin-1.0.1-xiaomi.apk`（versionName 1.0.1 / versionCode 3），已被 1.0.7 版取代。
