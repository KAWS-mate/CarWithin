# 补丁清单 · on-main-2f17f4f

> 由 `archive/scripts/refresh-archive.ps1` 自动生成。编号与哈希来自 git，请勿手工改。

基线：`origin/main`　当前分支：`xiaomi/android-1.0.10`（每次刷新只随补丁内容变化，不写入临时 HEAD，便于重复运行）

| 序号 | 提交 | 说明 | 规模 |
|---|---|---|---|
| 0001 | `5f87ef3` | 切到 1.0.10 基线的本地版：独立包名、四位版本号、更新检查屏蔽、兼容性表 | 7 files changed, 161 insertions(+), 5 deletions(-) |
| 0002 | `794a13b` | 省电修正：CarLife 默认帧率 60→30；唤醒锁只在投屏期间持有 | 3 files changed, 48 insertions(+), 3 deletions(-) |
| 0003 | `9373b81` | 本地版 1.0.10.22：重建到上游 main，保留复制日志与私有配置 | 2 files changed, 20 insertions(+), 2 deletions(-) |
| 0004 | `346beaa` | test(android): 延后通道用例在端口被系统保留时跳过并修掉端口泄漏 | 1 file changed, 48 insertions(+), 3 deletions(-) |
| 0005 | `213004b` | fix(tools): 发版脚本改用当前分支与 merge-base 基线 | 1 file changed, 20 insertions(+), 6 deletions(-) |

## 重放

```powershell
git checkout -b replay origin/main
git am archive/patches/on-main-2f17f4f/0001-5f87ef3.patch
git am archive/patches/on-main-2f17f4f/0002-794a13b.patch
git am archive/patches/on-main-2f17f4f/0003-9373b81.patch
git am archive/patches/on-main-2f17f4f/0004-346beaa.patch
git am archive/patches/on-main-2f17f4f/0005-213004b.patch
```

补丁只包含 `android/` 下的代码与配置；`archive/`、`HANDOVER.md`、`DEVELOPMENT.md` 通过 git 历史归档，不重放。

