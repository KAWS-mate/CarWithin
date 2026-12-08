# One release cycle for this fork: bump version -> (build) -> package -> refresh archive,
# then print the archive/documentation snippets that still need a human sentence.
#
# The build is intentionally NOT run from here. Nesting a cmd/gradle invocation inside a
# PowerShell script whose stdout is redirected is unreliable on Windows: the Gradle daemon
# inherits the pipe and the caller waits for EOF long after the build finished. Run it first:
#
#   .toolchain\build.cmd                     (or: cmd /c ".toolchain\build.cmd > log 2>&1")
#
# then:
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "一句话"
#   powershell ... -SkipBump                 # reuse the current version (after a failed build)
#
# What it does
#   1. android/tools/bump-version.ps1          versionCode +1, versionName <base>.<code>
#   2. copy the built APK to .toolchain/out    CarWithin-<versionName>-xiaomi-honda.apk
#   3. archive/scripts/refresh-archive.ps1     patches + MANIFEST + bundle
#
# The patch baseline defaults to the merge-base with origin/main (so the series lands in
# archive/patches/on-main-<sha>/); override with -Base / -Label when the fork is rebuilt
# on a different base.
#
# What it prints for you to paste (wording matters, so it is not auto-written)
#   - CHANGELOG bullet, ARTIFACTS block, REFS release row
#
# NOTE: this file is UTF-8 **with BOM** on purpose - Windows PowerShell 5.1 reads BOM-less
# files as GBK and mangles the Chinese table headers below.

[CmdletBinding()]
param(
    [string]$Note = '',
    [switch]$SkipBump,
    # Patch baseline for refresh-archive.ps1. Empty = merge-base of HEAD and origin/main.
    [string]$Base = '',
    # Directory suffix under archive/patches/ (the script prefixes "on-"). Empty = main-<short sha>.
    [string]$Label = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

function Step($text) { Write-Host ''; Write-Host "== $text" -ForegroundColor Cyan }

if (-not $SkipBump) {
    Step 'Version'
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'android\tools\bump-version.ps1') | Out-Host
}

$gradle = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'android\app\build.gradle.kts')
$versionName = [regex]::Match($gradle, 'versionName\s*=\s*"([^"]+)"').Groups[1].Value
$versionCode = [regex]::Match($gradle, 'versionCode\s*=\s*(\d+)').Groups[1].Value
$apkName = "CarWithin-$versionName-xiaomi-honda.apk"
Write-Host "   target: $versionName ($versionCode) -> $apkName"

Step 'Package'
$src = Join-Path $root 'android\app\build\outputs\apk\debug\app-debug.apk'
if (-not (Test-Path $src)) { throw "APK not found: $src - run .toolchain\build.cmd first" }
$built = (Get-Item $src).LastWriteTime
if ($built -lt (Get-Date).AddMinutes(-30)) {
    Write-Host "   WARNING: APK is from $built - build again if the sources changed" -ForegroundColor Yellow
}
$outDir = Join-Path $root '.toolchain\out'
New-Item -ItemType Directory -Force $outDir | Out-Null
Remove-Item (Join-Path $outDir '*.apk') -Force -ErrorAction SilentlyContinue
$dest = Join-Path $outDir $apkName
Copy-Item $src $dest -Force
$hash = (Get-FileHash $dest -Algorithm SHA256).Hash
$size = [math]::Round((Get-Item $dest).Length / 1MB, 2)
Write-Host "   $dest"
Write-Host "   $size MB  sha256=$hash"

Step 'Archive'
$baseRef = if ($Base) { $Base } else { (git merge-base HEAD origin/main).Trim() }
if (-not $baseRef) { throw 'cannot determine the patch baseline; pass -Base <ref>' }
$baseShort = (git rev-parse --short $baseRef).Trim()
$patchLabel = if ($Label) { $Label } else { "main-$baseShort" }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'archive\scripts\refresh-archive.ps1') -Base $baseRef -Label $patchLabel | Out-Host
$patchDir = Join-Path $root ("archive\patches\on-$patchLabel")
$patchCount = (Get-ChildItem $patchDir -Filter *.patch | Measure-Object).Count
Write-Host "   patches: $patchCount in archive/patches/on-$patchLabel   manifest + bundle refreshed"

$head = (git rev-parse --short HEAD).Trim()
$branch = (git rev-parse --abbrev-ref HEAD).Trim()
$today = Get-Date -Format 'yyyy-MM-dd'
if ([string]::IsNullOrWhiteSpace($Note)) { $Note = '<一句话说明本版改了什么>' }

Step 'Paste into the docs'
Write-Host ''
Write-Host "--- CHANGELOG.md (append under $branch) ---"
Write-Host "- **$Note**：<细节>。``versionName $versionName / versionCode $versionCode``。"
Write-Host ''
Write-Host '--- ARTIFACTS.md (current artefact table) ---'
Write-Host "| 文件 | ``$apkName`` |"
Write-Host "| 大小 | $size MB |"
Write-Host "| SHA-256 | ``$hash`` |"
Write-Host "| versionName / versionCode | $versionName / $versionCode |"
Write-Host "| 构建日期 | $today |"
Write-Host "| 源码 | 分支 ``$branch``，提交 ``$head`` |"
Write-Host ''
Write-Host '--- REFS.md (release table row) ---'
Write-Host "| ``$versionName`` | $versionCode | ``$head`` | $Note |"
Write-Host ''
Write-Host '--- then ---'
Write-Host 'git add -A android/ archive/'
Write-Host "git commit -m `"$Note；版本 $versionName`""
