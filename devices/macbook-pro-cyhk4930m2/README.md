# MacBook Pro CYHK4930M2

## Device

| Item | Value |
| --- | --- |
| Hostname | `CYHK4930M2` |
| Model identifier | `Mac16,7` |
| Operating system at last change | macOS 27.2.1 (26B131) |

## Change log

Newest first. Each entry gives the rollback.

### 2026-12-05: stop AirPods opening Music

Connecting AirPods, or pressing play on them when nothing is playing, launched
Music. `com.apple.rcd` (the remote control daemon that handles play/pause from
AirPods and media keys) starts the default player in that case. Disabled it for
the logged-in user:

```sh
launchctl disable gui/$(id -u)/com.apple.rcd
launchctl kill SIGTERM gui/$(id -u)/com.apple.rcd   # "No process to signal": it was not running
```

Verified: `launchctl print-disabled gui/$(id -u)` lists `"com.apple.rcd" => disabled`.
The setting survives reboots. Not yet tested: whether connecting AirPods still opens Music.

**Possible side effects:** the keyboard play/pause key and AirPods tap controls
may stop controlling other players.

**Rollback:**

```sh
launchctl enable gui/$(id -u)/com.apple.rcd
```

Then log out and back in, or run
`launchctl kickstart gui/$(id -u)/com.apple.rcd`.

**Alternative if rollback is needed:** keep `rcd` enabled and install noTunes
(`brew install --cask notunes`), which quits Music whenever it launches. Set a
replacement player with
`defaults write digital.twisted.noTunes replacement "/Applications/Spotify.app"`;
its menu bar icon toggles blocking.
