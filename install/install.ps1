<#
  REPL Mode installer for Windows.

  Easiest: double-click install.cmd (next to this file).

  From PowerShell:
    .\install.ps1                          use REPLMode.zip (or a REPLMode folder) next to this script
    .\install.ps1 C:\path\to\REPLMode.zip
    .\install.ps1 -Sketchbook "D:\Processing"
    .\install.ps1 -Yes                     don't ask before moving an old REPL Mode
    .\install.ps1 -Uninstall               remove REPL Mode (moved to a backup folder)

  What it does:
    1. Finds your sketchbook from Processing's own settings (preferences.txt).
    2. Moves any older REPL Mode out of <sketchbook>\modes into a backup folder.
    3. Copies the new mode to <sketchbook>\modes\REPLMode.
#>
param(
  [string]$Source = "",
  [string]$Sketchbook = "",
  [switch]$Yes,
  [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # faster copies, no progress bar
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Fail([string]$msg) {
  Write-Host "Error: $msg" -ForegroundColor Red
  exit 1
}

function Confirm-Step([string]$question) {
  if ($Yes) { return $true }
  $answer = Read-Host "$question [y/N]"
  return ($answer -match '^(y|yes)$')
}

# ---------------------------------------------------------------------------
# 1. Find the sketchbook

if (-not $Sketchbook) {
  $settingsDirs = @()
  if ($env:APPDATA)      { $settingsDirs += (Join-Path $env:APPDATA "Processing") }
  if ($env:LOCALAPPDATA) { $settingsDirs += (Join-Path $env:LOCALAPPDATA "Processing") }
  foreach ($dir in $settingsDirs) {
    $prefs = Join-Path $dir "preferences.txt"
    if (-not (Test-Path -LiteralPath $prefs)) { continue }
    $lines = Get-Content -LiteralPath $prefs -Encoding UTF8
    foreach ($key in @("sketchbook.path.four", "sketchbook.path.three")) {
      $line = $lines | Where-Object { $_.StartsWith("$key=") } | Select-Object -Last 1
      if ($line) { $Sketchbook = $line.Substring($key.Length + 1); break }
    }
    if ($Sketchbook) { break }
  }
  if (-not $Sketchbook) {
    $docs = [Environment]::GetFolderPath("MyDocuments")
    if (-not $docs) { $docs = Join-Path $HOME "Documents" }
    $Sketchbook = Join-Path $docs "Processing"
    Write-Host "Could not read the sketchbook location from Processing's settings."
    Write-Host "Using the default: $Sketchbook"
    Write-Host "(If that's wrong, re-run with -Sketchbook ""C:\path\to\your\sketchbook"")"
  }
}
if (-not (Test-Path -LiteralPath $Sketchbook -PathType Container)) {
  Fail "sketchbook folder not found: $Sketchbook`nOpen Processing once (so it creates it), or pass -Sketchbook."
}
$Sketchbook = (Resolve-Path -LiteralPath $Sketchbook).Path
$Modes = Join-Path $Sketchbook "modes"
Write-Host "Sketchbook: $Sketchbook"

# ---------------------------------------------------------------------------
# 2. Warn if Processing is running: it only picks up modes when it starts

if (Get-Process -Name "Processing" -ErrorAction SilentlyContinue) {
  Write-Host ""
  Write-Host "Processing seems to be running. Please quit it first, then run this again."
  if (-not (Confirm-Step "Continue anyway?")) { exit 1 }
}

$Work = Join-Path ([IO.Path]::GetTempPath()) ("replmode-install-" + [Guid]::NewGuid())
New-Item -ItemType Directory -Path $Work | Out-Null

try {
  # -------------------------------------------------------------------------
  # 3. Find the new mode (a zip, a folder, or a nested zip from a GitHub download)

  function Find-ModeDir([string]$root) {
    $jar = Get-ChildItem -LiteralPath $root -Recurse -File -Filter "REPLMode.jar" -ErrorAction SilentlyContinue |
           Where-Object { $_.Directory.Name -eq "mode" } | Select-Object -First 1
    if ($jar) { return $jar.Directory.Parent.FullName }
    return $null
  }

  function Expand-Zip([string]$zip, [string]$dest) {
    try {
      [IO.Compression.ZipFile]::ExtractToDirectory($zip, $dest)
    } catch {
      Fail "could not unzip $zip (is it a REPLMode .zip?)"
    }
  }

  $Version = ""
  if (-not $Uninstall) {
    if (-not $Source) {
      $candidates = @(Join-Path $PSScriptRoot "REPLMode.zip") +
                    @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter "REPLMode*.zip" -File -ErrorAction SilentlyContinue |
                      ForEach-Object { $_.FullName }) +
                    @((Join-Path $PSScriptRoot "REPLMode"), (Join-Path $PSScriptRoot "..\build\mode\REPLMode"))
      foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) { $Source = $c; break }
      }
      if (-not $Source) {
        Fail "no REPLMode.zip or REPLMode folder found next to this script.`nPass its location: .\install.ps1 C:\path\to\REPLMode.zip"
      }
    }
    if (-not (Test-Path -LiteralPath $Source)) { Fail "not found: $Source" }
    $Source = (Resolve-Path -LiteralPath $Source).Path

    if (Test-Path -LiteralPath $Source -PathType Container) {
      $SrcDir = Find-ModeDir $Source
      if (-not $SrcDir) { Fail "$Source does not contain mode\REPLMode.jar" }
    } else {
      $unpacked = Join-Path $Work "1"
      Expand-Zip $Source $unpacked
      $SrcDir = Find-ModeDir $unpacked
      if (-not $SrcDir) {
        # e.g. a GitHub Actions download: a zip that contains REPLMode.zip
        $inner = Get-ChildItem -LiteralPath $unpacked -Recurse -File -Filter "REPLMode*.zip" | Select-Object -First 1
        if (-not $inner) { Fail "$Source does not contain REPL Mode" }
        $unpacked2 = Join-Path $Work "2"
        Expand-Zip $inner.FullName $unpacked2
        $SrcDir = Find-ModeDir $unpacked2
        if (-not $SrcDir) { Fail "$Source does not contain REPL Mode" }
      }
    }
    $props = Join-Path $SrcDir "mode.properties"
    if (-not (Test-Path -LiteralPath $props)) { Fail "$SrcDir has no mode.properties" }
    $vline = Get-Content -LiteralPath $props | Where-Object { $_ -match '^prettyVersion\s*=' } | Select-Object -First 1
    if ($vline) { $Version = ($vline -replace '^prettyVersion\s*=\s*', '').Trim() }

    # Copy it aside first: the source may itself be an old install inside modes\
    $Staged = Join-Path $Work "stage\REPLMode"
    New-Item -ItemType Directory -Path (Split-Path $Staged) | Out-Null
    Copy-Item -LiteralPath $SrcDir -Destination $Staged -Recurse
  }

  # -------------------------------------------------------------------------
  # 4. Move old REPL Modes out of the way

  function Test-ReplMode([string]$dir) {
    $props = Join-Path $dir "mode.properties"
    if ((Test-Path -LiteralPath $props) -and
        (Select-String -LiteralPath $props -Pattern '^name\s*=\s*REPL Mode' -Quiet)) { return $true }
    $modeDir = Join-Path $dir "mode"
    if (-not (Test-Path -LiteralPath $modeDir)) { return $false }
    foreach ($jar in Get-ChildItem -LiteralPath $modeDir -Filter "*.jar" -File) {
      try {
        $zip = [IO.Compression.ZipFile]::OpenRead($jar.FullName)
        try {
          if ($zip.Entries | Where-Object { $_.FullName -eq "jm/mode/replmode/REPLMode.class" }) { return $true }
        } finally { $zip.Dispose() }
      } catch { }
    }
    return $false
  }

  $BackupRoot = Join-Path $Sketchbook "REPLMode-backups"
  $Stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $OldModes = @()
  if (Test-Path -LiteralPath $Modes) {
    $OldModes = @(Get-ChildItem -LiteralPath $Modes -Directory | Where-Object { Test-ReplMode $_.FullName })
  }

  if ($OldModes.Count -gt 0) {
    Write-Host ""
    Write-Host "Found REPL Mode already installed:"
    $OldModes | ForEach-Object { Write-Host "  $($_.FullName)" }
    Write-Host "These will be moved (not deleted) to: $BackupRoot\"
    if (-not (Confirm-Step "OK to move them?")) { Fail "cancelled; nothing was changed." }
    New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null
    foreach ($old in $OldModes) {
      $target = Join-Path $BackupRoot "$($old.Name)-$Stamp"
      Move-Item -LiteralPath $old.FullName -Destination $target
      Write-Host "  moved $($old.Name) -> $target"
    }
  }

  if ($Uninstall) {
    Write-Host ""
    if ($OldModes.Count -eq 0) {
      Write-Host "REPL Mode is not installed in $Modes; nothing to do."
    } else {
      Write-Host "REPL Mode removed. Restart Processing."
    }
    exit 0
  }

  # -------------------------------------------------------------------------
  # 5. Install

  New-Item -ItemType Directory -Path $Modes -Force | Out-Null
  Copy-Item -LiteralPath $Staged -Destination (Join-Path $Modes "REPLMode") -Recurse

  Write-Host ""
  Write-Host "Installed REPL Mode $Version to $(Join-Path $Modes 'REPLMode')" -ForegroundColor Green
  Write-Host "Restart Processing and choose ""REPL Mode"" from the mode menu (top right)."
}
finally {
  Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue
}
