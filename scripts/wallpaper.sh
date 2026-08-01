#!/usr/bin/env bash
# Random wallpaper from ~/Pictures/backgrounds (awww / swww).
# Applies to all current outputs. Re-run after a hotplugged display
# (Super+Shift+w / Control Center → Reload Wallpaper).
set -euo pipefail

dir="${WALLPAPER_DIR:-$HOME/Pictures/backgrounds}"
if [[ ! -d "$dir" ]]; then
	echo "wallpaper dir missing: $dir" >&2
	exit 1
fi

# Arch renamed swww → awww; prefer awww, fall back to swww.
if command -v awww >/dev/null 2>&1; then
	CLI=awww
	DAEMON=awww-daemon
elif command -v swww >/dev/null 2>&1; then
	CLI=swww
	DAEMON=swww-daemon
else
	echo "neither awww nor swww found in PATH" >&2
	exit 1
fi

if ! pgrep -u "$(id -u)" -x "$DAEMON" >/dev/null 2>&1; then
	"$DAEMON" &
fi

# Wait for daemon socket + outputs (2nd virtio GPU can appear slightly late).
for _ in $(seq 1 50); do
	"$CLI" query >/dev/null 2>&1 && break
	sleep 0.1
done
# Brief settle so late heads are visible before the first paint.
sleep 0.4

mapfile -t images < <(find "$dir" -type f \
	\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) \
	2>/dev/null | shuf)

if ((${#images[@]} == 0)); then
	echo "no loadable wallpaper images found in $dir" >&2
	exit 1
fi

img=${images[0]}
# No -o → all outputs that exist right now.
"$CLI" img "$img" --transition-type fade --transition-duration 0.5

# New heads often start as solid fill; paint any still on color-only.
while IFS= read -r line; do
	[[ $line == *": Virtual-"* || $line == *": "* ]] || continue
	[[ $line == *"currently displaying: color:"* ]] || continue
	# query lines look like: ": Virtual-2: 766x480, scale: 1, currently displaying: color: 000000"
	name=${line#": "}
	name=${name%%:*}
	name=${name%% *}
	[[ -n $name ]] || continue
	"$CLI" img "$img" -o "$name" --transition-type none
done < <("$CLI" query 2>/dev/null || true)
