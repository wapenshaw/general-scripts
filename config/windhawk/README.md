# Windhawk

Backup of the [Windhawk](https://windhawk.net) mods installed on the main workstation.

- `windhawk.json`: Windhawk's app and engine settings, and for each installed mod its version,
  enabled state, custom mod options (`options`) and full settings.
- `mods/<id>.wh.cpp`: the source of each installed mod at the backed-up version.

## Back up

```powershell
pwsh -NoProfile -File ./powershell/tools/Export-WindhawkConfig.ps1
```

Run it after changing mods or settings in Windhawk, then commit. It reads
`HKLM:\SOFTWARE\Windhawk` and `%ProgramData%\Windhawk\ModsSource` without elevation,
rewrites `windhawk.json`, and removes sources of mods that are no longer installed.
Value names that look like credentials (token, secret, password, API key, auth) are skipped
and listed in `filtered`.

## Restore

1. `winget install RamenSoftware.Windhawk`
2. Install each mod listed in `windhawk.json` from Windhawk's UI (`https://windhawk.net/mods/<id>`).
   Windhawk compiles mods itself, so the script cannot install them. For a mod that is no
   longer published, or to pin an older version, create a new mod in Windhawk's editor from
   `mods/<id>.wh.cpp` and compile it. Windhawk registers editor-created mods as `local@<id>`;
   Import restores the backup of `<id>` onto `local@<id>` when only that is installed (and the
   reverse), so keep the `@id` line in the source header unchanged.
3. Preview, then apply from an elevated PowerShell 7 session:

```powershell
pwsh -NoProfile -File ./powershell/tools/Import-WindhawkConfig.ps1
pwsh -NoProfile -File ./powershell/tools/Import-WindhawkConfig.ps1 -Apply
pwsh -NoProfile -File ./powershell/tools/Import-WindhawkConfig.ps1 -Mod taskbar-dock-animation -Apply
```

Import sets each installed mod's enabled state, options and settings, and removes settings that
are not in the backup (except credential-like names). It lists mods that are not installed yet
and notes version differences. `-Apply` first saves `reg export HKLM\SOFTWARE\Windhawk` under
`%LOCALAPPDATA%\PowerShellSetup\windhawk-backups\`. Mod settings reload live; restart Windhawk
for app settings. `-SkipAppSettings` restores mods only.

## Notes

- `taskbar-dock-animation` uses `ExcludeSystemButtonsMode = 3` (animate apps only). On Windows 11
  26H2 the system tray sits in the taskbar's button list, and mode 0 animates the tray
  ([windhawk-mods#8151](https://github.com/ramensoftware/windhawk-mods/issues/8151)).
