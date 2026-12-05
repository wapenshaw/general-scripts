#requires -Version 7
<#
.SYNOPSIS
    Exports the installed Windhawk mods, their settings and Windhawk's own settings.

.DESCRIPTION
    Reads HKLM:\SOFTWARE\Windhawk (no elevation needed) and writes windhawk.json to
    -OutputDir, which defaults to config/windhawk in this repo. For every installed mod it
    records the version, the enabled state, any custom mod options and the full mod settings.
    Each installed mod's source (ModsSource\<id>.wh.cpp) is copied to mods/; sources of mods
    that are no longer installed are removed from there.

    Value names that look like credentials (token, secret, password, API key, auth) are not
    exported. They are listed in the JSON's "filtered" array.

.PARAMETER OutputDir
    Directory to write windhawk.json and mods/ into. Defaults to config/windhawk in this repo.
.PARAMETER DataDir
    Windhawk's data directory that holds ModsSource. Defaults to %ProgramData%\Windhawk.

.EXAMPLE
    PS> pwsh -File .\Export-WindhawkConfig.ps1
    PS> pwsh -File .\Export-WindhawkConfig.ps1 -OutputDir C:/tmp/windhawk

.NOTES
    Pair with Import-WindhawkConfig.ps1. See config\windhawk\README.md.
#>

[CmdletBinding()]
param(
    [string]$OutputDir = (Join-Path $PSScriptRoot '..\..\config\windhawk'),
    [string]$DataDir = (Join-Path $env:ProgramData 'Windhawk')
)

$ErrorActionPreference = 'Stop'

$RootSubKey = 'SOFTWARE\Windhawk'
# Values Windhawk derives from the mod's metadata or manages itself; installing the mod recreates them.
$DerivedModValues = @('LibraryFileName', 'Include', 'Exclude', 'Architecture', 'Version', 'SettingsChangeTime', 'Disabled')
$SecretPattern = '(?i)token|secret|passw(or)?d|api[-_.]?key|auth(?!or)'

$hklm = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
$rootKey = $hklm.OpenSubKey($RootSubKey)
if (-not $rootKey) {
    Write-Host "Windhawk is not installed (HKLM:\$RootSubKey is missing)." -ForegroundColor Red
    exit 1
}

$filtered = [System.Collections.Generic.List[string]]::new()

function Get-SortedNames {
    param([string[]]$Names)
    $sorted = [string[]]@($Names | Where-Object { $_ })
    [Array]::Sort($sorted, [StringComparer]::Ordinal)
    , $sorted
}

function Read-RegistryValues {
    param(
        [Parameter(Mandatory)] [string]$SubKey,
        [Parameter(Mandatory)] [string]$Label,
        [string[]]$Skip = @()
    )

    $values = [ordered]@{}
    $key = $hklm.OpenSubKey($SubKey)
    if (-not $key) { return $values }

    try {
        foreach ($name in (Get-SortedNames $key.GetValueNames())) {
            if ($name -in $Skip) { continue }
            if ($name -match $SecretPattern) {
                $filtered.Add("$Label\$name")
                continue
            }
            $kind = $key.GetValueKind($name)
            $data = $key.GetValue($name, $null, 'DoNotExpandEnvironmentNames')
            $values[$name] = switch ($kind) {
                'DWord' { [int]$data }
                'String' { [string]$data }
                default { throw "Unsupported registry value kind '$kind' at HKLM:\$SubKey\$name" }
            }
        }
    } finally {
        $key.Dispose()
    }
    $values
}

$modsSubKey = "$RootSubKey\Engine\Mods"
$modsKey = $hklm.OpenSubKey($modsSubKey)
$modIds = if ($modsKey) { Get-SortedNames $modsKey.GetSubKeyNames() } else { @() }

$mods = [ordered]@{}
foreach ($id in $modIds) {
    $modKey = $hklm.OpenSubKey("$modsSubKey\$id")
    try {
        if (-not $modKey.GetValue('LibraryFileName')) {
            Write-Warning "Skipping '$id': no LibraryFileName, so it is not an installed mod."
            continue
        }
        $mods[$id] = [ordered]@{
            version  = [string]$modKey.GetValue('Version')
            disabled = [bool]$modKey.GetValue('Disabled', 0)
            options  = Read-RegistryValues -SubKey "$modsSubKey\$id" -Label "mods\$id" -Skip $DerivedModValues
            settings = Read-RegistryValues -SubKey "$modsSubKey\$id\Settings" -Label "mods\$id\Settings"
        }
    } finally {
        $modKey.Dispose()
    }
}

$windhawkVersion = $null
$userProfile = Join-Path $DataDir 'userprofile.json'
if (Test-Path -LiteralPath $userProfile) {
    $windhawkVersion = (Get-Content -LiteralPath $userProfile -Raw | ConvertFrom-Json).app.version
}

$config = [ordered]@{
    windhawkVersion = $windhawkVersion
    app             = Read-RegistryValues -SubKey "$RootSubKey\Settings" -Label 'Settings'
    engine          = Read-RegistryValues -SubKey "$RootSubKey\Engine\Settings" -Label 'Engine\Settings'
    mods            = $mods
    filtered        = $filtered.ToArray()
}

$sourceDir = Join-Path $OutputDir 'mods'
New-Item -ItemType Directory -Force -Path $sourceDir | Out-Null
$jsonPath = Join-Path $OutputDir 'windhawk.json'
Set-Content -LiteralPath $jsonPath -Value ($config | ConvertTo-Json -Depth 6) -Encoding utf8NoBOM

foreach ($id in $mods.Keys) {
    $source = Join-Path $DataDir "ModsSource\$id.wh.cpp"
    if (Test-Path -LiteralPath $source) {
        Copy-Item -LiteralPath $source -Destination (Join-Path $sourceDir "$id.wh.cpp") -Force
    } else {
        Write-Warning "No source for '$id' at $source"
    }
}
Get-ChildItem -LiteralPath $sourceDir -Filter '*.wh.cpp' |
    Where-Object { ($_.Name -replace '\.wh\.cpp$', '') -notin $mods.Keys } |
    ForEach-Object {
        Remove-Item -LiteralPath $_.FullName
        Write-Host "  [del] stale source $($_.Name)" -ForegroundColor DarkYellow
    }

Write-Host ("[*] Exported {0} mods to {1}" -f $mods.Count, (Resolve-Path -LiteralPath $OutputDir)) -ForegroundColor Green
foreach ($id in $mods.Keys) {
    $state = if ($mods[$id].disabled) { 'disabled' } else { 'enabled' }
    Write-Host ("  {0} {1} ({2}, {3} settings)" -f $id, $mods[$id].version, $state, $mods[$id].settings.Count)
}
if ($filtered.Count -gt 0) {
    Write-Host ("[*] {0} values filtered as possible secrets (not exported):" -f $filtered.Count) -ForegroundColor DarkYellow
    $filtered | ForEach-Object { Write-Host "      - $_" -ForegroundColor DarkYellow }
}
