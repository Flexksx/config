import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.dock
import qs.apps.wallpapers

ShellRoot {
    WallpaperWindow {
        id: wallpapers
    }

    Variants {
        model: Quickshell.screens

        DockWindow {
            required property var modelData

            screen: modelData
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            wallpapers.toggle();
        }
    }
}
