<#
.SYNOPSIS
    Deploys the repository's Tern settings and custom themes.

.DESCRIPTION
    Merges ai/tern/settings.json into Tern's settings.json: every key from the repo replaces
    the live one, and keys only present locally are kept. A differing live file is backed up
    first as settings.json.bak-<timestamp>. Copies ai/tern/themes/*.css into Tern's themes
    folder. Tern applies the result after Reload settings (Ctrl+Shift+F5) or a restart.

.EXAMPLE
    pwsh -File .\Install-TernConfig.ps1 -WhatIf
    Previews the deployment actions.

.EXAMPLE
    pwsh -File .\Install-TernConfig.ps1
#>

[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = 'Stop'
$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step { param([string]$Message) Write-Host "[tern-setup] $Message" -ForegroundColor Cyan }
function Write-Success { param([string]$Message) Write-Host "  [OK] $Message" -ForegroundColor Green }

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

if (-not (Test-Path $TernConfigDir) -and $PSCmdlet.ShouldProcess($TernConfigDir, 'Create directory')) {
    New-Item -ItemType Directory -Path $TernConfigDir -Force | Out-Null
}

# 1. settings.json: repo keys win, local-only keys stay
$SettingsFile = Join-Path $TernConfigDir 'settings.json'
Write-Step "Checking Tern settings ($SettingsFile)..."
$Current = if (Test-Path $SettingsFile) { Get-Content -Path $SettingsFile -Raw | ConvertFrom-Json -AsHashtable | ConvertTo-Json -Depth 20 } else { $null }
$Merged = if ($null -ne $Current) { $Current | ConvertFrom-Json -AsHashtable } else { [ordered]@{} }
$RepoSettings = Get-Content -Path (Join-Path $ScriptRoot 'settings.json') -Raw | ConvertFrom-Json -AsHashtable
foreach ($Key in $RepoSettings.Keys) { $Merged[$Key] = $RepoSettings[$Key] }
$MergedJson = $Merged | ConvertTo-Json -Depth 20

if ($Current -ceq $MergedJson) {
    Write-Success "settings.json is already up to date"
} else {
    if ($null -ne $Current) {
        $BackupFile = "$SettingsFile.bak-$((Get-Date).ToString('yyyyMMdd-HHmmss'))"
        if ($PSCmdlet.ShouldProcess($SettingsFile, "Backup to $BackupFile")) {
            Copy-Item -Path $SettingsFile -Destination $BackupFile -Force
        }
    }
    if ($PSCmdlet.ShouldProcess($SettingsFile, 'Deploy merged settings.json')) {
        $MergedJson | Set-Content -Path $SettingsFile
        Write-Success "Deployed settings.json"
    }
}

# 2. Custom CSS themes
$SourceThemesDir = Join-Path $ScriptRoot 'themes'
if (Test-Path $SourceThemesDir) {
    $ThemesDir = Join-Path $TernConfigDir 'themes'
    Write-Step "Checking custom themes ($ThemesDir)..."
    if (-not (Test-Path $ThemesDir) -and $PSCmdlet.ShouldProcess($ThemesDir, 'Create directory')) {
        New-Item -ItemType Directory -Path $ThemesDir -Force | Out-Null
    }
    Get-ChildItem -Path $SourceThemesDir -Filter '*.css' -File | ForEach-Object {
        $Target = Join-Path $ThemesDir $_.Name
        if ((Test-Path $Target) -and (Get-FileHash $Target).Hash -eq (Get-FileHash $_.FullName).Hash) {
            Write-Success "themes/$($_.Name) is already up to date"
        } elseif ($PSCmdlet.ShouldProcess($Target, "Deploy theme $($_.Name)")) {
            Copy-Item -Path $_.FullName -Destination $Target -Force
            Write-Success "Deployed themes/$($_.Name)"
        }
    }
}

Write-Host "`nTern configuration deployed. In Tern, run Reload settings (Ctrl+Shift+F5) or restart it." -ForegroundColor Green
