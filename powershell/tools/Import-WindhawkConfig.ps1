#requires -Version 7
<#
.SYNOPSIS
    Restores Windhawk mod settings and Windhawk's own settings from Export-WindhawkConfig.ps1 output.

.DESCRIPTION
    Reads windhawk.json from -ConfigDir (default: config/windhawk in this repo) and previews the
    registry changes unless -Apply is supplied. Applying requires an elevated PowerShell 7 session
    and saves a `reg export` of HKLM\SOFTWARE\Windhawk first.

    Mods are not installed by this script: Windhawk compiles them, so install each mod from
    Windhawk's UI first. For every installed mod in the backup it sets the enabled state, the
    custom mod options and the mod settings. Settings that are not in the backup are removed,
    except names that look like credentials (Export-WindhawkConfig.ps1 never exports those).
    Changed mods get a new SettingsChangeTime so the running engine reloads them.

    Windhawk registers a mod compiled from its editor as local@<id>. When the backed-up ID is
    not installed, the settings go to its local@ counterpart (or the reverse).

.PARAMETER ConfigDir
    Directory containing windhawk.json. Defaults to config/windhawk in this repo.
.PARAMETER Mod
    Only restore these mod IDs.
.PARAMETER SkipAppSettings
    Do not restore Windhawk's app and engine settings.
.PARAMETER Apply
    Write the changes. Without this switch, only preview them.

.EXAMPLE
    PS> pwsh -File .\Import-WindhawkConfig.ps1
    PS> pwsh -File .\Import-WindhawkConfig.ps1 -Apply
    PS> pwsh -File .\Import-WindhawkConfig.ps1 -Mod taskbar-dock-animation -Apply

.NOTES
    Pair with Export-WindhawkConfig.ps1. See config\windhawk\README.md.
#>

[CmdletBinding()]
param(
    [ValidateScript({ Test-Path -LiteralPath (Join-Path $_ 'windhawk.json') -PathType Leaf })]
    [string]$ConfigDir = (Join-Path $PSScriptRoot '..\..\config\windhawk'),
    [string[]]$Mod,
    [switch]$SkipAppSettings,
    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

$RootSubKey = 'SOFTWARE\Windhawk'
# Values Windhawk derives from the mod's metadata or manages itself; never pruned or restored.
$DerivedModValues = @('LibraryFileName', 'Include', 'Exclude', 'Architecture', 'Version', 'SettingsChangeTime', 'Disabled')
$SecretPattern = '(?i)token|secret|passw(or)?d|api[-_.]?key|auth(?!or)'

$data = Get-Content -LiteralPath (Join-Path $ConfigDir 'windhawk.json') -Raw | ConvertFrom-Json -AsHashtable
$hklm = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')

$rootKey = $hklm.OpenSubKey($RootSubKey)
if (-not $rootKey) {
    Write-Host "Windhawk is not installed. Install it first: winget install RamenSoftware.Windhawk" -ForegroundColor Red
    exit 1
}
$rootKey.Dispose()

if ($Apply) {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host "Applying writes HKLM:\$RootSubKey. Run this from an elevated PowerShell 7 session." -ForegroundColor Red
        exit 1
    }
    $backupDir = Join-Path $env:LOCALAPPDATA ('PowerShellSetup/windhawk-backups/' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
    $backupFile = Join-Path $backupDir 'windhawk.reg'
    & reg.exe export "HKLM\$RootSubKey" $backupFile /y /reg:64 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "reg export failed with exit code $LASTEXITCODE" }
    Write-Host "Pre-import backup: $backupFile"
}

function Format-RegistryValue {
    param($Value)
    if ($Value -is [string]) { "'$Value'" } else { "$Value" }
}

# Makes HKLM\<SubKey> hold the desired values; returns the number of changes.
function Sync-RegistryValues {
    param(
        [Parameter(Mandatory)] [string]$SubKey,
        [Parameter(Mandatory)] [AllowEmptyCollection()] [System.Collections.IDictionary]$Desired,
        [Parameter(Mandatory)] [string]$Label,
        [switch]$Prune,
        [string[]]$Keep = @()
    )

    $changes = 0
    $key = $hklm.OpenSubKey($SubKey, [bool]$Apply)
    if (-not $key -and $Apply -and $Desired.Count -gt 0) {
        $key = $hklm.CreateSubKey($SubKey)
    }
    try {
        $existing = if ($key) { $key.GetValueNames() } else { @() }

        foreach ($name in $Desired.Keys) {
            $value = $Desired[$name]
            $kind = if ($value -is [string]) { [Microsoft.Win32.RegistryValueKind]::String } else { [Microsoft.Win32.RegistryValueKind]::DWord }
            $typed = if ($kind -eq 'String') { [string]$value } else { [int]$value }

            if ($name -in $existing -and $key.GetValueKind($name) -eq $kind) {
                $current = $key.GetValue($name, $null, 'DoNotExpandEnvironmentNames')
                if ($current -ceq $typed) { continue }
                Write-Host ("  [set] {0}\{1} = {2} (was {3})" -f $Label, $name, (Format-RegistryValue $typed), (Format-RegistryValue $current)) -ForegroundColor Green
            } else {
                Write-Host ("  [set] {0}\{1} = {2}" -f $Label, $name, (Format-RegistryValue $typed)) -ForegroundColor Green
            }
            if ($Apply) { $key.SetValue($name, $typed, $kind) }
            $changes++
        }

        if ($Prune) {
            foreach ($name in $existing) {
                if (-not $name -or $Desired.Contains($name) -or $name -in $Keep -or $name -match $SecretPattern) { continue }
                Write-Host ("  [del] {0}\{1}" -f $Label, $name) -ForegroundColor DarkYellow
                if ($Apply) { $key.DeleteValue($name) }
                $changes++
            }
        }
    } finally {
        if ($key) { $key.Dispose() }
    }
    $changes
}

$totalChanges = 0
$missing = [System.Collections.Generic.List[string]]::new()

if (-not $SkipAppSettings) {
    Write-Host '[*] Windhawk settings' -ForegroundColor Yellow
    $totalChanges += Sync-RegistryValues -SubKey "$RootSubKey\Settings" -Desired $data.app -Label 'Settings'
    $totalChanges += Sync-RegistryValues -SubKey "$RootSubKey\Engine\Settings" -Desired $data.engine -Label 'Engine\Settings'
}

$modsSubKey = "$RootSubKey\Engine\Mods"
foreach ($id in $data.mods.Keys) {
    if ($Mod -and $id -notin $Mod) { continue }
    $backup = $data.mods[$id]
    # Windhawk registers mods compiled from its editor as local@<id>; restore onto whichever form is installed.
    $counterpart = if ($id -like 'local@*') { $id.Substring(6) } else { "local@$id" }
    $targetId = $null
    $installedVersion = $null
    foreach ($candidate in @($id, $counterpart)) {
        $modKey = $hklm.OpenSubKey("$modsSubKey\$candidate")
        if (-not $modKey) { continue }
        try {
            if ($modKey.GetValue('LibraryFileName')) {
                $targetId = $candidate
                $installedVersion = [string]$modKey.GetValue('Version')
            }
        } finally {
            $modKey.Dispose()
        }
        if ($targetId) { break }
    }
    if (-not $targetId) {
        $missing.Add($id)
        continue
    }
    $modSubKey = "$modsSubKey\$targetId"

    Write-Host "[*] $targetId" -ForegroundColor Yellow
    if ($targetId -ne $id) {
        Write-Host "  [note] restoring the backup of $id onto $targetId" -ForegroundColor DarkYellow
    }

    if ($installedVersion -ne $backup.version) {
        Write-Host "  [note] installed $installedVersion, backup is from $($backup.version)" -ForegroundColor DarkYellow
    }

    $options = [ordered]@{ Disabled = [int][bool]$backup.disabled }
    foreach ($name in $backup.options.Keys) { $options[$name] = $backup.options[$name] }

    $changes = Sync-RegistryValues -SubKey $modSubKey -Desired $options -Label 'mod' -Prune -Keep $DerivedModValues
    $changes += Sync-RegistryValues -SubKey "$modSubKey\Settings" -Desired $backup.settings -Label 'Settings' -Prune
    if ($changes -gt 0 -and $Apply) {
        $modKey = $hklm.OpenSubKey($modSubKey, $true)
        try {
            $modKey.SetValue('SettingsChangeTime', [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds(), [Microsoft.Win32.RegistryValueKind]::DWord)
        } finally {
            $modKey.Dispose()
        }
    }
    $totalChanges += $changes
}

if ($missing.Count -gt 0) {
    Write-Host ("[!] {0} mods in the backup are not installed; install them in Windhawk, then rerun:" -f $missing.Count) -ForegroundColor Red
    foreach ($id in $missing) {
        $from = if ($id -like 'local@*') { "create from $(Join-Path $ConfigDir "mods\$id.wh.cpp")" } else { "https://windhawk.net/mods/$id, or create local@$id in the editor from $(Join-Path $ConfigDir "mods\$id.wh.cpp")" }
        Write-Host ("      - {0} {1}: {2}" -f $id, $data.mods[$id].version, $from) -ForegroundColor Red
    }
}
if ($data.filtered -and $data.filtered.Count -gt 0) {
    Write-Host ("[*] {0} values were filtered on export (not restored):" -f $data.filtered.Count) -ForegroundColor DarkYellow
    $data.filtered | ForEach-Object { Write-Host "      - $_" -ForegroundColor DarkYellow }
}

if ($totalChanges -eq 0) {
    Write-Host '[*] Already matches the backup.' -ForegroundColor Green
} elseif ($Apply) {
    Write-Host "[*] Applied $totalChanges changes. Mod settings reload live; restart Windhawk for app settings." -ForegroundColor Green
} else {
    Write-Host "[*] Preview: $totalChanges changes. Rerun with -Apply from an elevated PowerShell 7 session." -ForegroundColor Yellow
}
