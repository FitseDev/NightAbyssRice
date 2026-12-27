#!/usr/bin/env bash
set -euo pipefail

BASE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_BASE="$HOME/NightHyprland"
STATE_DIR="$BASE/state"
INSTALL_SESSION=1
SKIP_DEPS=0

info() { printf '[night] %s\n' "$*"; }
warn() { printf '[warn] %s\n' "$*" >&2; }
die() { printf '[error] %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --no-session   Do not install the system Wayland session entry
  --skip-deps    Skip dependency checks
  -h, --help     Show this help

Recommended checkout location: ~/NightHyprland
EOF
}

while (($#)); do
    case "$1" in
        --no-session) INSTALL_SESSION=0 ;;
        --skip-deps) SKIP_DEPS=1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1 (use --help)" ;;
    esac
    shift
done

[[ "$EUID" -ne 0 ]] || die "Run install.sh as your normal user, not root."
[[ -f "$BASE/hyprland.lua" ]] || die "This does not look like the NightHyprland repository."

if [[ "$BASE" != "$DEFAULT_BASE" ]]; then
    if [[ -e "$DEFAULT_BASE" || -L "$DEFAULT_BASE" ]]; then
        if [[ "$(readlink -f "$DEFAULT_BASE" 2>/dev/null || true)" != "$(readlink -f "$BASE")" ]]; then
            die "$DEFAULT_BASE already exists and does not point to $BASE. Move it or clone NightHyprland into $DEFAULT_BASE."
        fi
    else
        ln -s -- "$BASE" "$DEFAULT_BASE"
        info "Created compatibility symlink $DEFAULT_BASE -> $BASE"
    fi
fi

check_required() {
    local missing=()
    local spec cmd pkg
    for spec in "$@"; do
        cmd="${spec%%:*}"
        pkg="${spec#*:}"
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd (install: $pkg)")
    done

    if ! command -v awww >/dev/null 2>&1 && ! command -v swaybg >/dev/null 2>&1; then
        missing+=("awww or swaybg (install: awww, or swaybg)")
    fi

    if ((${#missing[@]})); then
        warn "Missing required commands:"
        printf '  - %s\n' "${missing[@]}" >&2
        die "Install the missing dependencies, then run ./install.sh again."
    fi
}

check_optional() {
    local spec cmd pkg missing=()
    for spec in "$@"; do
        cmd="${spec%%:*}"
        pkg="${spec#*:}"
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd (install: $pkg)")
    done
    if ((${#missing[@]})); then
        warn "Optional commands not found:"
        printf '  - %s\n' "${missing[@]}" >&2
    fi
}

if ((SKIP_DEPS == 0)); then
    check_required \
        start-hyprland:hyprland \
        hyprctl:hyprland \
        hypridle:hypridle \
        hyprlock:hyprlock \
        waybar:waybar \
        swaync:swaync \
        rofi:rofi \
        kitty:kitty \
        wallust:wallust \
        magick:imagemagick \
        jq:jq \
        grim:grim \
        swappy:swappy \
        slurp:slurp \
        wl-copy:wl-clipboard \
        wl-paste:wl-clipboard \
        cliphist:cliphist \
        notify-send:libnotify \
        xdg-open:xdg-utils \
        thunar:thunar \
        playerctl:playerctl \
        brightnessctl:brightnessctl \
        swayosd-server:swayosd \
        swayosd-client:swayosd

    check_optional \
        nmtui:networkmanager \
        blueman-manager:blueman \
        pavucontrol:pavucontrol \
        gnome-system-monitor:gnome-system-monitor \
        firefox:firefox \
        code:visual-studio-code-bin \
        xpad:xpad \
        rfkill:util-linux

    if command -v fc-match >/dev/null 2>&1; then
        fc-match -f '%{family}\n' "JetBrainsMono Nerd Font" 2>/dev/null |
            grep -q 'JetBrainsMono Nerd Font' ||
            warn "JetBrainsMono Nerd Font not found (install: ttf-jetbrains-mono-nerd)."
    fi
fi

command -v wallust >/dev/null 2>&1 || die "wallust is required to generate theme files."

chmod +x "$BASE"/scripts/*.sh "$BASE/install.sh"
mkdir -p "$STATE_DIR" "$BASE/wallpapers" "$BASE/gtk" "$BASE/swayosd"

DEFAULT_WALL="$BASE/wallpapers/Tux.png"
if [[ ! -f "$DEFAULT_WALL" ]]; then
    DEFAULT_WALL="$(find "$BASE/wallpapers" -maxdepth 1 -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) |
        sort | head -n 1)"
fi
[[ -n "$DEFAULT_WALL" && -f "$DEFAULT_WALL" ]] ||
    die "No wallpaper found in $BASE/wallpapers. Add an image and re-run ./install.sh."

CURRENT="$STATE_DIR/current-wallpaper"
IMAGE=""
if [[ -s "$CURRENT" ]]; then
    IFS= read -r IMAGE < "$CURRENT" || true
fi
if [[ -z "$IMAGE" || ! -f "$IMAGE" ]]; then
    IMAGE="$DEFAULT_WALL"
    printf '%s\n' "$IMAGE" > "$CURRENT"
fi

info "Generating theme files from $(basename "$IMAGE")..."
(
    cd "$BASE"
    wallust run -d "$BASE/wallust" -q -s "$IMAGE"
) || die "wallust failed. Check wallust/wallust.toml and the wallpaper path."

backup_target() {
    local target="$1" backup="${1}.before-nighthyprland"
    if [[ -e "$target" || -L "$target" ]]; then
        if [[ -e "$backup" || -L "$backup" ]]; then
            backup="${backup}.$(date +%Y%m%d%H%M%S)"
        fi
        mv -- "$target" "$backup"
        info "Backed up $target -> $backup"
    fi
}

link_to() {
    local target="$1" source="$2"
    mkdir -p "$(dirname -- "$target")"
    if [[ -L "$target" && "$(readlink -f "$target" 2>/dev/null || true)" == "$(readlink -f "$source")" ]]; then
        return
    fi
    backup_target "$target"
    ln -s -- "$source" "$target"
    info "Linked $target -> $source"
}

write_config() {
    local target="$1" content="$2" tmp
    mkdir -p "$(dirname -- "$target")"
    tmp="$(mktemp)"
    printf '%s\n' "$content" > "$tmp"
    if [[ -f "$target" ]] && cmp -s -- "$tmp" "$target"; then
        rm -f -- "$tmp"
        return
    fi
    if [[ -e "$target" || -L "$target" ]]; then
        backup_target "$target"
    fi
    mv -- "$tmp" "$target"
    chmod 644 "$target"
    info "Wrote $target"
}

link_to "$HOME/.config/waybar/colors.css" "$BASE/waybar/colors.css"
link_to "$HOME/.config/swaync/colors.css" "$BASE/swaync/colors.css"
link_to "$HOME/.config/swayosd/style.css" "$BASE/swayosd/style.css"
link_to "$HOME/.config/kitty/theme.conf" "$BASE/kitty/theme.conf"

GTK_SETTINGS='[Settings]
gtk-application-prefer-dark-theme=true
gtk-theme-name=Adwaita
gtk-icon-theme-name=Flat-Remix-Blue-Dark
gtk-cursor-theme-name=Bibata-Modern-Ice
gtk-cursor-theme-size=24
gtk-font-name=JetBrainsMono Nerd Font, 11
gtk-decoration-layout=icon:minimize,maximize,close
gtk-enable-animations=true'

GTK_CSS="@import url(\"$BASE/gtk/colors.css\");"

for version in 3.0 4.0; do
    write_config "$HOME/.config/gtk-$version/settings.ini" "$GTK_SETTINGS"
    write_config "$HOME/.config/gtk-$version/gtk.css" "$GTK_CSS"
done

START_HYPRLAND="$(command -v start-hyprland 2>/dev/null || printf '/usr/bin/start-hyprland')"
ENV_CMD="$(command -v env 2>/dev/null || printf '/usr/bin/env')"
SESSION_DESKTOP="[Desktop Entry]
Name=NightHyprland
Comment=Hyprland desktop powered by NightHyprland
Exec=$ENV_CMD NIGHTHYPRLAND_DIR=\"$BASE\" $START_HYPRLAND -- --config \"$BASE/hyprland.lua\"
Type=Application
DesktopNames=Hyprland"
SESSION_FILE="$STATE_DIR/nighthyprland.desktop"
write_config "$SESSION_FILE" "$SESSION_DESKTOP"

if ((INSTALL_SESSION)); then
    SYSTEM_SESSION="/usr/share/wayland-sessions/nighthyprland.desktop"
    if [[ -w "$(dirname -- "$SYSTEM_SESSION")" ]]; then
        install -Dm644 "$SESSION_FILE" "$SYSTEM_SESSION"
        info "Installed session entry $SYSTEM_SESSION"
    elif command -v sudo >/dev/null 2>&1 && [[ -t 0 || -t 1 ]]; then
        info "Installing session entry to $SYSTEM_SESSION (sudo required)..."
        if sudo install -Dm644 "$SESSION_FILE" "$SYSTEM_SESSION"; then
            info "Installed session entry $SYSTEM_SESSION"
        else
            warn "Could not install the system session entry. Copy $SESSION_FILE manually."
        fi
    else
        warn "Could not write $SYSTEM_SESSION. Install it manually:"
        warn "  sudo install -Dm644 '$SESSION_FILE' '$SYSTEM_SESSION'"
    fi
else
    info "Skipped system session entry. Generated: $SESSION_FILE"
fi

info "Installation complete."
info "Reload the current session with: hyprctl reload"
info "Next login: choose the NightHyprland session in your display manager."
info "Change wallpaper with Super+W. Read README.md and TROUBLESHOOTING.md for details."
