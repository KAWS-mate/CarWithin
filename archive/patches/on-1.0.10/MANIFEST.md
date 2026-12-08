# 补丁清单 · on-1.0.10

> 由 `archive/scripts/refresh-archive.ps1` 自动生成。编号与哈希来自 git，请勿手工改。

基线：`android-v1.0.10`　当前分支：`xiaomi/android-1.0.10`（每次刷新只随补丁内容变化，不写入临时 HEAD，便于重复运行）

| 序号 | 提交 | 说明 | 规模 |
|---|---|---|---|
| 0001 | `d4c51ee` | 小米 CarWith 的 CarLife 4.1 协商与延后开通道 | 4 files changed, 157 insertions(+), 22 deletions(-) |
| 0002 | `3d72bee` | 新增五羊本田 NWG150 7 寸预设与设备名匹配 | 3 files changed, 38 insertions(+), 1 deletion(-) |
| 0003 | `5117dd7` | 切到 1.0.10 基线的本地版：独立包名、四位版本号、更新检查屏蔽、兼容性表 | 37 files changed, 5117 insertions(+), 5 deletions(-) |
| 0004 | `205f960` | 省电修正：CarLife 默认帧率 60→30；唤醒锁只在投屏期间持有 | 3 files changed, 48 insertions(+), 3 deletions(-) |
| 0005 | `234740c` | 修复 CarWith 拉不起来：优先拉起 CarlifeAdbActivity | 2 files changed, 11 insertions(+), 4 deletions(-) |
| 0006 | `17727d6` | 新增复制日志：一键复制全部日志并附版本与机型 | 2 files changed, 20 insertions(+), 2 deletions(-) |
| 0007 | `cba2bdb` | 延后开通道：放弃一轮时旧读线程安静退出，不再误判会话断开 | 1 file changed, 51 insertions(+), 12 deletions(-) |
| 0008 | `de00357` | 补充延后开通道的异常路径回归测试 | 1 file changed, 147 insertions(+) |
| 0009 | `7593382` | 版本 1.0.10.21：同步延后开通道异常路径加固与回归测试 | 1 file changed, 2 insertions(+), 2 deletions(-) |

## 重放

```powershell
git checkout -b replay android-v1.0.10
git am archive/patches/on-1.0.10/0001-d4c51ee.patch
git am archive/patches/on-1.0.10/0002-3d72bee.patch
git am archive/patches/on-1.0.10/0003-5117dd7.patch
git am archive/patches/on-1.0.10/0004-205f960.patch
git am archive/patches/on-1.0.10/0005-234740c.patch
git am archive/patches/on-1.0.10/0006-17727d6.patch
git am archive/patches/on-1.0.10/0007-cba2bdb.patch
git am archive/patches/on-1.0.10/0008-de00357.patch
git am archive/patches/on-1.0.10/0009-7593382.patch
```

补丁只包含 `android/` 下的代码与配置；`archive/`、`HANDOVER.md`、`DEVELOPMENT.md` 通过 git 历史归档，不重放。

