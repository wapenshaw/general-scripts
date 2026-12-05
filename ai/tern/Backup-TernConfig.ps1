<#
.SYNOPSIS
    Backs up the local Tern settings and custom themes into the repository.

.DESCRIPTION
    Copies Tern's settings.json and the CSS themes in its themes folder into ai/tern/.
    A shell set to an absolute pwsh path is stored as plain "pwsh", which Tern finds on
    PATH, so the file installs unchanged on other machines.

.EXAMPLE
    pwsh -File .\Backup-TernConfig.ps1
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step { param([string]$Message) Write-Host "[tern-backup] $Message" -ForegroundColor Cyan }
function Write-Success { param([string]$Message) Write-Host "  [OK] $Message" -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host "  [WARN] $Message" -ForegroundColor Yellow }

$RunningOnWindows = ($null -ne $IsWindows -and $IsWindows) -or ($env:OS -eq 'Windows_NT')
$TernConfigDir = if ($env:TERN_CONFIG_DIR) {
    $env:TERN_CONFIG_DIR
} elseif ($RunningOnWindows) {
    Join-Path $env:APPDATA 'Tern'
} elseif ($IsMacOS) {
    Join-Path $HOME 'Library/Application Support/Tern'
} else {
    $XdgConfig = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
    Join-Path $XdgConfig 'tern'
}

# 1. settings.json
Write-Step "Backing up Tern settings ($TernConfigDir)..."
$SettingsFile = Join-Path $TernConfigDir 'settings.json'
if (Test-Path $SettingsFile) {
    $Settings = Get-Content -Path $SettingsFile -Raw | ConvertFrom-Json -AsHashtable
    if ($Settings['shell'] -and [System.IO.Path]::GetFileNameWithoutExtension($Settings['shell']) -eq 'pwsh') {
        $Settings['shell'] = 'pwsh'
    }
    $Settings | ConvertTo-Json -Depth 20 | Set-Content -Path (Join-Path $ScriptRoot 'settings.json')
    Write-Success "Backed up settings.json"
} else {
    Write-Warn "No settings.json found at $TernConfigDir"
}

# 2. Custom CSS themes
Write-Step "Backing up custom themes..."
$ThemesDir = Join-Path $TernConfigDir 'themes'
$Themes = if (Test-Path $ThemesDir) { @(Get-ChildItem -Path $ThemesDir -Filter '*.css' -File) } else { @() }
if ($Themes.Count -gt 0) {
    $DestThemesDir = Join-Path $ScriptRoot 'themes'
    New-Item -ItemType Directory -Path $DestThemesDir -Force | Out-Null
    $Themes | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $DestThemesDir $_.Name) -Force
        Write-Success "Backed up themes/$($_.Name)"
    }
} else {
    Write-Warn "No CSS themes found in $ThemesDir"
}

Write-Host "`nTern configuration successfully backed up!" -ForegroundColor Green
