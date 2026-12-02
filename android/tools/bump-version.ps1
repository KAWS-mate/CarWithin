# Bump the local build number of the CarWithin variant.
#
# Rule (agreed 2026-12-02): every build adds one more component to the version name.
#   versionName = <upstream base, three segments>.<versionCode>
#   e.g. 1.0.7 -> 1.0.7.9 -> 1.0.7.10
# The fourth component always equals versionCode, so "1.0.7.9" installs as code 9 and the
# About page alone tells you which build is on the phone.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\bump-version.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File android\tools\bump-version.ps1 -VersionCode 12
#
# Only edits android/app/build.gradle.kts; build afterwards with .toolchain\build.cmd.

[CmdletBinding()]
param(
    [int]$VersionCode
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$gradle = Join-Path $root 'android\app\build.gradle.kts'
if (-not (Test-Path $gradle)) { throw "not found: $gradle" }

$text = Get-Content -Raw -Encoding UTF8 $gradle

$codeMatch = [regex]::Match($text, '(?m)^\s*versionCode\s*=\s*(\d+)')
$nameMatch = [regex]::Match($text, '(?m)^\s*versionName\s*=\s*"([^"]+)"')
if (-not $codeMatch.Success -or -not $nameMatch.Success) { throw 'versionCode/versionName not found in build.gradle.kts' }

$currentCode = [int]$codeMatch.Groups[1].Value
$currentName = $nameMatch.Groups[1].Value
$nextCode = if ($PSBoundParameters.ContainsKey('VersionCode')) { $VersionCode } else { $currentCode + 1 }

# Keep only the upstream base (three segments) and rebuild the fourth from versionCode.
$parts = $currentName.Split('.')
$base = ($parts[0..2] -join '.')
$nextName = "$base.$nextCode"

$text = [regex]::Replace($text, '(?m)^(\s*)versionCode\s*=\s*\d+', { param($m) "$($m.Groups[1].Value)versionCode = $nextCode" })
$text = [regex]::Replace($text, '(?m)^(\s*)versionName\s*=\s*"[^"]+"', { param($m) "$($m.Groups[1].Value)versionName = `"$nextName`"" })
[System.IO.File]::WriteAllText($gradle, $text, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "versionCode $currentCode -> $nextCode"
Write-Host "versionName $currentName -> $nextName"
Write-Host ''
Write-Host 'Next steps:'
Write-Host '  .toolchain\build.cmd'
Write-Host '  copy app-debug.apk to .toolchain\out'
Write-Host '  powershell -NoProfile -ExecutionPolicy Bypass -File archive\scripts\refresh-archive.ps1'
