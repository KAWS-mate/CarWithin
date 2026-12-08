<#
    Rebuild the archival artefacts for this fork.

    What it does
      1. rebuilds archive/history/carwithin-history.bundle (all refs) and verifies it
      2. rebuilds the patch series under archive/patches/on-<base>/ with hash-based names
      3. regenerates that folder's MANIFEST.md
      4. prints the facts you must copy into REFS.md / ARTIFACTS.md by hand

    Usage (the file is unsigned, so bypass the execution policy):
      powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1
      powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1 -Base android-v1.0.7

    Notes
      - Only commits that touch android/ become patches; documentation commits are archived
        through git history and the manuals themselves, not replayed as patches.
      - Run it before tagging a release so the bundle and patches match the published tree.
#>
[CmdletBinding()]
param(
    [string]$Base = 'android-v1.0.7',
    # 补丁目录名；默认由基线推导（android-v1.0.10 -> 1.0.10）。上游 main 作基线时用它取名。
    [string]$Label = ''
)

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

function Step($text) { Write-Host ''; Write-Host "== $text" -ForegroundColor Cyan }
function Info($text) { Write-Host "   $text" }

Step 'Repository'
$branch = (git rev-parse --abbrev-ref HEAD).Trim()
$head = (git rev-parse --short HEAD).Trim()
Info "branch=$branch head=$head base=$Base"
if (-not (git rev-parse --verify --quiet $Base)) { throw "base ref not found: $Base" }

Step 'History bundle'
git bundle create archive/history/carwithin-history.bundle --all | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'git bundle create failed' }
# git writes the verification report to stderr, so capture both streams as text.
$verify = (& git bundle verify archive/history/carwithin-history.bundle 2>&1 | Out-String)
if ($LASTEXITCODE -ne 0 -or $verify -notmatch 'is okay') { throw "bundle verification failed`n$verify" }
$size = [math]::Round((Get-Item archive/history/carwithin-history.bundle).Length / 1MB, 2)
Info "archive/history/carwithin-history.bundle  $size MB  verified"

Step "Patch series on $Base"
$version = if ($Label) { $Label } else { $Base -replace '^android-v', '' }
$dir = "archive/patches/on-$version"
if (Test-Path $dir) { Remove-Item "$dir/*.patch" -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force $dir | Out-Null
git format-patch --quiet -o $dir "$Base..HEAD" -- android/ | Out-Null

$rows = @()
Get-ChildItem $dir -Filter *.patch | Sort-Object Name | ForEach-Object {
    $sha = (Select-String -Path $_.FullName -Pattern '^From ([0-9a-f]{40}) ' |
        Select-Object -First 1).Matches[0].Groups[1].Value
    $index = [int]$_.Name.Substring(0, 4)
    $short = $sha.Substring(0, 7)
    $target = '{0:d4}-{1}.patch' -f $index, $short
    Rename-Item $_.FullName $target -Force
    $subject = (git log -1 --format='%s' $sha).Trim()
    # 规模只统计 android/：补丁本身只含 android/ 下的改动，整提交的 --stat 会把文档也算进去。
    $stat = (git show --stat --format='' $sha -- android/ | Select-Object -Last 1).Trim()
    $rows += [pscustomobject]@{ Index = $index; Short = $short; Sha = $sha; Subject = $subject; Stat = $stat }
}

if ($rows.Count -eq 0) { Info 'no android/ commits after the base - nothing to replay' }

$lines = @()
$lines += "# 补丁清单 · on-$version"
$lines += ''
$lines += '> 由 `archive/scripts/refresh-archive.ps1` 自动生成。编号与哈希来自 git，请勿手工改。'
$lines += ''
$lines += "基线：``$Base``　当前分支：``$branch``（每次刷新只随补丁内容变化，不写入临时 HEAD，便于重复运行）"
$lines += ''
$lines += '| 序号 | 提交 | 说明 | 规模 |'
$lines += '|---|---|---|---|'
foreach ($r in $rows) {
    $lines += ('| {0:d4} | `{1}` | {2} | {3} |' -f $r.Index, $r.Short, $r.Subject, $r.Stat)
}
$lines += ''
$lines += '## 重放'
$lines += ''
$lines += '```powershell'
$lines += "git checkout -b replay $Base"
foreach ($r in $rows) { $lines += "git am archive/patches/on-$version/{0:d4}-{1}.patch" -f $r.Index, $r.Short }
$lines += '```'
$lines += ''
$lines += '补丁只包含 `android/` 下的代码与配置；`archive/`、`HANDOVER.md`、`DEVELOPMENT.md` 通过 git 历史归档，不重放。'
$lines += ''
Set-Content -Path (Join-Path $dir 'MANIFEST.md') -Value $lines -Encoding UTF8

foreach ($r in $rows) { Info ('{0:d4}  {1}  {2}' -f $r.Index, $r.Short, $r.Subject) }
Info "manifest: $dir/MANIFEST.md"

Step 'Facts for REFS.md / ARTIFACTS.md (update by hand)'
$gradle = 'android/app/build.gradle.kts'
if (Test-Path $gradle) {
    $vc = (Select-String -Path $gradle -Pattern '^\s*versionCode\s*=\s*(\d+)').Matches[0].Groups[1].Value
    $vn = (Select-String -Path $gradle -Pattern '^\s*versionName\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value
    Info "versionName=$vn versionCode=$vc"
}
$apk = Get-ChildItem '.toolchain/out/*.apk' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($apk) {
    $hash = (Get-FileHash $apk.FullName -Algorithm SHA256).Hash
    Info "apk=$($apk.Name) $([math]::Round($apk.Length/1MB,2)) MB"
    Info "sha256=$hash"
} else {
    Info 'no APK under .toolchain/out - build first if the artefact record needs refreshing'
}

Step 'Still to do by hand'
Info 'REFS.md      : add/refresh the local commit table'
Info 'CHANGELOG.md : add a bullet list for the new commits'
Info 'ARTIFACTS.md : new versionCode and SHA-256'
Info 'then commit: git add archive && git commit -m "归档：刷新历史与补丁"'
