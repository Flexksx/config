#!/usr/bin/env python3

from __future__ import annotations

import json
import os
import tempfile
from pathlib import Path
from typing import cast

AGENT_DIRECTORY_NAME = ".pi"
AGENT_SUBDIRECTORY_NAME = "agent"
SHARED_SETTINGS_FILE_NAME = "settings.shared.json"
PI_SETTINGS_FILE_NAME = "settings.json"
MODEL_THINKING_LEVELS_KEY = "modelThinkingLevels"
SHARED_SETTING_KEYS = frozenset(
    {"theme", "hideThinkingBlock", "packages", MODEL_THINKING_LEVELS_KEY}
)
LOCAL_SETTING_KEYS = frozenset(
    {
        "compaction",
        "externalEditor",
        "defaultProvider",
        "defaultModel",
        "defaultThinkingLevel",
        MODEL_THINKING_LEVELS_KEY,
        "enabledModels",
        "lastChangelogVersion",
        "extensionChangelogVersions",
    }
)


def read_settings(path: Path) -> dict[str, object]:
    if not path.exists():
        return {}

    with path.open(encoding="utf-8") as settings_file:
        contents: object = json.load(settings_file)

    if not isinstance(contents, dict):
        raise TypeError(f"{path} must contain a JSON object")

    return cast(dict[str, object], contents)


def merge_settings(
    shared_settings: dict[str, object], local_settings: dict[str, object]
) -> dict[str, object]:
    unknown_shared_keys: set[str] = set(shared_settings) - SHARED_SETTING_KEYS
    if unknown_shared_keys:
        raise ValueError(
            f"Shared settings have unowned keys: {sorted(unknown_shared_keys)}"
        )

    known_setting_keys: frozenset[str] = SHARED_SETTING_KEYS | LOCAL_SETTING_KEYS
    unknown_local_keys: set[str] = set(local_settings) - known_setting_keys
    if unknown_local_keys:
        raise ValueError(f"Pi settings have unowned keys: {sorted(unknown_local_keys)}")

    merged_settings: dict[str, object] = {
        **shared_settings,
        **{
            key: value
            for key, value in local_settings.items()
            if key in LOCAL_SETTING_KEYS
        },
    }
    if MODEL_THINKING_LEVELS_KEY in shared_settings:
        shared_levels: object = shared_settings[MODEL_THINKING_LEVELS_KEY]
        local_levels: object = local_settings.get(MODEL_THINKING_LEVELS_KEY, {})
        if not isinstance(shared_levels, dict) or not isinstance(local_levels, dict):
            raise TypeError(f"{MODEL_THINKING_LEVELS_KEY} must be a JSON object")
        merged_settings[MODEL_THINKING_LEVELS_KEY] = {**local_levels, **shared_levels}

    return merged_settings


def write_settings(path: Path, settings: dict[str, object]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    file_descriptor: int
    temporary_path_text: str
    file_descriptor, temporary_path_text = tempfile.mkstemp(dir=path.parent, text=True)
    temporary_path: Path = Path(temporary_path_text)

    try:
        with os.fdopen(file_descriptor, "w", encoding="utf-8") as settings_file:
            json.dump(settings, settings_file, indent=2)
            settings_file.write("\n")
        temporary_path.replace(path)
    finally:
        temporary_path.unlink(missing_ok=True)


def main() -> None:
    agent_directory: Path = Path.home() / AGENT_DIRECTORY_NAME / AGENT_SUBDIRECTORY_NAME
    shared_settings_path: Path = agent_directory / SHARED_SETTINGS_FILE_NAME
    pi_settings_path: Path = agent_directory / PI_SETTINGS_FILE_NAME
    shared_settings: dict[str, object] = read_settings(shared_settings_path)
    local_settings: dict[str, object] = read_settings(pi_settings_path)
    merged_settings: dict[str, object] = merge_settings(shared_settings, local_settings)
    write_settings(pi_settings_path, merged_settings)


if __name__ == "__main__":
    main()
