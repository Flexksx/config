#!/usr/bin/env bash
set -eu

for ((attempt = 0; attempt < 30; attempt++)); do
	if busctl --user --quiet call org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications GetServerInformation 2>/dev/null &&
		busctl --user get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher IsStatusNotifierHostRegistered 2>/dev/null | rg -qx 'b true'; then
		exit 0
	fi
	sleep 1
done

echo 'Notification service or tray did not become ready' >&2
exit 1
