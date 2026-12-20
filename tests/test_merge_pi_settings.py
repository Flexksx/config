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
            "compaction": {"enabled": True},
            "externalEditor": "nvim",
            "defaultProvider": "openrouter",
            "defaultModel": "deepseek/deepseek-v4.1-flash",
            "defaultThinkingLevel": "high",
            "modelThinkingLevels": {"openrouter/deepseek/deepseek-v4.1-flash": "low"},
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
                "compaction": {"enabled": True},
                "externalEditor": "nvim",
                "defaultProvider": "openrouter",
                "defaultModel": "deepseek/deepseek-v4.1-flash",
                "defaultThinkingLevel": "high",
                "modelThinkingLevels": {"openrouter/deepseek/deepseek-v4.1-flash": "low"},
                "enabledModels": ["openrouter/*"],
                "lastChangelogVersion": "1.7.0",
            },
        )

    def test_merge_settings_shared_thinking_levels_override_only_listed_models(self) -> None:
        shared_settings: dict[str, object] = {
            "modelThinkingLevels": {
                "openai-codex/gpt-6.2-sol": "medium",
                "openai-codex/gpt-6-luna": "medium",
            },
        }
        local_settings: dict[str, object] = {
            "modelThinkingLevels": {
                "openai-codex/gpt-6.2-sol": "high",
                "openrouter/deepseek/deepseek-v4.1-flash": "low",
            },
        }

        merged_settings: dict[str, object] = merge_settings(shared_settings, local_settings)

        self.assertEqual(
            merged_settings["modelThinkingLevels"],
            {
                "openai-codex/gpt-6.2-sol": "medium",
                "openai-codex/gpt-6-luna": "medium",
                "openrouter/deepseek/deepseek-v4.1-flash": "low",
            },
        )

    def test_merge_settings_rejects_non_object_thinking_levels(self) -> None:
        with self.assertRaisesRegex(TypeError, "modelThinkingLevels must be a JSON object"):
            merge_settings({"modelThinkingLevels": {}}, {"modelThinkingLevels": []})

    def test_rejects_a_pi_setting_without_an_owner(self) -> None:
        with self.assertRaisesRegex(
            ValueError, r"Pi settings have unowned keys: \['steeringMode'\]"
        ):
            merge_settings({}, {"steeringMode": "all"})


if __name__ == "__main__":
    unittest.main()
