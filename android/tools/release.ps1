# One release cycle for this fork: bump version -> build -> package -> refresh archive,
# then print the archive/documentation snippets that still need a human sentence.
#
# What it does automatically
#   1. android/tools/bump-version.ps1          versionCode +1, versionName <base>.<code>
#   2. .toolchain\build.cmd                    testDebugUnitTest lintDebug assembleDebug
#   3. copy the APK to .toolchain/out          CarWithin-<versionName>-xiaomi-honda.apk
#   4. archive/scripts/refresh-archive.ps1     patches + MANIFEST + bundle
#
# What it prints for you to paste (deliberately not auto-written: wording matters)
#   - CHANGELOG bullet
#   - ARTIFACTS "current artefact" block
#   - REFS release row
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "本田出画修正"
#   powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\release.ps1 -Note "..." -SkipBuild
#
# The -SkipBuild/-SkipBump switches exist for re-running the packaging/archive half after a
# failed build without burning another version number.

[CmdletBinding()]
param(
    [string]$Note = '',
    [switch]$SkipBump,
    [switch]$SkipBuild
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

if (-not $SkipBuild) {
    Step 'Build'
    $log = Join-Path $root '.toolchain\build-release.log'
    # Start-Process keeps the Gradle daemon from inheriting this script's stdout, which would
    # otherwise keep the caller waiting for EOF long after the build finished.
    $build = Start-Process -FilePath "cmd.exe" -Wait -PassThru -NoNewWindow `
        -ArgumentList "/c", "`"$root\.toolchain\build.cmd`" > `"$log`" 2>&1"
    if ($build.ExitCode -ne 0) { throw "build failed - read $log" }
    $summary = Select-String -Path $log -Pattern 'BUILD (SUCCESSFUL|FAILED)' | Select-Object -Last 1
    Write-Host "   $($summary.Line.Trim())"
}

Step 'Package'
$src = Join-Path $root 'android\app\build\outputs\apk\debug\app-debug.apk'
if (-not (Test-Path $src)) { throw "APK not found: $src" }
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
$refresh = Start-Process -FilePath "cmd.exe" -Wait -PassThru -NoNewWindow `
    -ArgumentList "/c", "powershell -NoProfile -ExecutionPolicy Bypass -File `"$root\archive\scripts\refresh-archive.ps1`" > `"$root\.toolchain\refresh.log`" 2>&1"
if ($refresh.ExitCode -ne 0) { throw 'archive refresh failed - read .toolchain\refresh.log' }
$patchCount = (Get-ChildItem (Join-Path $root 'archive\patches\on-1.0.7') -Filter *.patch | Measure-Object).Count
Write-Host "   patches: $patchCount   manifest + bundle refreshed"

$head = (git rev-parse --short HEAD).Trim()
$today = Get-Date -Format 'yyyy-MM-dd'
if ([string]::IsNullOrWhiteSpace($Note)) { $Note = '<一句话说明本版改了什么>' }

Step 'Paste into the docs'
Write-Host ''
Write-Host '--- CHANGELOG.md (append under xiaomi/android-1.0.7) ---'
Write-Host "- **$Note**：<细节>。``versionName $versionName / versionCode $versionCode``。"
Write-Host ''
Write-Host '--- ARTIFACTS.md (current artefact table) ---'
Write-Host "| 文件 | ``$apkName`` |"
Write-Host "| 大小 | $size MB |"
Write-Host "| SHA-256 | ``$hash`` |"
Write-Host "| versionName / versionCode | $versionName / $versionCode |"
Write-Host "| 构建日期 | $today |"
Write-Host "| 源码 | 分支 ``xiaomi/android-1.0.7``，提交 ``$head`` |"
Write-Host ''
Write-Host '--- REFS.md (release table row) ---'
Write-Host "| ``$versionName`` | $versionCode | ``$head`` | $Note |"
Write-Host ''
Write-Host '--- then ---'
Write-Host 'git add -A android/ archive/'
Write-Host "git commit -m `"$Note；版本 $versionName`""
