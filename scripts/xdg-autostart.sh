#!/usr/bin/env bash
# Run XDG autostart after Quickshell tray host is ready (dwm-titus ordering).
# Then reapply idle/lock policy so an XDG-started conflicting agent cannot stick.
set -euo pipefail

qs_config="${XDG_CONFIG_HOME:-$HOME/.config}/mango-titus/quickshell/shell.qml"
qs_bin=""
if command -v qs >/dev/null 2>&1; then
	qs_bin=qs
elif command -v quickshell >/dev/null 2>&1; then
	qs_bin=quickshell
fi

if [[ -f "$qs_config" && -n $qs_bin ]]; then
	i=0
	while ((i < 50)); do
		if "$qs_bin" ipc --path "$qs_config" call tray count >/dev/null 2>&1; then
			break
		fi
		i=$((i + 1))
		sleep 0.1
	done
else
	sleep 1
fi

if command -v dex >/dev/null 2>&1; then
	dex -a || true
elif command -v dex-autostart >/dev/null 2>&1; then
	dex-autostart -a || true
fi

# Parity with dwm-titus Quickshell chrome: NET/BT are bar pills. On Wayland,
# nm-applet/blueman-applet register StatusNotifier icons and duplicate them
# (on X11/dwm they often stayed on XEmbed and never showed in the QS tray).
pkill -x nm-applet >/dev/null 2>&1 || true
pkill -x blueman-applet >/dev/null 2>&1 || true

# Flameshot is not an XDG autostart entry — start tray daemon after StatusNotifier host.
screenshot_helper="${XDG_CONFIG_HOME:-$HOME/.config}/mango-titus/scripts/screenshot.sh"
if [[ -x $screenshot_helper ]]; then
	"$screenshot_helper" daemon >/dev/null 2>&1 || true
elif command -v mango-titus-screenshot >/dev/null 2>&1; then
	mango-titus-screenshot daemon >/dev/null 2>&1 || true
fi

# Reassert swayidle/power.conf after autostart (mirrors dwm apply_power_settings).
if command -v mango-titus-cc >/dev/null 2>&1; then
	mango-titus-cc power-apply >/dev/null 2>&1 || true
elif [[ -x ${XDG_DATA_HOME:-$HOME/.local/share}/mango-titus/scripts/mango-titus-cc ]]; then
	"${XDG_DATA_HOME:-$HOME/.local/share}/mango-titus/scripts/mango-titus-cc" power-apply >/dev/null 2>&1 || true
fi

exit 0
