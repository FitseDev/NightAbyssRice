# Troubleshooting

Start with the basics:

```bash
cd ~/NightAbyssRice
hyprctl configerrors
hyprctl monitors -j | jq -r '.[].name'
./install.sh --no-session
```

`hyprctl configerrors` should print nothing. `./install.sh --no-session` safely regenerates theme files and compatibility symlinks without changing the system session entry.

## NightAbyssRice is missing from the display manager

Check that the session entry exists and points at your checkout:

```bash
cat /usr/share/wayland-sessions/nightabyssrice.desktop
```

It should contain an `Exec` line similar to:

```ini
Exec=env NIGHTABYSSRICE_DIR="/home/you/NightAbyssRice" /usr/bin/start-hyprland -- --config "/home/you/NightAbyssRice/hyprland.lua"
```

If it is missing or stale, run `./install.sh` and approve the `sudo` prompt. To install it manually:

```bash
sudo install -Dm644 ~/NightAbyssRice/state/nightabyssrice.desktop \
  /usr/share/wayland-sessions/nightabyssrice.desktop
```

If you cloned the repository somewhere other than `~/NightAbyssRice`, run `./install.sh` from the new location. It creates a `~/NightAbyssRice` compatibility symlink when that path is free. Waybar, SwayNC, and hypridle command paths assume `~/NightAbyssRice` resolves to the checkout.

## `hyprctl keyword` says unknown request or Lua dispatchers fail

NightAbyssRice uses Hyprland's Lua configuration, not the legacy Hyprland language. Legacy commands such as `hyprctl keyword general:border_size 2` and `hyprctl dispatch focuswindow ...` are not valid in this setup.

Use Lua APIs instead:

```bash
hyprctl eval 'hl.config({ general = { gaps_in = 5 } })'
hyprctl dispatch 'hl.dsp.focus({ window = "address:0x..." })'
hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
```

Validate the config before reloading:

```bash
luac -p ~/NightAbyssRice/hyprland.lua
hyprctl reload
hyprctl configerrors
```

If `hyprctl reload` succeeds, the current session uses the repository path. Check running commands to confirm the expected files were loaded:

```bash
pgrep -a waybar
pgrep -a swaync
pgrep -a hypridle
```

## Wallpaper does not change or colors look stale

Run the wallpaper pipeline directly and read its messages:

```bash
cd ~/NightAbyssRice
./scripts/apply-wallpaper.sh
```

Check that the wallpaper exists and is recorded:

```bash
cat state/current-wallpaper
ls -l "$(cat state/current-wallpaper)"
```

Check the wallpaper daemon:

```bash
pgrep -a awww-daemon
awww query
```

If `awww` is not installed, the script falls back to `swaybg`. Make sure at least one of `awww` or `swaybg` is available.

If Wallust fails, run it with output visible. It must run from the repository root because targets in `wallust/wallust.toml` are relative:

```bash
cd ~/NightAbyssRice
wallust run -d wallust -s "$(cat state/current-wallpaper)"
```

Verify the generated targets exist:

```bash
ls -l waybar/colors.css swaync/colors.css rofi/palette.rasi \
  kitty/theme.conf hyprlock-colors.conf gtk/colors.css swayosd/style.css
```

Generated files and `state/` are intentionally gitignored. On a fresh clone, run `./install.sh` or `./scripts/apply-wallpaper.sh` before expecting themed components.

## Waybar or SwayNC has missing colors, transparent gaps, or old styling

The stylesheets use relative `@import` rules so the repository can be moved. The installer creates the symlinks those imports depend on:

```bash
ls -l \
  ~/.config/waybar/colors.css \
  ~/.config/swaync/colors.css \
  ~/.config/swayosd/style.css \
  ~/.config/kitty/theme.conf
```

Each should point into `~/NightAbyssRice`. Re-run `./install.sh` to repair them. A conflicting regular file is moved to `*.before-nightabyssrice`.

Then reload the UI:

```bash
~/NightAbyssRice/scripts/reload-waybar.sh
swaync-client -rs
```

Check the running bars and their paths:

```bash
pgrep -a waybar
pgrep -a swaync
```

If stale Waybar processes from an older session are still alive, identify their PIDs, then stop only those PIDs (`kill <pid>`) before reloading.

SwayOSD reads `~/.config/swayosd/style.css`, which the installer symlinks to the generated stylesheet. If the OSD looks unstyled, run:

```bash
pgrep -a swayosd-server
~/NightAbyssRice/scripts/start-swayosd.sh
```

The wallpaper script restarts SwayOSD after regenerating its CSS.

## Second Waybar does not appear on the external monitor

The external configuration is named `config-external.jsonc` and targets `output: DP-1`. Autostart also only starts it when Hyprland reports a monitor named `DP-1`.

Check your real output names:

```bash
hyprctl monitors -j | jq -r '.[].name'
```

Then update these places if your laptop or external output uses different names:

- `waybar/config.jsonc`: `"output": "eDP-1"`
- `waybar/config-external.jsonc`: `"output": "DP-1"`
- `hyprland.lua`: workspace rules for `eDP-1` and `DP-1`
- `scripts/reload-waybar.sh`: the `select(.name == "DP-1")` check

Reload after editing:

```bash
~/NightAbyssRice/scripts/reload-waybar.sh
```

If `jq` is missing, the external-bar detection and window switcher cannot parse Hyprland JSON. Install `jq`.

## GTK applications still use a light theme

NightAbyssRice exports `GTK_THEME=Adwaita:dark` from `hyprland.lua` and writes `gtk-3.0`/`gtk-4.0` settings. Applications already running keep the environment they were launched with, so restart the application completely.

Check a running application's environment:

```bash
pid=$(pgrep -n thunar)
tr '\0' '\n' < "/proc/$pid/environ" | grep -E 'GTK_THEME|XDG_CURRENT_DESKTOP'
```

You should see `GTK_THEME=Adwaita:dark`. Close old Thunar/file-picker processes and open a new one. Thunar can be quit with:

```bash
thunar -q
```

Check the generated GTK files:

```bash
cat ~/.config/gtk-3.0/gtk.css
cat ~/.config/gtk-3.0/settings.ini
cat ~/.config/gtk-4.0/gtk.css
cat ~/.config/gtk-4.0/settings.ini
```

`gtk.css` imports the absolute path to `~/NightAbyssRice/gtk/colors.css`. If you move the repository, re-run `./install.sh` so the import path is rewritten.

Missing icon or cursor themes produce warnings but are not fatal; GTK falls back to Adwaita. To use the intended look, install `Flat-Remix-Blue-Dark` under `~/.themes` and `Bibata-Modern-Ice` under `~/.icons`, or edit the names in the installer and `hyprland.lua`.

## Audio is on `Dummy Output` or has no sound

This is usually a host audio-card state problem, not a NightAbyssRice configuration issue. Check the stack:

```bash
systemctl --user status wireplumber --no-pager
wpctl status
pactl info
pactl list cards short
pactl list sinks short
```

A common cause is a card profile that only exposes input. Inspect the card profiles and switch to a profile with output:

```bash
pactl list cards
pactl set-card-profile alsa_card.pci-0000_03_00.6 output:analog-stereo+input:analog-stereo
pactl set-default-sink <sink-name-or-index>
wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.8
```

Use the actual card/profile names from `pactl list cards`; the example above is specific to one machine. If the profile is temporarily missing after a restart or driver reload, run:

```bash
systemctl --user restart wireplumber
```

Then verify with `wpctl status` that the default sink is not `Dummy Output` and test playback. The volume keys use `swayosd-client` when available and fall back to `wpctl`.

## SwayOSD is missing or volume/brightness keys do not show an overlay

Install the package providing `swayosd-server` and `swayosd-client`, then start it:

```bash
command -v swayosd-server swayosd-client
~/NightAbyssRice/scripts/start-swayosd.sh
pgrep -a swayosd-server
```

Test the client directly:

```bash
swayosd-client --output-volume raise
```

If the server is missing, the `scripts/osd-volume.sh` and `scripts/osd-brightness.sh` wrappers fall back to `wpctl` and `brightnessctl`; those commands still change volume/brightness without a visual overlay.

For brightness keys, check that the backlight device is detected:

```bash
brightnessctl info
```

Laptop brightness keys may not be passed through by some firmware; test `brightnessctl set 50%` directly.

## Screenshots do nothing or are not saved

Install the screenshot tools:

```bash
sudo pacman -S --needed grim slurp swappy
```

`Super + Shift + S` runs `slurp` for a region and falls back to a full-screen capture when `slurp` is not installed. `grim` writes a temporary file and `swappy` opens it for annotation/saving; install `swappy`, because the temporary file is removed when the workflow exits.

Test the pieces manually:

```bash
grim /tmp/night-test.png
slurp
```

Ensure `WAYLAND_DISPLAY` is set in the session; these tools do not work from a plain TTY.

## Clipboard history, emoji picker, or window switcher fails

Check dependencies:

```bash
command -v cliphist wl-copy wl-paste rofi jq
```

The clipboard watchers are started by `hyprland.lua` at session start:

```bash
pgrep -af cliphist
cliphist list | head
```

If you started Hyprland before the packages were installed, restart the session or start the watchers manually:

```bash
wl-paste --type text --watch cliphist store &
wl-paste --type image --watch cliphist store &
```

For rofi errors, launch the same picker from a terminal, for example:

```bash
~/NightAbyssRice/scripts/launcher.sh
```

The emoji picker reads `scripts/emoji-list.txt`. If the list is empty or missing, restore it from the repository. The window switcher requires `jq` to parse `hyprctl clients -j` and uses the Lua dispatcher `hl.dsp.focus({ window = "address:..." })`; legacy `hyprctl dispatch focuswindow` is not supported by this Lua config.

## Network, Bluetooth, or audio click actions do not open

Waybar and SwayNC invoke these tools:

- `nmtui` from `networkmanager`
- `blueman-manager` from `blueman`
- `pavucontrol`

Install the corresponding packages. The click commands use `sh -c` so `$HOME` is expanded; confirm that `$HOME/NightAbyssRice` resolves to the checkout (the installer creates this symlink if needed).

## Lock screen or idle behavior is broken

Test the lock command directly:

```bash
~/NightAbyssRice/scripts/lock.sh
```

If it does nothing, check for an existing hyprlock process:

```bash
pgrep -a hyprlock
```

`scripts/lock.sh` intentionally does not start a second instance. If a stale process is stuck, stop that PID and try again.

Check the generated lock colors and config:

```bash
ls -l ~/NightAbyssRice/hyprlock-colors.conf
hyprlock --version
```

`hyprlock.conf` sources `hyprlock-colors.conf` relatively, and `lock.sh` changes into the repository root first. Re-run `./install.sh` if `hyprlock-colors.conf` is missing.

For idle debugging, run hypridle in verbose mode in a terminal:

```bash
hypridle -c ~/NightAbyssRice/hypridle.conf -v
```

DPMS actions use the Lua dispatcher:

```text
hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })'
```

If `loginctl lock-session` does not lock, verify the logind session:

```bash
loginctl session-status
```

## Temperature module shows an error or no value

The Waybar temperature module now auto-detects supported sensors instead of hardcoding a hwmon path. On systems with multiple sensors, check what is present:

```bash
ls /sys/class/hwmon
sensors
```

If `sensors` is not installed, install `lm_sensors` and optionally run `sensors-detect`. If no supported sensor is exposed, remove `"temperature"` from the hardware group modules in `waybar/config.jsonc`.

## Battery alert script

`scripts/battery-alert.sh` is available as an optional helper and is not started automatically by the default config. To use it, add it to the `hyprland.start` block in `hyprland.lua`:

```lua
hl.exec_cmd(base .. "/scripts/battery-alert.sh")
```

It stores alert state under `${XDG_STATE_HOME:-$HOME/.local/state}/night-battery-alerts/state`. Remove that state file or directory to reset sent alerts. The script looks for `/sys/class/power_supply/BAT*`; it exits the check loop harmlessly on desktops without a battery.

## Airplane mode script

`scripts/airplane-mode.sh` toggles Wi-Fi/Bluetooth blocks with `rfkill`. Install `util-linux` if `rfkill` is missing. It is a standalone helper and is not bound to a key by default.

## SDDM theme does not appear

The optional theme lives at `sddm/night-tux-glass`. Install it and confirm the active theme:

```bash
sudo cp -r ~/NightAbyssRice/sddm/night-tux-glass /usr/share/sddm/themes/
grep -R "Current=" /etc/sddm.conf /etc/sddm.conf.d 2>/dev/null
```

Set `[Theme] Current=night-tux-glass` in `/etc/sddm.conf` and make sure no drop-in under `/etc/sddm.conf.d/` overrides it. Check the SDDM journal if the greeter fails:

```bash
journalctl -u sddm -b --no-pager
```

Test the theme without logging out, if `sddm-greeter-qt6` is installed:

```bash
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/night-tux-glass
```

The theme uses Qt 6 QML; missing QML modules show up in the SDDM journal. Any extra SDDM theme checkouts under `sddm/` are gitignored and are not required by the desktop setup.

## `install.sh` reports an existing `~/NightAbyssRice`

The installer only creates a compatibility symlink when `~/NightAbyssRice` is free. If it already exists and points somewhere else, remove or rename the old path (for example `mv ~/NightAbyssRice ~/NightAbyssRice.old`) or clone this checkout directly into `~/NightAbyssRice`, then re-run `./install.sh`.

## Starting over safely

Runtime state and generated colors can be regenerated:

```bash
cd ~/NightAbyssRice
rm -f state/current-wallpaper state/swaybg.pid state/swayosd.pid \
  state/waybar-*.pid state/hypr-colors.sh
rm -rf state/thumbnails
./install.sh --no-session
```

This removes only local runtime files; it does not delete wallpapers or repository configuration.
