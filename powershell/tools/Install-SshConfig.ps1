<#
.SYNOPSIS
    Deploys the split SSH client config and points VS Code Remote-SSH at the hosts file.

.DESCRIPTION
    Copies config/ssh/config to ~/.ssh/config and config/ssh/config.d/hosts to
    ~/.ssh/config.d/hosts. The main config includes the hosts file and keeps the
    git key aliases (github-*), so ssh and git see every host.

    Sets "remote.SSH.configFile" in the VS Code user settings.json to the hosts
    file, so the Remote-SSH host picker lists only real machines. An existing
    different value is left alone with a warning.

    Missing files are installed. An existing file that differs from the repo is
    left in place with a warning (it may hold hosts added via VS Code "Configure
    SSH Hosts..."); -Force replaces it after backing it up as
    <name>.bak-<timestamp>. Private keys are not managed; restore them into
    ~/.ssh separately.

    Idempotent. Re-run any time.

.PARAMETER Force
    Replace existing SSH config files that differ from the repo copies.

.EXAMPLE
    PS> pwsh -NoProfile -File .\powershell\tools\Install-SshConfig.ps1 -WhatIf

    Show what would change.

.EXAMPLE
    PS> pwsh -NoProfile -File .\powershell\tools\Install-SshConfig.ps1 -Force

    Reset ~/.ssh/config and ~/.ssh/config.d/hosts to the repo versions.

.NOTES
    No admin required. Run as the user who owns ~/.ssh.
#>
#requires -Version 7
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$SourceDir = Join-Path $RepoRoot 'config/ssh'
$SshDir = Join-Path $HOME '.ssh'
$HostsPath = Join-Path $SshDir 'config.d\hosts'
$VsCodeSettings = Join-Path $env:APPDATA 'Code\User\settings.json'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

function Backup-File {
    param([string]$Path)
    $backup = "$Path.bak-$Stamp"
    Copy-Item -LiteralPath $Path -Destination $backup
    Write-Host "  backup: $backup"
}

function Install-SshFile {
    param([string]$Source, [string]$Destination)

    if ((Test-Path -LiteralPath $Destination) -and
        (Get-FileHash -LiteralPath $Source).Hash -eq (Get-FileHash -LiteralPath $Destination).Hash) {
        Write-Host "unchanged: $Destination"
        return
    }

    if ((Test-Path -LiteralPath $Destination) -and -not $Force) {
        Write-Warning "$Destination differs from $Source; keeping it. Merge by hand or re-run with -Force."
        return
    }

    if ($PSCmdlet.ShouldProcess($Destination, "Install from $Source")) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
        if (Test-Path -LiteralPath $Destination) { Backup-File $Destination }
        Copy-Item -LiteralPath $Source -Destination $Destination -Force
        Write-Host "installed: $Destination"
    }
}

function Set-VsCodeSshConfigFile {
    param([string]$SettingsPath, [string]$Value)

    $key = 'remote.SSH.configFile'
    $entry = "  `"$key`": $(ConvertTo-Json $Value)"
    $text = if (Test-Path -LiteralPath $SettingsPath) { Get-Content -LiteralPath $SettingsPath -Raw } else { $null }

    if ([string]::IsNullOrWhiteSpace($text)) {
        $updated = "{`n$entry`n}`n"
    } else {
        try {
            $settings = $text | ConvertFrom-Json -AsHashtable
        } catch {
            Write-Warning "Cannot parse $SettingsPath ($($_.Exception.Message)); set `"$key`" manually."
            return
        }

        if ($settings.ContainsKey($key)) {
            if ($settings[$key] -eq $Value) {
                Write-Host "unchanged: VS Code $key"
            } else {
                Write-Warning "VS Code $key is '$($settings[$key])'; leaving it. Set it to '$Value' to hide git aliases."
            }
            return
        }

        $updated = if ($text -match '\A\s*\{\s*\}\s*\z') {
            "{`n$entry`n}`n"
        } else {
            ([regex]'\A(\s*)\{').Replace($text, "`$1{`n$entry,", 1)
        }
        if ($updated -eq $text) {
            Write-Warning "$SettingsPath does not start with '{'; set `"$key`" manually."
            return
        }
    }

    if ($PSCmdlet.ShouldProcess($SettingsPath, "Set $key")) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $SettingsPath) -Force | Out-Null
        if (Test-Path -LiteralPath $SettingsPath) { Backup-File $SettingsPath }
        Set-Content -LiteralPath $SettingsPath -Value $updated -NoNewline -Encoding utf8NoBOM
        Write-Host "set: VS Code $key = $Value"
    }
}

Install-SshFile -Source (Join-Path $SourceDir 'config') -Destination (Join-Path $SshDir 'config')
Install-SshFile -Source (Join-Path $SourceDir 'config.d\hosts') -Destination $HostsPath
Set-VsCodeSshConfigFile -SettingsPath $VsCodeSettings -Value $HostsPath
