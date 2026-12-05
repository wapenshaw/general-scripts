# Changelog

Notable changes to this personal workstation toolbox. Newest first.

## 2026-12-01

### Added

- **Windhawk backup** (`config/windhawk/`). `Export-WindhawkConfig.ps1` saves Windhawk's settings
  and every installed mod's enabled state, settings and source; `Import-WindhawkConfig.ps1` previews
  and, with `-Apply` (elevated), restores them onto mods installed from Windhawk. See
  `config/windhawk/README.md`.

## 2026-11-29

### Added

- **`Update-Bun`** (`powershell/functions/Update-Bun.ps1`, supports `-WhatIf`) runs
  `bun upgrade`, or Bun's installer when Bun is missing. It clears `PSModulePath` for the child:
  `bun upgrade` extracts with Windows PowerShell 5.1, which otherwise loads PowerShell 7's
  Archive module and fails with "Cannot find an overload for ExtractToDirectory".
- **More storage under `Z:\Packages`.** `config/env/development.json` adds `BUN_INSTALL`
  (Bun binary and globals in `bun/`), `DOTNET_CLI_HOME` (.NET global tools in
  `dotnet/.dotnet/tools`), `HF_HOME`, `PUPPETEER_CACHE_DIR` and `PLAYWRIGHT_BROWSERS_PATH`, with
  `bun/bin` and `dotnet/.dotnet/tools` on PATH. Existing .NET global tools must be reinstalled
  after the change; Hugging Face, Puppeteer and Playwright data can be moved as-is.
- **`Set-DevPackagePaths.ps1 -CleanPath`** also drops missing User PATH directories and the
  per-user tool directories now under the root (`~/.bun/bin`, `~/.dotnet/tools`, `~/go/bin`,
  `~/.cargo/bin`, WinGet's portable Bun).

## 2026-11-26

### Added

- **uv trusts the OS certificate store by default.** Behind TLS inspection (Zscaler) uv failed with
  `invalid peer certificate: UnknownIssuer` unless `--system-certs` was passed every time.
  `config/env/development.json` has a new `settings` section for plain User variables (not paths under
  `root`); `Set-DevPackagePaths.ps1` applies `UV_SYSTEM_CERTS=1` from it, and `zsh/zsh/exports.zsh`
  exports it for Linux and macOS. Exception: uv gives a non-empty `SSL_CERT_FILE`/`SSL_CERT_DIR`
  precedence over `UV_SYSTEM_CERTS`, so in Assurant shells (`work/exports.zsh` and
  `modules/work/01-exports.ps1` set `SSL_CERT_FILE`) uv trusts that CA bundle, not the native store.

## 2026-11-22

### Added

- **`Start-Wsl` / `Stop-Wsl`: keep WSL off until you start it.** WSL boots whenever anything calls
  `wsl.exe` (an editor, Docker Desktop, a tool such as Herdr). `Stop-Wsl` runs `wsl --shutdown`, then
  stops and disables `WSLService`, so a stray call fails with `Wsl/ERROR_SERVICE_DISABLED` instead of booting
  the VM. `Start-Wsl` sets the service to Manual, starts it and boots a distro. Both need an elevated shell
  and support `-WhatIf`; `Stop-Wsl -ShutdownOnly` leaves the service enabled.
- **`05-git-path.ps1`: PowerShell uses Git's real `git.exe`.** Git for Windows' `cmd\git.exe` is a
  launcher that starts the real binary, so each git call creates two processes. The module puts
  `ucrt64\bin` (or `mingw64\bin`) immediately before `Git\cmd` in the session PATH, after System32 so
  `curl` is unchanged. A user PATH entry cannot do this because `Git\cmd` is on the machine PATH.
  Interleaved A/B: 100 spawns 12.41 s with the launcher, 9.21 s with the real binary (26% faster).
- **Optional Herdr start folder.** `zsh/zsh/herdr.zsh` and `powershell/profile/modules/07-herdr.ps1`
  start terminals spawned by Herdr core in `HERDR_START_DIR` instead of the folder the app
  inherited from the focused pane (a Windows folder shows up as `/mnt/c/...` in WSL). Off by
  default: nothing happens unless `HERDR_START_DIR` is set.
- **ThinkPad P15v login, keyring and sleep record** (`devices/thinkpad-p15v-gen-1/`):
  GDM autologin with the oo7 keyring unlocked from a TPM-sealed systemd credential (keyring-only
  password, not the login password, because `--user` blobs decrypt for any same-UID process);
  `sudo` moved to `password-auth` so only the login and lock screens ask for a fingerprint; no
  sleep on AC at the greeter, in the session and on lid close, suspend on battery; why SSH cannot
  wake a suspended laptop and the Wake-on-LAN options.
- **`devices/` is one folder per device, split by topic.** `devices/<device>/README.md` holds the
  device facts and a table of contents; battery, login/keyring, fingerprint, sleep, BIOS runs,
  change logs, backup recovery and the like are separate files. TITAN's CPU, RTX 5080, HDR
  playback and search-indexer records live under `devices/titan/`; the RTX 5080 data files moved
  to `devices/titan/rtx-5080/data/`. The text was moved verbatim, not rewritten.

### Fixed

- **`cache-cold-compact` 0.3.2: no more state folder on the wrong drive.** The plugin took `HOME` before
  `USERPROFILE`. Under Git Bash `HOME` is an MSYS path (`/c/Users/<you>`), which Node resolves
  against the current drive, so a Claude session run from `D:` wrote its status-line state to
  `D:\c\Users\<you>\.claude\cold-compact\` instead of `C:\Users\<you>\.claude\cold-compact\`. On Windows
  the plugin now uses `USERPROFILE` whenever it is a drive path; macOS/Linux still use `HOME`.

## 2026-11-19

### Added

- **OpenAI Docs and xAI Docs MCPs are off by default.** `ai/mcp/servers.json` sets
  `defaultEnabled: false` for both: the Claude install drops them from `~/.claude.json`, the
  other clients get `enabled = false`, and omp (which imports those configs) stops loading them.
  `repo-knowledge` is now `externallyManaged`: `ai/setup.py` no longer removes or rewrites the
  entry its own installer registers (a Claude install used to delete it).
- **omp's browser tool opens a visible window.** `ai/config/omp/config.yml` sets
  `browser.headless: false`, so `browser.open` shows the page being driven (managed Chromium on
  Windows, the WebKit viewer on macOS). Pass `headed: false` per open, or use `/browser headless`
  on macOS, to hide it again. `ai/setup.py` keeps `browser.headless: true` on Linux (headless
  boxes and WSL have no display).
- **omp terminal title is the session label alone.** `ai/config/omp/extensions/title-label.ts`
  replaces omp's `π > <label>` title with `<label>` through `ctx.ui.setTitle`, re-applied on
  session start/switch, agent start/end, and idle `/rename`. `ai/setup.py` copies it to the omp
  extensions directory beside Herdr's managed extension. Restart running omp sessions to pick it up.
- **omp (oh-my-pi) installs and updates itself from every setup path.** omp has no winget or
  Homebrew package, so it stays on its official installer. `powershell/functions/Update-Omp.ps1`
  (`Update-Omp`, supports `-WhatIf`) installs it when missing, otherwise runs `omp update`.
  `Install-Workstation.ps1` runs it as a step; `Update-WinGetPackages.ps1` asks separately
  (default `n`) because the installer downloads and runs a script. On macOS/Linux,
  `ai/standalone-cli.zsh`, `linux/install.sh`, `linux-update.zsh` and `mac-update.zsh` install
  the prebuilt binary into `~/.local/bin` when missing, otherwise run `omp update`.
- **`powershell/system/Optimize-DevToolStartup.ps1`** (admin): puts Git for Windows' real
  `git.exe` ahead of the `Git\cmd` launcher in the Machine PATH and adds Defender process
  exclusions for git, rg, Git Bash and claude. Measured on TITAN: `git --version` 52.6 ms ->
  30.4 ms. Step 6 of `docs/FRESH-INSTALL.md`.
- **Device records**: TITAN i7-13700K undervolt and power limits (`devices/titan/cpu/`);
  iQOO 12 standby-drain cause corrected to Phone Link's keepalive to Link to Windows.

### Changed

- **omp shows thinking by default, on Windows and macOS/Linux.** `ai/config/omp/config.yml` now
  sets `hideThinkingBlock: false`, `omitThinking: false` and `expandThinkingBlocks: true`.
  `omitThinking` was the real blocker: it asks providers to send no thinking summary, so
  unhiding the block alone showed nothing. Verified headless against Sonnet 5.5: `omitThinking`
  true returned an empty thinking block, false returned summarized text. Sonnet decides per
  prompt whether to think, so simple prompts can still show none. The shared config is the one
  source for every platform, and `-Install` overwrites these three keys on each machine.
- **omp advisor and `task` subagents use far less Codex quota.** Measured over two days: the
  advisor made 374 `gpt-6.2-sol:high` requests (26M cached input tokens) for 13 notes, because
  `advisor.reviewMode: turn` reviews every tool round and the advisor investigates with its own
  `read`/`grep` calls; `task` subagents added 441 `gpt-6.1-terra:high` requests, and Codex then
  returned `usage_limit_reached`, which pauses the advisor until reset. `ai/config/omp/config.yml`
  now sets `advisor.reviewMode: agent-end` (one review per run), the `task` agent override to
  `gpt-6-luna:xhigh`, and `retry.fallbackChains.advisor:
  anthropic/claude-fable-5-2:medium`. Verified headless with Codex rate-limited: the advisor
  request failed on Codex and the review completed on Fable 5.2.
- **omp memory role uses `openai-codex/gpt-6-luna:xhigh` in every preset, not Copilot.** The
  shared config had `github-copilot/gpt-6-luna:xhigh`; Copilot is in `disabledProviders` and
  does not work on these machines, so the repo carries no `github-copilot` model entries.

### Fixed

- **omp `config.yml` stays hand-editable after `Install-AIConfig.ps1 -Install`.** `ai/setup.py`
  dumped YAML through ruamel's safe dumper defaults: leaf maps and lists in wrapped flow style,
  keys sorted. It now writes block style in source key order without line wrapping. Content is
  unchanged.

## 2026-11-08

### Changed

- **Claude auto-compact window 350k → 467k** (`CLAUDE_CODE_AUTO_COMPACT_WINDOW=467000`), so
  `cache-cold-compact`'s 75% handoff compaction lands at 350k, ahead of the engine's summary
  precompute (~358k) and threshold (~434k). The plugin's `minContextTokens` is now 100000 in
  the shared settings, so neither idle nor preemptive compaction touches contexts under 100k.

## 2026-11-07

### Added

- **`cache-cold-compact` 0.3.1: compacts ahead of the engine.** On Team/Enterprise accounts
  `cc-plugin-sec-default` passes `session.compact` past the plugin, so the engine's threshold
  compactions got the generic summary. The plugin now compacts with the handoff prompt at the
  end of a turn once context reaches `preemptPercent` (default 75%) of the auto-compact window,
  capped under the engine's own threshold; `0` turns it off.
- **`powershell/rtx-5080/`**: TITAN RTX 5080 tuning helpers (mVolt+ undervolt, XBAR,
  Afterburner V/F curve, tuning sweep, `nvidia-smi` load logging). Record in
  `devices/titan/rtx-5080/README.md`.
- **Device records**: iQOO 12, and MPC-HC HDR playback on TITAN
  (`devices/titan/hdr-playback.md`: DirectVobSub as subtitle renderer forced 8-bit NV12 and
  dropped HDR/Dolby Vision metadata).

### Changed

- **`cache-cold-compact`: `/handoff-compact` replaces the 0.2.1 deferral.** The command queues
  the compact and it runs at `turn.complete` or from a 2 s clock poll (up to 30 tries, ~60 s,
  instead of 5 tries over ~5 s), sharing one `compactWith()` path with the idle and preempt
  compactions.
- **Claude defaults aligned across TITAN, lanaya and santa.** Opus effort `medium`,
  `cleanupPeriodDays` 30, `advisorModel` fable, `askUserQuestionTimeout` never, 24-hour time,
  verbose, `worktree.baseRef` fresh, `dark-ansi` theme; plugins `frontend-design`
  (official marketplace) and `cc-plugin-you-should-know`. Dropped
  `CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL` and `ENABLE_LSP_TOOL`; the installer now removes
  them from existing installs.
- **Playwright MCP is on by default** for every client (`--disable playwright` to skip).

### Fixed

- **Status line on macOS/Linux survives Node upgrades.** `setup.py` wrote the install-time
  absolute node path (e.g. `~/.nvm/versions/node/v24.22.1/bin/node`) into the status-line
  command, so santa's status line died when nvm moved to Node 26. It now installs
  `statusline.sh`, which finds node (PATH, nvm default, Homebrew) each time it runs.

## 2026-11-06

### Fixed

- **`cache-cold-compact` 0.2.1: `/handoff-compact` runs again.** The host refuses
  `$.session.compact` from inside a `command.run` hook (the command holds the turn), so the
  command failed with `HooksError: ... called from a command.run hook`. It now queues the
  compact with `$.clock.after` to run once the command returns, retries while a turn is still
  settling, and reports the result as a toast.

## 2026-11-01

### Changed

- **Claude settings: tunables move to env.** The compact window and subagent cache TTL are
  set as `CLAUDE_CODE_AUTO_COMPACT_WINDOW=350000` and `CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL=5m`
  (env took precedence over `autoCompactWindow` / `subagentPromptCacheTtl` anyway). Subagents
  default to Haiku without `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`, so an agent's own model choice
  still applies. Model and effort stay settings: `CLAUDE_CODE_EFFORT_LEVEL` would lock `/effort`,
  and `ANTHROPIC_MODEL` keeps a `/model` pick from becoming the default. Opus defaults to high
  effort, `ENABLE_LSP_TOOL=1` everywhere, and `idleCompaction: false` leaves idle compaction to
  `cache-cold-compact`.
- **`setup.py` per-platform Claude env.** `--install` removes the retired keys (merging alone
  never drops them), sets `SHELL=/bin/zsh` only on macOS/Linux and
  `CLAUDE_CODE_USE_POWERSHELL_TOOL=1` only on Windows.

## 2026-10-30

### Added

- **`cache-cold-compact` 0.2.0: `/handoff-compact [emphasis]`** compacts now with the
  handoff-document prompt passed to `$.session.compact`, so it holds when another plugin's
  `session.compact` hook runs first and the plugin's own rewrite of `/compact` is skipped.
  Re-run `Install-AIConfig.ps1 -Install` / `install.sh --install` to deploy it.

## 2026-10-14

Homebrew (Linuxbrew) on WSL owns the standalone CLI tools; Python stays with uv and
Node with nvm.

### Added

- **`linux/install.sh --wsl`** — opt-in WSL provisioning step (skipped with a notice outside WSL;
  combine with `--skip-tools --skip-zsh` to run only this). Makes `/etc/wsl.conf` carry
  `[boot] systemd=true` and `[interop] appendWindowsPath=false`, and `[user] default` when it is
  unset: shows a diff, backs the file up, writes it with sudo, leaves every other key and comment
  alone, and is a no-op when already correct. Reports `generateResolvConf=false` without a
  nameserver in `/etc/resolv.conf`, and reads (never writes) the Windows-side `.wslconfig` for
  `sparseVhd`, `vmIdleTimeout` and `dnsTunneling`. Changes apply after `wsl --shutdown`.
- **`linux/Brewfile`** — bat, eza, fd, fzf, gh, git-delta, helm, hyperfine, jq, just, k9s,
  Azure kubelogin (tap), neovim, ripgrep, shellcheck, shfmt, starship, yq, zoxide. Documents
  what is deliberately not brewed (python, node, uv, terraform, rustup, go, kubectl/docker,
  bun, direnv, system tools). `azure/kubelogin/kubelogin` is Azure's AKS plugin; homebrew-core's
  `kubelogin` is an unrelated OIDC plugin that breaks AKS kubeconfigs.
- **`linux-update.zsh`** — Linux/WSL maintenance, the counterpart of `mac-update.zsh`: lists
  (`--system`: installs) apt/dnf updates; `brew update/upgrade/autoremove/cleanup/doctor`;
  rustup; `uv self update`, `uv python upgrade`, `uv tool upgrade --all`; keeps the Azure
  kubelogin tap shallow; `--bootstrap` applies the Brewfile, rustup, uv Python 3.14 and tools;
  `--cleanup` (apt/dnf cache and unused packages, journal, rotated logs, old `/tmp`, brew/uv/npm/pip
  caches; general Linux, never wipes the uv cache or deletes sockets), `--wsl` (WSL only:
  `sudo fstrim -av` so the VHDX can shrink, plus the Windows-side steps; the read-only WSL checks,
  disk usage, `no-aaaa` and `SSL_CERT_FILE`, also print on a plain run under WSL), `--deep` (also
  `~/.cache`, npx, Azure MCP extractions, old Claude versions, idle Copilot sessions; replaces
  the retired, deleted `~/cleanup.sh`), `--dry-run`. Checks that brew-owned tools resolve into Homebrew, flags leftover apt copies,
  brew python/node/bash/rust formulae and the wrong kubelogin, verifies PATH order (nvm node and
  `~/.local/bin` ahead of brew, brew ahead of `/usr/bin`), and runs WSL checks (disk, `no-aaaa`,
  `SSL_CERT_FILE`).

### Fixed

- **bash shells now see Homebrew.** bash never reads `~/.zsh`, so tools like `gh` were
  unreachable for agents that run bash (Copilot CLI) once their apt copies were gone.
  `linux/shell/brew.sh` (static, no `brew shellenv` fork; brew behind `$HOME` dirs, ahead of
  the system dirs) is deployed to `~/.config/shell/brew.sh` and sourced from `~/.profile` and
  `~/.bashrc` by `linux/install.sh` (also `--bash-only`). `linux-update.zsh` checks it.
  Processes started earlier keep their old PATH until restarted.

### Changed

- **Redeploying the zsh config is now safe.** `zsh/zsh/` carries what only the live `~/.zsh` had:
  the WSL `RES_OPTIONS=no-aaaa` DNS fix (`.zshenv`), the `/mnt/c/Windows` helper paths for
  `open`/`explore`/`clipcopy`/`clippaste` (`functions.zsh`) and the brew-behind-`$HOME` PATH step
  (`.zshenv`, re-applied in `.zprofile`). `zsh/install.sh --assurant` was verified in a throwaway
  `HOME`, then run for real; startup behavior (PATH, `RES_OPTIONS`, `SSL_CERT_FILE`, `sysup`,
  aliases, `CLAUDECODE` guards) is unchanged except nvm's node now leads PATH.
- **`linux/install.sh`** installs only system prerequisites natively (zsh, git, curl, build
  tools, direnv), then Homebrew and `linux/Brewfile`, the official uv/rustup/bun installers and
  uv's default Python 3.14. The apt tool catalog, the `batcat`/`fdfind` links and the mise,
  starship and zoxide fallback installers are gone.
- **`sysup`** (`zsh/zsh/aliases.zsh`) runs apt and then `brew update/upgrade/cleanup` on
  Linux; macOS is brew only.
- Deployed `~/.zsh/.zshenv` loads `brew shellenv zsh` ahead of the nvm/cargo/work blocks
  (guarded), then ends by moving brew behind everything under `$HOME` (nvm's node,
  `~/.local/bin`, cargo, bun, tfenv) and ahead of the system dirs, so brew cannot shadow uv's
  `python` or nvm's `node` even in child shells that inherit PATH. The repo `zsh/zsh/.zshenv`
  already carries its own brew block.

One auto-compact plugin, on by default in every session, with a handoff-document
summary and a status line segment.

### Changed

- **`cache-cold-compact`** now rewrites the instructions of every main-conversation
  compaction (engine threshold, `/compact`, its own timer) to a detailed handoff
  document brief (`hooks/handoff.ts`, tested); its own timed compaction passes the brief
  explicitly because a plugin's own `compact()` skips its own hook.
- **Status line** (`ai/wsl/claude/statusline.js`, `ai/config/claude/statusline.js`) shows
  `compact in 43m` / `compacting…` / `compact off` / `compacted 142k→18k`, read from
  `~/.claude/cold-compact/sessions/<session id>.json` written by the plugin; omitted when
  the plugin is not loaded.
- **`ai/wsl/claude/settings.json`** loads the plugin through `CLAUDE_CODE_PLUGIN_DIRS`
  (it was never loaded on WSL) and sets its options. The live plugin is
  `~/.claude/local-plugins/cache-cold-compact/`; `ai/config/claude/plugins/` holds a copy.

### Removed

- **keepwarm**, everywhere: the plugin, its marketplace, its `KEEPWARM_*` settings, its
  state directory and every reference in the WSL settings template and README. It pinged
  the prompt cache at its own interval while cache-cold-compact compacts at 55 minutes
  idle, so running both defeated the purpose of either.

## 2026-10-10

WSL cleanup and performance pass; agent shells no longer inherit interactive-only zsh
behavior. Full record in `docs/WSL-CLEANUP-2026-10-10.md`.

### Added

- **`docs/WSL-CLEANUP-2026-10-10.md`** — why the WSL2 vhdx grew to ~35 GB, what was cleaned,
  the fstrim + diskpart + sparse recipe, measured checkups, VS Code findings, and open items.
- **`TF_PLUGIN_CACHE_DIR`** in `zsh/zsh/work/exports.zsh` (directory created if missing) so
  Terraform shares one provider cache across projects.

### Changed

- **Agent shells stay POSIX-predictable.** When `CLAUDECODE` is set, `zsh/zsh/exports.zsh`
  skips `NO_clobber` and runs `unsetopt nomatch` (unmatched globs pass through literally), and
  `zsh/zsh/aliases.zsh` skips the `cp`/`mv`/`rm -i`, `cat=bat` and `eza` aliases. Interactive
  terminals are unchanged.

### Why

Claude Code replays a snapshot of the user's zsh config before every command, so noclobber,
`-i` aliases and zsh's abort-on-empty-glob made agent commands fail or silently do nothing.
Deployed `~/.zsh` files are copies of `zsh/zsh/`, so the fix lives here to survive a redeploy.

## 2026-10-05

- Fixed "fzf is not installed" in Herdr plugins after a reboot: a server started
  over SSH by a `herdr --remote` client runs a non-interactive `zsh -c`, which
  never read the Homebrew setup that lived only in `.zprofile`. Homebrew
  `shellenv` (Apple Silicon, Intel, Linuxbrew; guarded) now loads from
  `zsh/zsh/.zshenv`, `.zprofile` re-applies it after macOS `path_helper`, and
  `zsh/install.sh` verifies a minimal-environment `zsh -c` can find `brew`.
- `zsh/install.sh` no longer needs bash 4: it failed on macOS's stock bash 3.2
  (`local -A`), which is what a fresh Mac runs before Homebrew bash exists.
- The Herdr installer now installs the theme picker from `wapenshaw/herdr-theme-picker`
  (ref `go-side-by-side`, overridable via `HERDR_THEME_PICKER_REPO`/`_REF`) to get
  the Windows port. The plugin itself no longer guesses tool directories; the
  `.zshenv` change above is what keeps `fzf` visible.

## 2026-09-30

- Fixed Grok's Windows status-line startup by generating a native `.cmd` launcher
  and configuring its single path, avoiding inline command filename parsing.

- Imported portable Claude Code, Codex and Grok preferences and status lines into
  `ai/`, with one MCP registry generating native Windows/macOS definitions for
  all four clients. Reused OpenCode's existing plugin/skill payload, corrected its
  installer source paths and environment substitution, and switched its optional
  GitHub MCP to the official remote server. Login/session state stays local.

- Windows Node is managed by nvm v2 in link mode, pnpm is standalone, and uv owns
  Python interpreters and CLI environments. Removed mise from Windows setup.
- Added the desired `Z:\Packages` storage manifest, User-scope environment setup,
  private backups and explicit environment snapshot restore.
- PowerShell 7 uses one shared AllHosts profile for Windows Terminal and VS Code,
  with manifest-selected modules and setup-time plugin installation. Fixed the
  interactive VS Code `-NoExit -Command` startup path. Visual Studio activation
  is explicit via `vsdev`.
- Integrated these changes with the cross-platform bootstraps. Windows
  `-Assurant` aliases `-Work`; an omitted theme preserves existing Starship config.
- Documented migration, backups and shell troubleshooting in the
  [profile guide](powershell/profile/README.md) and
  [cleanup record](docs/POWERSHELL-SETUP-REVIEW.md).

## 2026-08-19

First-run installers for every OS, failsafe Cargo PATH, and Assurant as an
opt-in profile instead of a Linux default.

### Added

- **`macos/install.zsh`** — Mac first-run: install Homebrew if missing, curated
  CLI tools via `mac-update.zsh --bootstrap`, official rustup
  (`--no-modify-path`), then `zsh/install.sh` (personal by default).
- **`linux/install.sh`** — Linux first-run for Fedora (`dnf`) and
  Ubuntu/Debian/WSL (`apt-get`). Missing distro packages fall back to official
  user-level installers (mise, uv, starship, zoxide, rustup). A failed package
  does not abort the rest. No sudo → skip system packages, still try user-level
  tools. Then deploys zsh (personal by default).
- **`powershell/tools/Install-Workstation.ps1`** — Windows first-run: repair
  winget if needed, `Install-Essentials.ps1`, then `Install-Profile.ps1`. Drive
  layout / `Z:\Packages` still follow `docs/FRESH-INSTALL.md` steps 1–6.
- **Failsafe Cargo PATH** — zsh (`.zshenv` + `exports.zsh`) and PowerShell
  (`02-exports.ps1`) add the rustup bin dir only when `cargo` is executable
  (`~/.cargo/bin/cargo`, or `$CARGO_HOME\bin\cargo.exe` on Windows). Leftover
  `~/.cargo/env` after `rustup self uninstall` no longer keeps a dead directory
  on PATH. Interactive zsh places `~/.cargo/bin` after `~/.local/bin` and before
  Homebrew so rustup wins over a brew `rustc`.

### Changed

- **Personal is the default on every OS.** Assurant/Astra modules install only
  with `--assurant` (PowerShell: `-Assurant`). Runtime flags are
  `ZSH_ASSURANT=1` and `$env:PS_ASSURANT`. `--base` is the explicit personal
  profile.
- **`mac-update.zsh --bootstrap`** installs Xcode CLT / Homebrew when they are
  missing, then the curated brew list (now includes starship, mise, neovim, lf,
  bun) plus official rustup and uv Python 3.13.
- **README** is the multi-platform entry point (Mac / Linux / Windows), not
  Windows-only.

### Fixed

- **Windows winget repair** now downloads the official App Installer bundle to
  a temporary local file before calling `Add-AppxPackage`; the cmdlet is not
  given a remote URL directly.
- **Mac bootstrap status** no longer reports missing `uv` as a terminal
  failure before the requested bootstrap has had a chance to install it.
- **Windows orchestration status** resets and captures exit codes around each
  child script, so `-SkipPackages` cannot inherit an unrelated stale
  `$LASTEXITCODE` from the calling PowerShell session.

### Removed

- `--work`, `-Work`, `ZSH_WORK`, and `PS_WORK`. No compatibility aliases.

### Why

Rust was installed with rustup on macOS. The old hook sourced `~/.cargo/env`
whenever that file existed, so PATH could keep `~/.cargo/bin` after uninstall.
The repo is also the toolbox for Mac, Linux (zsh), and Windows (PowerShell 7) —
each OS needed its own first-run installer using brew / dnf / apt-get / winget,
and Assurant modules belong only on Assurant machines.
