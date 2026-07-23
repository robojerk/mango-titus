#!/usr/bin/env bash
# mango-titus bootstrap — namespaced install alongside dwm-titus
# Distros: Arch, Fedora (DMS + mangowm for this PR; Quickshell lands later)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REAL_HOME="${HOME}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$REAL_HOME/.config}"
CACHE_DIR="${XDG_CACHE_HOME:-$REAL_HOME/.cache}/mango-titus"
WALLPAPER_DIR="$REAL_HOME/Pictures/backgrounds"
MANGO_CONFIG="$CONFIG_DIR/mango-titus"
DATA_DIR="${XDG_DATA_HOME:-$REAL_HOME/.local/share}/mango-titus"
LOCAL_BIN="$REAL_HOME/.local/bin"
STOCK_MANGO="$CONFIG_DIR/mango"

REPLACE_MANGO_CONFIG=0

usage() {
	cat <<'EOF'
Usage: ./install.sh [options]

  --replace-mango-config  also back up/replace stock ~/.config/mango (opt-in;
                          default leaves stock mangowm config untouched)

  -h, --help              show this help

Installs mangowm + DMS into a mango-titus namespace so it can sit beside
dwm-titus. Does not touch ~/.config/quickshell or install dwm-* helpers.
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	--replace-mango-config)
		REPLACE_MANGO_CONFIG=1
		shift
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		echo "Unknown option: $1" >&2
		usage >&2
		exit 1
		;;
	esac
done

echo "===================================================="
echo "  mango-titus bootstrap (parallel-install foundation)"
echo "  config → $MANGO_CONFIG"
echo "===================================================="

mkdir -p "$CONFIG_DIR" "$WALLPAPER_DIR" "$CACHE_DIR" "$DATA_DIR/scripts" "$LOCAL_BIN"

# --- packages (DMS path for this PR; package set changes in a later PR) ---
if command -v dnf &>/dev/null; then
	echo "System: Fedora (DNF)"
	sudo dnf install -y git dnf-plugins-core
	sudo dnf install -y --nogpgcheck --repofrompath "terra,https://repos.fyralabs.com/terra\$releasever" terra-release
	sudo dnf copr enable -y avengemedia/dms
	sudo dnf copr enable -y pgdev/ghostty
	sudo dnf install -y libX11-devel libXinerama-devel libXft-devel libXrandr-devel imlib2-devel \
		swww dms thunar firefox ghostty mangowm
elif command -v pacman &>/dev/null; then
	echo "System: Arch Linux (Pacman + AUR)"
	sudo pacman -Syu --needed --noconfirm git base-devel libx11 libxinerama libxft libxrandr imlib2 swww thunar firefox

	AUR_HELPER=""
	if command -v paru &>/dev/null; then
		AUR_HELPER=paru
	elif command -v yay &>/dev/null; then
		AUR_HELPER=yay
	else
		git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin
		(cd /tmp/yay-bin && makepkg -si --noconfirm)
		AUR_HELPER=yay
	fi
	"$AUR_HELPER" -S --needed --noconfirm dms-shell-git ghostty mangowm-git
else
	echo "Unsupported distro (need pacman or dnf)." >&2
	exit 1
fi

echo "----------------------------------------------------"
echo "Deploying mango-titus config from $REPO_DIR"
echo "----------------------------------------------------"

# Opt-in only: touch stock mangowm ~/.config/mango
if [[ $REPLACE_MANGO_CONFIG -eq 1 && -d $STOCK_MANGO && ! -L $STOCK_MANGO ]]; then
	backup="${STOCK_MANGO}.bak.$(date +%Y%m%d%H%M%S)"
	mv "$STOCK_MANGO" "$backup"
	echo "Backed up stock mango config to $backup (--replace-mango-config)"
fi

# Namespace roots — never rm -rf ~/.config/quickshell; never install dwm-*
mkdir -p "$MANGO_CONFIG/scripts"

for f in config.conf bind.conf env.conf rule.conf monitor.conf tag.conf; do
	[[ -f "$REPO_DIR/$f" ]] && cp -f "$REPO_DIR/$f" "$MANGO_CONFIG/$f"
done

# Keep dms runtime scraps under the namespaced tree if present in the repo
if [[ -d "$REPO_DIR/dms" ]]; then
	mkdir -p "$MANGO_CONFIG/dms"
	cp -a "$REPO_DIR/dms/." "$MANGO_CONFIG/dms/"
fi

# Session entry
if [[ -f "$REPO_DIR/scripts/mango-titus-session" ]]; then
	install -Dm755 "$REPO_DIR/scripts/mango-titus-session" "$MANGO_CONFIG/scripts/mango-titus-session"
	ln -sfn "$MANGO_CONFIG/scripts/mango-titus-session" "$LOCAL_BIN/mango-titus-session"
	# Display managers use a minimal PATH — ~/.local/bin is not enough.
	sudo install -Dm755 "$MANGO_CONFIG/scripts/mango-titus-session" \
		/usr/local/bin/mango-titus-session
fi

# Wayland session — brand Mango Titus; drop legacy mango.desktop if present
if [[ -f "$REPO_DIR/mango-titus.desktop" ]]; then
	sudo install -Dm644 "$REPO_DIR/mango-titus.desktop" \
		/usr/share/wayland-sessions/mango-titus.desktop
	sudo rm -f /usr/share/wayland-sessions/mango.desktop
fi

# Nord wallpapers (shared asset; does not collide with dwm-titus)
if [[ ! -d "$WALLPAPER_DIR/nord-background" ]]; then
	git clone https://github.com/ChrisTitusTech/nord-background.git "$WALLPAPER_DIR/nord-background"
else
	git -C "$WALLPAPER_DIR/nord-background" pull --ff-only || true
fi

echo "----------------------------------------------------"
echo "Setup complete."
echo "  Config       : $MANGO_CONFIG"
echo "  Data         : $DATA_DIR"
echo "  Cache        : $CACHE_DIR"
echo "  Session      : Mango Titus (mango-titus-session)"
echo ""
echo "  Stock ~/.config/mango left alone unless --replace-mango-config."
echo "  ~/.config/quickshell and dwm-* binaries were not touched."
echo ""
echo "  Log out and pick \"Mango Titus\", or run: mango-titus-session"
echo "  Ensure ~/.local/bin is on your PATH."
echo "===================================================="
