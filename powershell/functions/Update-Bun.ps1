<#
.SYNOPSIS
    Installs Bun when it is missing, otherwise updates it with `bun upgrade`.

.DESCRIPTION
    Bun lives in $env:BUN_INSTALL\bin (Z:\Packages\bun\bin, set by
    config/env/development.json) and updates itself. It is not a WinGet package
    here: WinGet's portable install could not upgrade it in place.

    `bun upgrade` extracts the download with Windows PowerShell 5.1. Started
    from PowerShell 7, 5.1 inherits PSModulePath, loads PowerShell 7's
    Microsoft.PowerShell.Archive and fails with "Cannot find an overload for
    ExtractToDirectory". PSModulePath is cleared for the child and restored
    afterwards, so 5.1 rebuilds its own default module path.

    A missing Bun is installed by running https://bun.sh/install.ps1 in a child
    Windows PowerShell; the installer honours BUN_INSTALL.

    Returns $true on success and $false on failure. Supports -WhatIf.

.EXAMPLE
    PS> Update-Bun

.EXAMPLE
    PS> Update-Bun -WhatIf
#>

function Update-Bun {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([bool])]
    param()

    # Sessions started before BUN_INSTALL was set still see the old environment.
    $installDir = @($env:BUN_INSTALL, [Environment]::GetEnvironmentVariable('BUN_INSTALL', 'User'), (Join-Path $HOME '.bun')) |
        Where-Object { $_ } | Select-Object -First 1
    $bunExe = Join-Path $installDir 'bin\bun.exe'
    $exists = Test-Path -LiteralPath $bunExe -PathType Leaf
    $action = if ($exists) { 'bun upgrade' } else { 'Install Bun (irm https://bun.sh/install.ps1 | iex)' }
    if (-not $PSCmdlet.ShouldProcess($bunExe, $action)) { return $true }

    $savedModulePath = $env:PSModulePath
    $savedBunInstall = $env:BUN_INSTALL
    try {
        $env:PSModulePath = $null
        $env:BUN_INSTALL = $installDir
        $global:LASTEXITCODE = 0
        if ($exists) {
            & $bunExe upgrade | Out-Host
        } else {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command 'irm https://bun.sh/install.ps1 | iex' | Out-Host
        }
    } finally {
        $env:PSModulePath = $savedModulePath
        $env:BUN_INSTALL = $savedBunInstall
    }

    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $bunExe -PathType Leaf)) {
        Write-Warning "Bun $(if ($exists) { 'upgrade' } else { 'install' }) failed (exit $LASTEXITCODE); expected $bunExe"
        return $false
    }

    Write-Host "bun: $(& $bunExe --version)"
    return $true
}
