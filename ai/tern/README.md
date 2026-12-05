# Tern Setup

Portable settings for [Tern](https://stencil.so), the multiplexing terminal, set up to feel like
[Herdr](../herdr/README.md): the same `ctrl+a` prefix and pane/tab keys, the same Ayu Dark palette, and vertical tabs.

## Layout

```
ai/tern/
├── settings.json                                     # Tern's settings.json (only values changed from Tern's defaults)
├── themes/ayu-dark.css                               # Ayu Dark theme, colors taken from Herdr's [theme.custom]
└── Install-TernConfig.ps1 / Backup-TernConfig.ps1    # PowerShell 7 installer and backup
```

Tern's config folder is `%APPDATA%\Tern` on Windows, `~/Library/Application Support/Tern` on macOS,
`~/.config/tern` on Linux, or `$TERN_CONFIG_DIR` when set. Both scripts use it.

## Install

```powershell
pwsh -File ./ai/tern/Install-TernConfig.ps1 -WhatIf   # preview
pwsh -File ./ai/tern/Install-TernConfig.ps1
```

Keys in the repo's `settings.json` replace the live ones; settings that exist only on the machine are kept.
A differing live file is saved as `settings.json.bak-<timestamp>` first. Then run **Reload settings**
(Ctrl+Shift+F5) in Tern, or restart it.

## Back up

After changing settings in Tern, copy them back into the repo:

```powershell
pwsh -File ./ai/tern/Backup-TernConfig.ps1
```

A shell set to a full `pwsh.exe` path is saved as `pwsh`, which Tern finds on PATH on any machine.

## What the settings do

| Setting | Effect |
| --- | --- |
| `keymap: tmux`, `keymap_prefix: ctrl+a` | tmux-style prefix table on Herdr's `ctrl+a`; press it twice to send Ctrl+A to the program |
| `keybinds` | Herdr's keys: `prefix+h/j/k/l` and `ctrl+alt+h/j/k/l` focus panes; `prefix+p/n`, `ctrl+alt+←/→`, `ctrl+shift+alt+h/l/←/→` switch tabs; `ctrl+shift+alt+↑/↓` move to the previous/next tab across sessions (Herdr's workspaces); `prefix+t` / `alt+t` open the theme picker; `ctrl+=` / `ctrl+-` / `ctrl+0` zoom |
| `theme_dark: ayu-dark` | Custom theme from `themes/ayu-dark.css`; it also tightens the Spine chat's padding, gaps and rail gutter, and draws every rail marker (avatars, tool and step icons, section dots) as one 24px disc, with work rows 32px tall. Tern has no setting for either |
| `tabs: Vertical` | Tab list as a column on the left, grouped by session |
| `native_surfaces: true` | omp chats render as Tern's native chat view; turn **Native program surfaces** off in the palette for omp's own TUI, or run `PI_TUI_NATIVE=0 omp` for one session |
| `surface_chat: Spine`, `chat_width: Full`, `surface_fold_*`, `surface_diffs: Split` | omp chats as Tern's Spine view across the full pane width, with work and thinking folded and edits shown side by side |
| `pane_headers: Always`, `material: Solid`, `padding_x/y: 2` | Herdr-style pane title rows, an opaque flat window and minimal padding around terminal text |
| `copy_on_select: true` | Selecting terminal text copies it |
| `new_tabs: Home`, `start_folder: Z:\` | New tabs start in `Z:\`; a machine without that folder starts at home |

A running Tern keeps its settings in memory and writes the whole file back on its next settings change, dropping hand edits made meanwhile. Change settings in Tern itself (the palette or Settings), or edit `settings.json` only while Tern is closed.

Zooming saves `font_size`, so the last zoom level is also what gets backed up. Herdr's Memex and Radar
plugins and its previous/next agent keys have no Tern equivalent; Tern's `ctrl+alt+↑/↓` keep
Mission Control and Peek at tabs.
