# 历史归档目录

`carwithin-history.bundle` 是**生成物**，不纳入版本库——它每重新生成一次都会把上一版包含进去，
提交进 git 会让仓库体积不断膨胀。正确的做法是随时用命令重建。

## 重建当前完整历史

```powershell
cd <仓库根>
git bundle create archive/history/carwithin-history.bundle --all
git bundle verify archive/history/carwithin-history.bundle
# 期望：The bundle records a complete history. / ... is okay
```

## 为什么仍然值得保留这个文件

- **离线恢复**：仓库目录被误删、只剩这个文件时，`git clone` 它即可拿回全部分支与标签。
- **归档交接**：把整个工作区打成压缩包给别人时，对方不需要能访问 GitHub。
- **可校验**：`git bundle verify` 能确认归档没有损坏。

## 恢复方式

```powershell
git clone archive\history\carwithin-history.bundle CarWithin-restored
```

详见 [../INDEX.md](../INDEX.md) 第一节。

## 快照记录

| 生成时间 | 包含 | 备注 |
|---|---|---|
| 2026-12-02（初次） | 全部分支与标签（`v0.2` … `v1.0.7`、`android-v1.0.0`、`android-v1.0.7`、`xiaomi/*`） | 约 2.9 MB |
| 2026-12-02（本田 + 诊断增强后） | 同上，追加 `d25e629` 本田 NWG150、`d6513de` 诊断增强 | 约 2.9 MB，脚本生成 |
