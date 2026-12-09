import runpy
import unittest
from collections.abc import Callable
from pathlib import Path
from typing import Any, cast

SCRIPT_PATH = Path(__file__).parents[1] / "dotfiles/chezmoi/run_after_merge_pi_settings.py"
SCRIPT_NAMESPACE: dict[str, Any] = runpy.run_path(str(SCRIPT_PATH))
merge_settings: Callable[[dict[str, object], dict[str, object]], dict[str, object]] = cast(
    Callable[[dict[str, object], dict[str, object]], dict[str, object]],
    SCRIPT_NAMESPACE["merge_settings"],
)


class MergePiSettingsTest(unittest.TestCase):
    def test_replaces_shared_settings_and_preserves_local_settings(self) -> None:
        shared_settings: dict[str, object] = {
            "theme": "noctalia",
            "hideThinkingBlock": True,
            "packages": ["npm:pi-fff"],
        }
        local_settings: dict[str, object] = {
            "theme": "old-theme",
            "hideThinkingBlock": False,
            "packages": ["npm:old-package"],
            "externalEditor": "nvim",
            "defaultProvider": "openrouter",
            "defaultModel": "deepseek/deepseek-v4.1-flash",
            "defaultThinkingLevel": "high",
            "enabledModels": ["openrouter/*"],
            "lastChangelogVersion": "1.7.0",
        }

        merged_settings: dict[str, object] = merge_settings(shared_settings, local_settings)

        self.assertEqual(
            merged_settings,
            {
                "theme": "noctalia",
                "hideThinkingBlock": True,
                "packages": ["npm:pi-fff"],
                "externalEditor": "nvim",
                "defaultProvider": "openrouter",
                "defaultModel": "deepseek/deepseek-v4.1-flash",
                "defaultThinkingLevel": "high",
                "enabledModels": ["openrouter/*"],
                "lastChangelogVersion": "1.7.0",
            },
        )

    def test_rejects_a_pi_setting_without_an_owner(self) -> None:
        with self.assertRaisesRegex(
            ValueError, r"Pi settings have unowned keys: \['steeringMode'\]"
        ):
            merge_settings({}, {"steeringMode": "all"})


if __name__ == "__main__":
    unittest.main()
