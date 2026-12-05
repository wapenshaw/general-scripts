# CLAUDE.md

Personal Windows 11 post-install + dev-environment toolbox. No build system, no tests, no package manager — just scripts and config payloads. Single branch: `master`.

## Authoritative guides

- **Repo conventions & architecture**: [`.github/copilot-instructions.md`](.github/copilot-instructions.md) — read this first.
- **Fresh install playbook**: [`docs/FRESH-INSTALL.md`](docs/FRESH-INSTALL.md) — 10-step ordered bootstrap.
- **Portable AI clients and shared MCPs**: [`ai/README.md`](ai/README.md) — preferences, native config generation and private backup/install flow.

## Layout

- `powershell/` — runnable utilities: `profile/` (install + startup, modular `modules/` with ordered `NN-name.ps1` files + `work/` for work mode, `Register-ProfileFunctions.ps1` lazy-loads `functions/`), `system/` (registry/network/shutdown), `tools/` (daily helpers), `diagnostics/` (probes), `functions/` (profile-loaded helpers + short aliases), `rtx-5080/` (TITAN GPU tuning via mVolt+, load logging; record in `devices/titan/rtx-5080/README.md`)
- `zsh/` — modular macOS/Linux/WSL zsh config; `install.sh` deploys to `~/.zsh`
- `macos/`, `linux/` (incl. `Brewfile`), `mac-update.zsh`, `linux-update.zsh` — platform bootstraps and Mac/Linux(WSL) maintenance; Windows bootstrap is `powershell/tools/Install-Workstation.ps1`
- `config/env/` — desired development storage manifest (`development.json`), directory documentation and historical environment snapshots
- `config/ssh/` — Windows SSH client config: `config` (git key aliases, includes `config.d/hosts`) and `config.d/hosts` (remote machines, used by VS Code Remote-SSH); deployed by `powershell/tools/Install-SshConfig.ps1`
- `config/windhawk/` — Windhawk backup: `windhawk.json` (app/engine settings, installed mods with enabled state and settings) and `mods/*.wh.cpp` sources; `powershell/tools/Export-WindhawkConfig.ps1` writes it, `Import-WindhawkConfig.ps1` restores settings (`-Apply`, elevated)
- `ai/` — portable AI workspace and client configs: Claude (incl. local plugins in `ai/config/claude/plugins/`), Codex, Grok, OpenCode (`ai/opencode/`), Herdr (`ai/herdr/`), Tern terminal settings and themes (`ai/tern/`), status lines, and shared MCP registry; uv-managed Python generates Windows/macOS client configs
- `starship/`, `fonts/`, `windows-terminal/`, `extensions/`, `icons/` — config/asset payloads
- `registry-tweaks/` — paired `dos/` + `undos/` `.reg` files
- `er605-openwrt/` — TP-Link ER605 v2 `rigwarl` (OpenWrt switch + Tailscale router): docs and router-side setup scripts

## Validate before committing

```powershell
# All PowerShell scripts parse cleanly
pwsh -NoProfile -Command '$f=$false; Get-ChildItem ./powershell -Recurse -Filter *.ps1 | ForEach-Object { $t=$null;$e=$null; $null=[System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if($e){$f=$true;$e|Format-List} }; if($f){exit 1}'
```

```bash
sh -n ./er605-openwrt/*.sh ./er605-openwrt/homewatch/*.sh
bash -n ./zsh/install.sh ./linux/install.sh
zsh -n ./macos/install.zsh ./mac-update.zsh ./linux-update.zsh
zsh -n ./zsh/zsh/.zshenv ./zsh/zsh/.zprofile ./zsh/zsh/.zshrc ./zsh/zsh/*.zsh ./zsh/zsh/work/*.zsh
```

## Conventions (short)

- PowerShell: `Verb-Noun` PascalCase, approved verbs from `Get-Verb`, comment-based help at top.
- Admin scripts: `#requires -RunAsAdministrator` or explicit principal check — match the file you edit.
- New reusable functions go in `powershell/functions/*.ps1`; startup configuration goes in ordered `powershell/profile/modules/` files. Both ConsoleHost and VS Code use AllHosts.
- Registry tweaks: always add matching `dos/` + `undos/` pairs.
- Zsh module order matters (history/exports/completion/fzf/tools → aliases/functions/bindings/plugins → `fast-syntax-highlighting` last → starship init).
- Export/Import-Env strips `*TOKEN*`, `*SECRET*`, `*AUTH*`. Azure creds → gitignored `~/.zsh/work/az.env`.
- Commit scopes: `powershell`, `zsh`, `docs` and similar areas (`feat(powershell):`, `fix(zsh):`, `docs:`).
