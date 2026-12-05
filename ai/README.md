# Portable AI client setup

Claude Code, Codex, Grok CLI, OpenCode and oh-my-pi (`omp`) preferences, plus the Antigravity CLI (`agy`)
conversation-title script, are captured here for Windows, macOS and Linux. One [MCP registry](mcp/servers.json) produces each client's native
configuration. The [OpenCode package](opencode/README.md) provides
OpenCode preferences, plugin configuration and skills.

This is a personal configuration-and-instructions collection. Read
[AGENTS.md](AGENTS.md) before applying a requested personal or work setup; private
services, organization marketplaces, credentials and work-only instructions
remain local.

The [WSL reference profile](wsl/README.md) preserves the customized
Claude/Copilot/Herdr setup separately from the portable installer defaults.
Its scripts and settings are manual references, not deployed by `setup.py`.
Use that profile when configuring the WSL setup; do not replace the shared
`config/` profiles with machine-specific paths or overwrite unrelated live work
integrations.

## New machine

1. Follow the repo's platform bootstrap for shell tools, Node and uv. Install the
   AI client binaries separately. Python for these scripts is managed by uv.
2. Review the imported preferences under `config/`. They preserve this user's
   model, UI and permission choices, including Claude's `bypassPermissions`,
   Grok's `always-approve`, and OpenCode's `allow`. These are personal preferences,
   not a shared permission mode across clients.
3. Render first, then install using the commands below. The installer writes
   configurations and status lines; it does not invoke clients or authenticate.
4. Log into each client on the new machine. Restore desired plugins through that
   client's plugin manager; the [inventory](inventory.json) records observed names.
   Restart clients after configuration or environment changes.

### Windows (PowerShell 7)

```powershell
./ai/Install-AIConfig.ps1
./ai/Install-AIConfig.ps1 -Install
# Optional servers; GitHub requires GITHUB_PERSONAL_ACCESS_TOKEN in this environment
./ai/Install-AIConfig.ps1 -Install -EnableMcp github,playwright
# A subset of clients (claude, codex, grok, opencode, agy, omp)
./ai/Install-AIConfig.ps1 -Install -Clients claude,codex
```

### macOS / Linux

```bash
bash ./ai/install.sh
bash ./ai/install.sh --install
# Optional servers; GitHub requires GITHUB_PERSONAL_ACCESS_TOKEN
bash ./ai/install.sh --install --enable github playwright
bash ./ai/install.sh --install --clients claude codex
```

The same underlying command works on every OS:

```bash
uv run --no-project --python 3.14 ./ai/setup.py --install
```

Default rendering writes to gitignored `ai/generated/`. It uses repo preferences,
not the destination's live credentials. Inspect that directory before installing.
`--output` changes the render destination; `--home` changes the target home for
rendering/installation. To preview macOS from Windows, use
`--platform macos --home /Users/example`; never install for a different OS.

## Files and destinations

| Repo source | Destination | Handling |
| --- | --- | --- |
| `config/claude/settings.json`, `statusline.js` | `~/.claude/` | Merge preferences; resolve status-line path on target |
| `config/claude/plugins/<name>/` | `~/.claude/local-plugins/<name>/` | Copy; list in `env.CLAUDE_CODE_PLUGIN_DIRS`, keeping unmanaged entries |
| Generated Claude MCP definitions | `~/.claude.json` → `mcpServers` | Preserve account metadata and unknown servers |
| `config/codex/config.toml` | `~/.codex/config.toml` | Merge portable preferences and registry MCP entries |
| `config/codex/windows.toml` | Same Codex config, Windows only | Preserve imported Windows sandbox choice |
| `config/grok/config.toml`, `statusline.js` | `~/.grok/` | Merge preferences and registry MCP entries |
| `opencode/config/`, `package.json`, `skills/`, `themes/` | `~/.config/opencode/` | Reuse existing payload, merge main config and generated MCP entries |
| `opencode/agent-skills/` | `~/.agents/skills/` | Deploy shared agent skills |
| `plugins/<name>/` | Own `install.sh` (user level) | Cross-agent plugins: CLI + MCP server + shared skill, e.g. `repo-knowledge` |
| `mcp/servers.json` | All five native MCP formats (omp: `~/.omp/agent/mcp.json`) | One place to edit endpoint/command definitions |
| `mcp/templates/windows/`, `macos/` | Reference fragments | Generated skeletons; macOS form also works on Linux |
| `inventory.json` | Documentation only | MCP/plugin names from the original machine |
| `herdr/plugins/config/` | `<herdr config>/plugins/config/` | Radar and Memex plugin settings (Auto Title's `config.env` is synced from `herdr/config.env`); deployed by `herdr/install.sh` / `Install-HerdrConfig.ps1` |
| `config/antigravity/title.py` | `~/.gemini/antigravity-cli/title.py` + `settings.json` `title` block | The `agy` client: shows each conversation's real title in the terminal, Herdr and Radar. See [config/antigravity/README.md](config/antigravity/README.md); no MCP entries are rendered for it |
| `config/omp/config.yml` | `~/.omp/agent/config.yml`; an existing `config.yaml` is used instead only when `config.yml` is absent (OMP's lookup order) | Merge repo preferences over the live YAML, keeping unknown and local keys (repo wins on conflicts). Parsed as YAML 1.2 with ruamel.yaml, declared in `setup.py`'s inline metadata. The file is re-serialized, so YAML comments and key quoting are not preserved. Refresh the repo copy from the live file after changing settings in omp |
| `config/omp/extensions/*.ts` | `~/.omp/agent/extensions/` (or `$PI_CODING_AGENT_DIR/extensions/`) | Copied as-is; `title-label.ts` sets the terminal title to the session label alone (no `π >`), re-applied on rename; `context-tokens.ts` shows context used against the window (`300k/1M`) through the status line's `status` segment, right after the context bar. Herdr's managed `herdr-omp-agent-state.ts` in the same directory is not touched. Restart running omp sessions to pick up changes |
| `config/omp/RULES-personal.md`, `config/omp/RULES.md` | `~/.omp/agent/RULES.md` (or `$PI_CODING_AGENT_DIR/RULES.md`) | Installed as two marked blocks, `<!-- BEGIN/END ai-config: personal -->` (commits, no secrets, English, no push/CI unless asked) and `<!-- BEGIN/END ai-config: tool-selection -->` (steers models to `read`/`grep`/`glob`/`edit`/`write` instead of the shell forms the `bashInterceptor` rejects); rules outside the markers are local and left intact, and edits inside are overwritten on the next install. An identical unmarked copy is adopted in place, otherwise the block is appended; unbalanced markers stop the install. OMP loads it as an always-apply sticky rule sent with every request, subagents included (they drop `AGENTS.md`), so keep it short. Applies to new sessions |
| `config/omp/rules/*.md` | `~/.omp/agent/rules/` (or `$PI_CODING_AGENT_DIR/rules/`) | Copied as-is; listed by description (office documents, comments) and read on demand. Project files keep only project-specific rules |
| `herdr/memex/config.toml` | `~/.memex/config.toml` | Local indexing and resume settings (macOS/Linux; Memex has no Windows build); deployed by `herdr/install.sh` |
| `herdr/wsl/` | Manual WSL Herdr overlay | Ayu Dark config, Radar layout and recovery patches; see [herdr/wsl/README.md](herdr/wsl/README.md) |
| `tern/settings.json`, `tern/themes/*.css` | `<Tern config>/settings.json`, `<Tern config>/themes/` | Tern terminal set up like Herdr (keys, Ayu Dark, vertical tabs); repo keys merged over the live file by `tern/Install-TernConfig.ps1`, refreshed by `Backup-TernConfig.ps1`. See [tern/README.md](tern/README.md) |
| `wsl/` | Manual WSL Claude/Copilot references | Apply requested settings with `AGENTS.md`; not part of the portable installer |

Environment overrides `CLAUDE_CONFIG_DIR`, `CODEX_HOME`, `GROK_HOME`,
`XDG_CONFIG_HOME` and `PI_CODING_AGENT_DIR` are respected during normal setup. A custom `CLAUDE_CONFIG_DIR`
also places Claude's `.claude.json` inside that directory. Explicit `--home`
ignores these overrides to make relocation predictable.

Install merges imported preferences while preserving unknown settings. Managed
registry server names are replaced completely, preventing stale headers/commands
from surviving a server migration. Unknown MCP servers remain. Disabled servers
are marked `enabled=false` in Codex/Grok/OpenCode/omp; Claude's disabled managed entries
are removed because it has no equivalent server flag. omp's `enabledProviders` is removed
on install: since omp 19.3 it no longer loads `~/.claude` and only triggers a migration prompt.
TOML comments/formatting are not preserved when its configuration is rewritten.

Before any changed destination is written, the entire change plan is backed up
under `~/.local/state/ai-config/backups/<timestamp>/`. `files.json` records each
destination, whether it existed and its numbered original copy. These are private
backups and may contain pre-existing credentials; keep them outside version control.
Restore a numbered copy to its recorded path to undo an overwrite, or remove a file
whose recorded `existed` value is false. Installation skips identical files.

## OMP compaction for Copilot and Claude

These are local profile settings, not portable installer defaults. In
`~/.omp/agent/config.yml`, use `compaction.modelThresholds` with `f`-prefixed
token counts for fixed triggers. Keep the standard Copilot GPT selectors.
For Claude on Copilot, select `claude-haiku-5.5`, `claude-sonnet-5.5-1m`, and
`claude-opus-5.5-1m` for 1M windows. OMP's `-1m` selectors are local catalog
variants that send the same upstream model IDs; without them, OMP uses 328K
for Copilot Sonnet and Opus 5.5.

| Target | Use it for | What to watch |
| --- | --- | --- |
| 250K (`f250000`) | Copilot GPT-6 Luna and GPT-6.1 Terra | A buffer below their 272K input pricing cutoff. |
| 350K (`f350000`) | Copilot GPT-6.2 Sol and Astra | Requests above 272K input use long-context rates even though OMP reports a 400K total window. |
| 400K (`f400000`) | Direct Anthropic Claude and the 1M Copilot Claude variants | Copilot Haiku 5.5 uses long-context rates above 100K input; this trigger does not keep it in the default pricing tier. If a smaller route is selected, OMP can fall back to an earlier reserve-based trigger. |

Check the saved policy with `omp config get compaction.modelThresholds --json`
and the effective trigger for an individual model in `/models`. Idle compaction
is separately eligible at 100K on this policy, with the existing 50-minute
fallback delay. A trigger is not a hard prompt or spending cap.

For usage-based Copilot Enterprise, compare actual input, output, and cache
usage in the GitHub billing dashboard against the
[Copilot pricing tiers](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing).
[GitHub AI Credits](https://docs.github.com/en/copilot/concepts/billing-and-usage/organizations-and-enterprises/billing)
meter token usage at 1 credit = $0.01 USD. Copilot Enterprise draws from the
shared pool first; any paid overage follows the enterprise's spending policy.

## Claude Code local plugins

`config/claude/plugins/` holds function-hook plugins (Claude Code mods). Install
copies each folder to `~/.claude/local-plugins/` and points
`CLAUDE_CODE_PLUGIN_DIRS` in `settings.json` at them, so every new session loads
them without a marketplace. Check one with `claude plugin validate <folder>`.
Options go under `pluginConfigs.<name>.options` in `settings.json`.

| Plugin | What it does |
| --- | --- |
| `cache-cold-compact` | Compacts an idle session shortly before its prompt cache goes cold, so the next prompt re-caches a summary instead of the whole transcript. **Every** compaction (this one, the engine's threshold, `/compact`) is rewritten to write a detailed handoff document (`hooks/handoff.ts`); text typed after `/compact` is kept as extra emphasis. `/handoff-compact [emphasis]` compacts with the handoff prompt passed explicitly, for when another plugin's `session.compact` hook runs first and stops the rewrite (a managed `cc-plugin-sec-default` does this); the host refuses a compact from inside a command, so it queues the compact for just after the command returns and reports the result as a toast. `/cold-compact` shows state; `/cold-compact off` pauses it for the session. Writes its state to `~/.claude/cold-compact/sessions/<session id>.json` for the status line (`compact in 43m` / `compacting…` / `compact off` / `compacted 142k→18k`; no file means not loaded). Options: `ttlMinutes` (60; set 5 on the 5-minute cache), `leadMinutes` (5), `minContextTokens` (50000; the repo settings set 100000), `preemptPercent` (75; with `CLAUDE_CODE_AUTO_COMPACT_WINDOW=467000` it compacts at 350k), `showStatus` (true; pins a second countdown under the prompt, set false when the status line already shows it). The live copy is `~/.claude/local-plugins/cache-cold-compact/`; the folder here is a copy of it. |

## Shared MCPs

| MCP | Default | Requirement / origin |
| --- | --- | --- |
| Context7 | Enabled | Imported from Grok/OpenCode; optional `CONTEXT7_API_KEY` for higher limits |
| Microsoft Learn | Enabled | Imported from Grok; public documentation endpoint |
| OpenAI Docs | Disabled | Public documentation endpoint; `--enable openai-docs` |
| xAI Docs | Disabled | Imported from Grok; public documentation endpoint; `--enable xai-docs` |
| Playwright | Enabled | Node/npx required; `--disable playwright` to skip. Gets `PLAYWRIGHT_BROWSERS_PATH` (`passEnv`) so browsers stay in the configured store |
| GitHub | Disabled | `--enable github`; `GITHUB_PERSONAL_ACCESS_TOKEN` required |
| repo-knowledge | Not managed | Local stdio server from [plugins/repo-knowledge](plugins/repo-knowledge/README.md); its `install.sh` registers it with each client, and the setup script neither renders nor removes that entry (`externallyManaged`). `--enable repo-knowledge` writes it for clients the plugin does not cover |

`--enable` and `--disable` override registry defaults for that invocation. To make
selection persistent across reinstalls, edit `defaultEnabled` in the registry.
Context7's optional header is omitted at render/install time if its environment
variable is absent. Secrets are never embedded: tokens and headers stay as
environment references. The exception is a stdio server's `passEnv` list
(non-secret paths only): MCP hosts can start stdio servers with a reduced
environment, so install writes this machine's value of each listed variable into
the server's `env` (OpenCode: `environment`), skipping unset ones; tracked
templates show `${VAR}` references.

GitHub now uses the [official remote MCP](https://github.com/github/github-mcp-server),
replacing the older npm server in the previous OpenCode payload. Authentication
stays in the client environment. MCP access remains subject to account permissions.
Windows stdio templates launch npx through `cmd.exe /d /c`; macOS/Linux launch npx
directly. npm packages download on first MCP startup, not during config rendering.

Each client needs its own OAuth login for OAuth-backed servers. Grok can also
discover Claude's MCPs and plugin-provided MCPs; inspect its server list to avoid
duplicate connections. Shared names align explicit entries; plugins/account
connectors are not guaranteed to expose the same tools across all clients.

The Claude default fragment includes only enabled servers. The full skeleton is
the registry; enable additional entries there or regenerate with `--enable`.

```bash
# Regenerate tracked MCP fragments after changing the registry
uv run --no-project --python 3.14 ./ai/setup.py --write-templates
```

## Secrets, local paths and plugins

- `.env.example` documents variable names; scripts do not load `.env` files.
  Put real secrets in your OS credential tooling or private environment setup.
- No `auth.json`, Claude credentials, MCP OAuth state, account databases, session
  history, project trust, browser pipe identifiers or app-managed binary paths
  were imported.
- Codex's `node_repl`, notification command and marketplace cache paths are
  managed by its desktop app and must be regenerated there on the new machine.
  Existing destination values are preserved; this package does not reconstruct them.
- Codex's enabled plugin identifiers and Grok's enabled plugins are inventory,
  not blindly enabled on a new installation. Account-specific Grok `user/<id>/...`
  identifiers and Claude's synced skill/plugin buckets are not portable payloads.
- Claude/Grok status lines use the imported JavaScript, Node and Git. Paths are
  generated per machine; Node must be available in the environment launching them.
  Grok on Windows uses a generated `.cmd` launcher to avoid error 123 when it
  treats an inline command as a filename. See [Grok status-line troubleshooting](config/grok/README.md).
- OpenCode no longer forces Windows `pwsh` on every OS. Provider/model/plugin
  preferences stay in its existing payload; provider login stays local.

## Refreshing the preference snapshot

```bash
uv run --no-project --python 3.14 ./ai/import_local.py
```

This importer targets the observed default Windows home layout for all four
clients, allowlists personal settings, captures the two status-line scripts and
records MCP/plugin names. It does not discover every project's configuration or
export arbitrary custom servers. Review the diff after refreshing. OpenCode's
observed MCP definitions are normalized to environment references; an unhandled
literal credential in the main config stops import. Add shared MCP definitions to
the registry deliberately. The existing OpenCode plugin payload matched the live
files at the initial review and was retained. Five custom OpenCode themes were
also imported and are deployed alongside that payload.

## Client checks and references

After installation and login, inspect `claude mcp list`, `codex mcp list`,
`grok mcp list` and `opencode mcp list`; use each client's UI to authenticate when
needed. Config generation does not verify network access, model availability or
MCP tools. The initial review imported preferences and generated templates without
changing the active clients or running integration tests.

- [Claude Code MCP configuration](https://code.claude.com/docs/en/mcp)
- [Codex MCP configuration](https://developers.openai.com/codex/mcp)
- [OpenCode MCP configuration](https://opencode.ai/docs/mcp-servers/)
- [OpenCode environment substitution](https://opencode.ai/docs/config/)
- Grok's installed primary documentation: `~/.grok/docs/user-guide/07-mcp-servers.md`
  and `26-config-reference.md`; the inspected CLI supports `${VAR}` in MCP fields.
