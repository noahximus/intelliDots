# Spaceman as a session alternative

AeroSpace starts at login. Use `wm` in a terminal to change who manages windows for this session.

```sh
wm status
wm use spaceman
wm use aerospace
```

Switching can rearrange open windows. Each manager maintains its own layout history. Switching back does not promise an exact snapshot of the previous layout.

## Installation

On an Apple silicon Mac with macOS 14 or newer, add `--pick anomaly-spaceman` to the normal intelliDots installation. No profile selects it by default. The [anomaly-spaceman cask](https://formulae.brew.sh/cask/anomaly-spaceman) is the window manager. The plain `spaceman` cask is an unrelated menu bar utility.

For an existing intelliDots setup with AeroSpace, run these from the repository root to install only the alternative and link the local tools.

```sh
brew install --cask anomaly-spaceman
stow --dir=essentialDots --target="$HOME" --no-folding local
wm status
```

The utility uses the standard /Applications bundles, the AeroSpace CLI on PATH, and /usr/bin/python3 from Apple's command line tools. It uses the default Spaceman paths. Leave `SPACEMAN_CONFIG` and `SPACEMAN_APPLICATION_SUPPORT` unset.

## First switch

1. Run `wm use spaceman`. The utility checks the configuration before disabling AeroSpace. It copies [config.toml](config.toml) to `~/Library/Application Support/Spaceman/config.toml` only when missing. Existing settings stay intact. Spaceman rewrites its own file when settings change, so this is a starter copy rather than a Stow link.
2. If macOS asks for Accessibility access, grant it to Spaceman and finish the setup tour. On macOS 27.3+ the permission appears under System & App Protection Override. Clear **Launch at Login**. Choose **Skip** to avoid the proposed workspace arrangement or **Arrange & start** to use it. The command waits up to three minutes for tiling. Ctrl-C cancels setup and requests a safe return if AeroSpace was active.
3. Check `wm status`. During a Spaceman session, AeroSpace stays open but disabled. The switcher turns off Spaceman's login item if the agent reports it enabled. It never edits AeroSpace's login configuration. If a warning appears, verify Login Items in System Settings before logging out.

## Controls

| Keys | Spaceman action |
| --- | --- |
| ⌥1–9 or ⌥B/E/M/N/P/S/T/V | Switch workspace. Add ⇧ to send the focused window. Repeating a switch cycles windows. |
| ⌥H/J/K/L | Focus left/down/up/right. Add ⇧ to move or nest. |
| ⌥Tab or ⌥⇧Tab | Previous workspace or move workspace to next display |
| ⌥⇧Space | Flip the root split |
| ⌥⌃Space | Float or retile |
| ⌥− or ⌥= | Resize the current split in 50-point steps |
| ⌥⌃B | Balance the current split |
| ⌥⇧F | Toggle the workspace fullscreen stack |

The starter keeps the 15-point gaps, uses Columns, leaves trackpad swipes to macOS and keeps the experimental focus border off for JankyBorders. Workspace 10 still exists with its default number shortcuts unbound. Every configured app routes all matching windows. N accepts both ChatGPT bundle IDs. E and V are manual destinations. The AeroSpace accordion, modal bindings and app-launch commands remain specific to AeroSpace.

## Return and recovery

Run `wm use aerospace` before removing Spaceman. The utility requests a pause and waits for a confirmed idle, paused state before quitting the agent. It checks for remaining parked windows before enabling AeroSpace. A failed Spaceman startup follows the same return path if AeroSpace was active.

If restoration stalls, leave Spaceman running, visit any other macOS Spaces that might contain hidden windows and retry `wm use aerospace`. If Spaceman crashed with parked windows, use `wm use spaceman` to let it recover first. Do not delete its state directory or force quit a restoring agent. See [Spaceman recovery](https://github.com/anomalyco/spaceman/blob/dev/docs/recovery.md) and [AeroSpace enable](https://nikitabobko.github.io/AeroSpace/commands#enable).

## Checks

From the repository root, the following commands run a configuration check and simulated switch tests without opening either manager.

```sh
spaceman config-check essentialDots/spaceman/config.toml
/usr/bin/python3 essentialDots/spaceman/test_wm.py -v
```
