# NightAbyssRice

A clean, modular Hyprland desktop built around wallpaper-driven colors, glass surfaces, and a small set of keyboard-first utilities.

NightAbyssRice targets Hyprland's Lua configuration (0.57+) and is developed on Arch Linux. It uses Wallust to regenerate the palette for Hyprland borders, Waybar, SwayNC, rofi, kitty, hyprlock, GTK 3/4, and SwayOSD whenever the wallpaper changes.

## Features

- **Dynamic theming**: pick a wallpaper and every themed component follows its palette.
- **Dual Waybar layout**: a compact laptop bar on `eDP-1` and an external-display bar on `DP-1`, with a hardware hover drawer.
- **Glass UI**: blurred rofi, Waybar, and SwayNC surfaces using Hyprland layer rules.
- **SwayNC control center**: notifications, media, volume, backlight, and quick actions.
- **Rofi workflows**: application launcher, window switcher, clipboard history, emoji picker, web search, keybind help, and file browser.
- **Wallpaper picker**: thumbnail grid generated with ImageMagick and applied with `awww` (with `swaybg` fallback).
- **Idle and lock**: hypridle lock/DPMS timers and a themed hyprlock screen.
- **Screenshot flow**: region selection with `slurp` (or full screen fallback), `grim`, and `swappy`.
- **SwayOSD**: themed volume and brightness overlays via laptop/media keys.
- **Lightweight helpers**: battery alerts and airplane-mode scripts.
- **Optional SDDM theme**: `sddm/night-tux-glass`, a small Qt 6 SDDM theme.

## Requirements

- Hyprland 0.57 or newer with Lua config support and `/usr/bin/start-hyprland`
- Wayland session, systemd/logind, and PipeWire or PulseAudio-compatible audio (`wpctl` recommended)
- An Arch-based system is assumed below; port package names to your distribution as needed

### Required packages

```bash
sudo pacman -S --needed \
  hyprland hypridle hyprlock awww wallust \
  waybar swaync rofi kitty \
  grim slurp swappy wl-clipboard cliphist \
  imagemagick jq \
  playerctl brightnessctl swayosd \
  thunar xdg-utils libnotify \
  ttf-jetbrains-mono-nerd
```

`install.sh` checks these commands and prints the corresponding package names for anything missing.

### Recommended extras

```bash
sudo pacman -S --needed \
  networkmanager blueman pavucontrol gnome-system-monitor \
  firefox xpad
```

- `nmtui` is used by the Waybar network click action and SwayNC network button.
- `blueman-manager` is used by the Bluetooth click action and SwayNC Bluetooth button.
- `pavucontrol` is used by the Waybar audio click action.
- `swayosd` provides the volume and brightness overlays; the scripts fall back to `wpctl`/`brightnessctl` if the client is unavailable.
- `firefox`, `code` (`visual-studio-code-bin` from AUR), and `xpad` back optional keybindings. Edit `hyprland.lua` if you prefer other applications.
- `Flat-Remix-Blue-Dark` under `~/.themes` and `Bibata-Modern-Ice` under `~/.icons` are recommended theme extras. GTK falls back to Adwaita if they are absent.

## Installation

Clone the repository to `~/NightAbyssRice` (recommended):

```bash
git clone <repository-url> ~/NightAbyssRice
cd ~/NightAbyssRice
./install.sh
```

The installer is idempotent and performs the following:

1. Checks required and optional commands.
2. Generates the initial palette with `wallust` from `wallpapers/Tux.png` (or your existing `state/current-wallpaper`).
3. Creates compatibility symlinks for generated CSS/theme includes:
   - `~/.config/waybar/colors.css`
   - `~/.config/swaync/colors.css`
   - `~/.config/swayosd/style.css`
   - `~/.config/kitty/theme.conf`
4. Writes GTK 3/4 settings and `gtk.css` imports for the generated palette.
5. Generates and optionally installs `/usr/share/wayland-sessions/nightabyssrice.desktop`.
6. Backs up any conflicting files as `*.before-nightabyssrice`.

If you clone NightAbyssRice outside `~/NightAbyssRice`, the installer creates a `~/NightAbyssRice` symlink so the command paths in Waybar, SwayNC, and hypridle keep working. If `~/NightAbyssRice` already points elsewhere, the installer stops and asks you to resolve it first.

Installer options:

```bash
./install.sh --no-session   # write the session entry under state/ instead of /usr/share
./install.sh --skip-deps    # skip command/dependency checks
./install.sh --help
```

The installer prompts for `sudo` only when it needs to write the system Wayland session entry.

### Start the session

1. Log out of your current desktop.
2. Choose **NightAbyssRice** in your display manager.
3. Select a wallpaper with `Super + W`.

To reload configuration changes in a running session:

```bash
hyprctl reload
hyprctl configerrors
```

After changing GTK settings or colors, restart GTK applications (for example Thunar) so they load the new theme. Restart or refresh Waybar and SwayNC with:

```bash
~/NightAbyssRice/scripts/reload-waybar.sh
swaync-client -rs
```

## Keybindings

`Super` is the main modifier. `Super + H` opens the in-session cheat sheet generated from `scripts/keybinds.txt`.

| Shortcut | Action |
| --- | --- |
| `Super + X` | Open kitty terminal |
| `Super + Q` | Close focused window |
| `Super + E` | Open Thunar |
| `Super + D` | Open rofi launcher |
| `Super + Shift + L` | Lock screen |
| `Super + Shift + N` | Toggle notifications |
| `Super + Shift + V` | Clipboard history |
| `Super + Tab` | Window switcher |
| `Super + period` | Emoji picker |
| `Super + H` | Keybinding help |
| `Super + G` | Web search prompt |
| `Super + Shift + F` | File browser |
| `Super + W` | Wallpaper picker |
| `Super + Shift + S` | Region screenshot |
| `Super + P` | Toggle pseudotiling |
| `Super + J` / `Super + K` | Cycle windows backward / forward |
| `Super + Shift + J` | Toggle split |
| `Super + Space` | Toggle floating |
| `Super + F` | Toggle fullscreen |
| `Super + S` | Toggle special workspace `magic` |
| `Super + 1..0` | Switch workspace |
| `Super + Shift + 1..0` | Move window to workspace |
| `Super + arrows` | Move focus |
| `Super + left/right mouse drag` | Move / resize window |
| `Super + mouse wheel` | Previous / next workspace |
| `Super + B` / `Super + N` / `Super + V` | Firefox / xpad / VS Code |
| `Super + L` | Exit Hyprland (`hyprshutdown` if installed, otherwise exit) |
| `Shift + End` | Power off immediately |
| Media / brightness keys | Volume, microphone mute, playback, brightness OSD |

Monitor workspace mapping and external-bar autostart assume `eDP-1` (laptop) and `DP-1` (external). Update `hyprland.lua` and the Waybar configs if your outputs are named differently.

## Repository Layout

```text
hyprland.lua                 Hyprland Lua config: monitors, binds, rules, autostart
hypridle.conf                Idle lock and DPMS listeners
hyprlock.conf                Lock screen layout
waybar/                      Laptop and external Waybar configs + style
swaync/                      Notification/control-center config, style, icons
kitty/                       Terminal config (colors generated)
rofi/                        Launcher and picker rasi files
gtk/                         GTK color template target
swayosd/                     Generated SwayOSD stylesheet target
wallust/                     Palette config and templates
wallpapers/                  Default wallpaper (add your own locally)
scripts/                     Runtime helpers and utilities
sddm/night-tux-glass/        Optional SDDM theme
install.sh                   Idempotent local setup script
TROUBLESHOOTING.md           Common issues and fixes
```

Generated files (`gtk/colors.css`, `hyprlock-colors.conf`, `kitty/theme.conf`, `rofi/palette.rasi`, `swaync/colors.css`, `swayosd/style.css`, `waybar/colors.css`) and runtime `state/` are intentionally ignored. `install.sh` or `scripts/apply-wallpaper.sh` recreates them.

## Theming Pipeline

1. `scripts/apply-wallpaper.sh` saves the selected image to `state/current-wallpaper` and sets it with `awww` (or `swaybg`).
2. It runs `wallust` from the repository root so relative targets in `wallust/wallust.toml` resolve inside the repo.
3. Wallust renders the templates in `wallust/templates/` into the ignored target files.
4. Hyprland border colors are applied live with `hyprctl eval`.
5. Waybar, SwayNC, and SwayOSD are reloaded/restarted so their styles refresh.

To customize colors, edit templates under `wallust/templates/` or the scheme in `wallust/wallust.toml`, then run:

```bash
~/NightAbyssRice/scripts/apply-wallpaper.sh
```

Add wallpapers to `wallpapers/`; the directory is ignored except for the tracked default `Tux.png`. Your images stay local and are not committed.

## Useful Scripts

| Script | Purpose |
| --- | --- |
| `scripts/apply-wallpaper.sh [image]` | Apply wallpaper, regenerate theme, reload UI |
| `scripts/wallpaper-picker.sh` | Rofi thumbnail picker |
| `scripts/reload-waybar.sh` | Restart the project's Waybar instances |
| `scripts/lock.sh` | Launch hyprlock once |
| `scripts/screenshot.sh` | Region/full-screen capture into swappy |
| `scripts/clipboard.sh` | Browse, delete, or wipe clipboard history |
| `scripts/window-switcher.sh` | Focus an open window via rofi |
| `scripts/emoji-picker.sh` | Copy an emoji from `emoji-list.txt` |
| `scripts/web-search.sh` | Encode a query and open it in the browser |
| `scripts/file-browser.sh` | Rofi-powered directory browser |
| `scripts/keybind-help.sh` | Display `scripts/keybinds.txt` |
| `scripts/start-swayosd.sh` | Start SwayOSD with PID tracking |
| `scripts/battery-alert.sh` | Optional battery threshold notifier |
| `scripts/airplane-mode.sh` | Block/unblock Wi-Fi and Bluetooth with `rfkill` |

## Optional SDDM Theme

The bundled `sddm/night-tux-glass` theme is independent of the desktop session. To install it:

```bash
sudo cp -r ~/NightAbyssRice/sddm/night-tux-glass /usr/share/sddm/themes/
```

Set the active theme in `/etc/sddm.conf` (check `/etc/sddm.conf.d/` overrides too):

```ini
[Theme]
Current=night-tux-glass
```

If your display manager uses an X11 greeter and the theme needs Qt 6 QML modules, install the matching SDDM/Qt 6 theme dependencies for your distribution on top of `sddm`.

## Troubleshooting

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for GTK dark-mode issues, audio `Dummy Output`, Lua dispatcher errors, Waybar/SwayNC styling, monitor names, SDDM, and more.

## License

MIT. See [LICENSE](LICENSE). Third-party components retain their own licenses; see the relevant projects and the SDDM theme metadata.
