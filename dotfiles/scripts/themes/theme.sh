#!/usr/bin/env bash

set -euo pipefail

for cmd in darkman matugen noctalia; do
	command -v "$cmd" >/dev/null 2>&1 || {
		echo "Error: missing dependency '$cmd' in PATH" >&2
		exit 1
	}
done

MODE="${1:-}"
REQ_WALL="${2:-}"

usage() {
	echo "Usage: $(basename "$0") [light|dark] [optional:/path/to/wallpaper]"
	exit 1
}

[[ "$MODE" == "light" || "$MODE" == "dark" ]] || usage

WALLPAPER="${REQ_WALL:-$(noctalia msg wallpaper-get)}"
[[ -f "$WALLPAPER" ]] || {
	echo "Error: wallpaper '$WALLPAPER' not found" >&2
	exit 1
}

echo "Applying $MODE theme via darkman…"
darkman set "$MODE"

if [[ -n "$REQ_WALL" ]]; then
	echo "Setting wallpaper to '$WALLPAPER'…"
	noctalia msg wallpaper-set "$WALLPAPER"
fi

echo "Generating color scheme with matugen…"
matugen -m "$MODE" -t scheme-expressive --source-color-index 0 --show-colors image "$WALLPAPER"

echo "✅ Theme set successfully!"
