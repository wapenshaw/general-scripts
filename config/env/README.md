# Development environment

`development.json` is the desired configuration. `paths.json` documents the layout;
`snapshots/` contains historical recovery data and is not used by setup.

```powershell
pwsh -NoProfile -File ./powershell/profile/Set-DevPackagePaths.ps1 -WhatIf
pwsh -NoProfile -File ./powershell/profile/Set-DevPackagePaths.ps1
pwsh -NoProfile -File ./powershell/profile/Install-NodeToolchain.ps1
```

The default root is `Z:\Packages`. Override with `-Root` or edit the manifest.
Settings use User scope; dependencies and caches are available to terminals, IDEs
and scripts without running a shell profile. Node belongs to nvm v2, Python to uv,
and pnpm uses a standalone binary and global `config.yaml`. Corepack is not enabled.
The npm cache is also written to `~/.npmrc`, because MCP clients launch `npx` servers
with a reduced environment that drops `NPM_CONFIG_CACHE`.

The manifest covers Cargo/Rustup, Go, Gradle, Maven, npm, pnpm, pip, uv, Poetry,
NuGet, Bun (binary, globals and cache), .NET global tools (`DOTNET_CLI_HOME`),
Hugging Face, Puppeteer, Playwright and TorchInductor storage. Runtime directories and installed packages
are persistent data; use each manager's cache command to clear disposable data.
Vendor-managed IDEs and system SDKs retain their supported installation locations.

`settings` holds plain User variables that are not paths, such as `UV_SYSTEM_CERTS=1` (uv trusts the
OS certificate store, so TLS-inspecting proxies work without `--system-certs`). uv ignores it when
`SSL_CERT_FILE` or `SSL_CERT_DIR` is non-empty; the Assurant work profile sets `SSL_CERT_FILE`, so
work shells use that CA bundle instead.

`-CleanPath` removes legacy pyenv/mise and persisted Visual Studio developer-shell
PATH additions, missing directories, and per-user tool directories now under the
root (`~/.bun/bin`, `~/.dotnet/tools`, `~/go/bin`, `~/.cargo/bin`). `-RemoveMachineDuplicates` requires elevation and removes only
matching or empty managed Machine variables and missing nvm paths. Other machine
settings, secrets and application settings are retained. Changes and previous
registry value types are saved under `%LOCALAPPDATA%\PowerShellSetup`.
`JAVA_HOME` is preserved unless `-JavaHome <installed-JDK>` is provided explicitly.

## Backups

Export writes sanitized snapshots outside the repo by default:

```powershell
./powershell/tools/Export-Env.ps1
./powershell/tools/Export-Env.ps1 -IncludeMachine  # elevated
```

Do not use historical captured PATH as fresh-install configuration. For deliberate
recovery, supply a directory containing `user.json` and optionally `system.json`:

```powershell
./powershell/tools/Import-Env.ps1 -ConfigDir C:/path/to/export -MergePath
./powershell/tools/Import-Env.ps1 -ConfigDir C:/path/to/export -MergePath -Apply
```

Import previews unless `-Apply` is passed and saves a pre-import snapshot before
writing. Review exported data before sharing it: name-based secret filtering
cannot identify credentials hidden inside an arbitrary value.

See [the PowerShell setup guide](../../powershell/profile/README.md) for profile
installation, plugin controls, developer-shell activation and connectivity diagnostics.
