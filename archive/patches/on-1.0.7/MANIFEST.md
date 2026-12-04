# 补丁清单 · on-1.0.7

> 由 `archive/scripts/refresh-archive.ps1` 自动生成。编号与哈希来自 git，请勿手工改。

基线：`android-v1.0.7`　当前分支：`xiaomi/android-1.0.7`（每次刷新只随补丁内容变化，不写入临时 HEAD，便于重复运行）

| 序号 | 提交 | 说明 | 规模 |
|---|---|---|---|
| 0001 | `6dfa927` | 适配小米 CarWith：入口识别、CarLife 4.1 协商、独立安装包 | 9 files changed, 379 insertions(+), 36 deletions(-) |
| 0002 | `c837e51` | 独立安装版改用 versionCode 4，避免与已装的 1.0.1 同号 | 1 file changed, 3 insertions(+), 1 deletion(-) |
| 0003 | `d25e629` | 新增本田 NWG150（亿连 PXC）实验支持：HONDA_TCP 传输、仪表自适应画布、SWITCH_FRONT 补发 | 11 files changed, 191 insertions(+), 33 deletions(-) |
| 0004 | `d6513de` | 诊断增强：连接日志 200 条 + 时间戳 + 一键复制 | 5 files changed, 19 insertions(+), 5 deletions(-) |
| 0005 | `7822d40` | 仪表发现排查：记录 P2P 发现结果、列出未匹配设备、新增直连 Wi-Fi 网关 | 6 files changed, 76 insertions(+), 12 deletions(-) |
| 0006 | `fa587ad` | 本田设备名按实车修正：NWG150-C885B9 无 DIRECT-go- 前缀 | 5 files changed, 24 insertions(+), 8 deletions(-) |
| 0007 | `8c4e51e` | 版本号改为四位制：versionName 追加与 versionCode 同值的第四位（1.0.7.9），新增 bump-version 脚本 | 6 files changed, 84 insertions(+), 11 deletions(-) |
| 0008 | `783401e` | P2P 组网诊断增强：连接参数与原因码、设备状态、超时引导直连；版本 1.0.7.10 | 5 files changed, 44 insertions(+), 13 deletions(-) |
| 0009 | `816398a` | 本田改用凭据加入 P2P：SSID+密码，失败回退 WPS；新增仪表热点设置；版本 1.0.7.11 | 6 files changed, 116 insertions(+), 16 deletions(-) |
| 0010 | `afa8210` | 本田出画修正：按协商画布铺满、暂停拉流不断会话；品牌日志文案；版本 1.0.7.12 | 5 files changed, 56 insertions(+), 28 deletions(-) |
| 0011 | `08534dd` | CarLife 画布对齐仪表：本田请求 1024×608，预设同步；版本 1.0.7.13 | 6 files changed, 30 insertions(+), 18 deletions(-) |
| 0012 | `0abfe79` | 流程固化：新增 release.ps1 一键发版，归档与文档列为每次必做项 | 5 files changed, 131 insertions(+), 4 deletions(-) |
| 0013 | `3c68ccb` | 控制通道静默不再判死会话；本田改为拉伸铺满 1024×608；版本 1.0.7.14 | 5 files changed, 25 insertions(+), 11 deletions(-) |
| 0014 | `175424a` | 吸收 carone 经验：本田声明 DISABLE_RESOLUTION_OPTION、补齐 0x18027 渠道信息；版本 1.0.7.15 | 3 files changed, 56 insertions(+), 39 deletions(-) |
| 0015 | `fed66e1` | 锁屏保持 CPU 与 Wi-Fi：WAKE_LOCK + 高性能 Wi-Fi Lock；版本 1.0.7.16 | 3 files changed, 47 insertions(+), 2 deletions(-) |

## 重放

```powershell
git checkout -b replay android-v1.0.7
git am archive/patches/on-1.0.7/0001-6dfa927.patch
git am archive/patches/on-1.0.7/0002-c837e51.patch
git am archive/patches/on-1.0.7/0003-d25e629.patch
git am archive/patches/on-1.0.7/0004-d6513de.patch
git am archive/patches/on-1.0.7/0005-7822d40.patch
git am archive/patches/on-1.0.7/0006-fa587ad.patch
git am archive/patches/on-1.0.7/0007-8c4e51e.patch
git am archive/patches/on-1.0.7/0008-783401e.patch
git am archive/patches/on-1.0.7/0009-816398a.patch
git am archive/patches/on-1.0.7/0010-afa8210.patch
git am archive/patches/on-1.0.7/0011-08534dd.patch
git am archive/patches/on-1.0.7/0012-0abfe79.patch
git am archive/patches/on-1.0.7/0013-3c68ccb.patch
git am archive/patches/on-1.0.7/0014-175424a.patch
git am archive/patches/on-1.0.7/0015-fed66e1.patch
```

补丁只包含 `android/` 下的代码与配置；`archive/`、`HANDOVER.md`、`DEVELOPMENT.md` 通过 git 历史归档，不重放。

