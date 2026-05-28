from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

from .profile_schema import make_profile_template
from .role_cards import build_role_cards

MANIFEST_ALLOWLIST = (
    "package.json",
    "pyproject.toml",
    "go.mod",
    "Cargo.toml",
    "Makefile",
    ".github/workflows",
    "README.md",
    "CONTRIBUTING.md",
)

_STAGE_VALUES = {"prototype", "active", "stabilizing", "migration"}
_LIST_INTENT_FIELDS = (
    "near_term_goals",
    "do_not_break",
    "planned_migrations",
    "expected_task_types",
)


def _append_unique(values: list[str], candidate: str) -> None:
    if candidate and candidate not in values:
        values.append(candidate)


def _extract_package_commands(package_manifest: Path) -> dict[str, list[str]]:
    command_map: dict[str, list[str]] = {"build": [], "test": [], "lint": []}
    try:
        parsed = json.loads(package_manifest.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError, UnicodeDecodeError):
        return command_map

    scripts = parsed.get("scripts")
    if not isinstance(scripts, dict):
        return command_map

    script_to_command = {
        "build": "npm run build",
        "test": "npm test",
        "lint": "npm run lint",
    }
    for kind, normalized_command in script_to_command.items():
        script_value = scripts.get(kind)
        if isinstance(script_value, str) and script_value.strip():
            command_map[kind].append(normalized_command)

    return command_map


def _extract_makefile_commands(makefile_path: Path) -> dict[str, list[str]]:
    command_map: dict[str, list[str]] = {"build": [], "test": [], "lint": []}
    try:
        content = makefile_path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return command_map

    targets = {match.group(1) for match in re.finditer(r"^([A-Za-z0-9_.-]+):", content, flags=re.MULTILINE)}
    for target, kind in (("build", "build"), ("test", "test"), ("lint", "lint")):
        if target in targets:
            command_map[kind].append(f"make {target}")

    return command_map


def collect_user_confirmed_intent(intent_payload: dict[str, Any] | None = None) -> dict[str, Any]:
    intent = {
        "stage": "",
        "near_term_goals": [],
        "do_not_break": [],
        "planned_migrations": [],
        "expected_task_types": [],
    }
    if intent_payload is None:
        return intent

    stage_value = intent_payload.get("stage", "")
    if stage_value:
        if not isinstance(stage_value, str):
            raise ValueError("user_confirmed_intent.stage must be a string")
        normalized_stage = stage_value.strip().lower()
        if normalized_stage not in _STAGE_VALUES:
            allowed = ", ".join(sorted(_STAGE_VALUES))
            raise ValueError(f"user_confirmed_intent.stage must be one of: {allowed}")
        intent["stage"] = normalized_stage

    for field in _LIST_INTENT_FIELDS:
        raw_values = intent_payload.get(field, [])
        if raw_values is None:
            continue
        if not isinstance(raw_values, list):
            raise ValueError(f"user_confirmed_intent.{field} must be a list")
        for raw_value in raw_values:
            if isinstance(raw_value, str):
                cleaned = raw_value.strip()
                if cleaned:
                    _append_unique(intent[field], cleaned)

    return intent


def _collect_manifest_entries(root_path: Path) -> list[str]:
    entries: list[str] = []
    for name in MANIFEST_ALLOWLIST:
        manifest_path = root_path / name
        if name == ".github/workflows":
            if manifest_path.is_dir():
                _append_unique(entries, name)
                for workflow in sorted(manifest_path.glob("*.y*ml")):
                    _append_unique(entries, workflow.relative_to(root_path).as_posix())
            continue

        if manifest_path.is_file():
            _append_unique(entries, name)

    return entries


def build_project_profile(root_path: Path, intent_payload: dict[str, Any] | None = None) -> dict[str, Any]:
    normalized_root = root_path.resolve()
    profile = make_profile_template()
    profile["root_path"] = str(normalized_root)

    profile["repo_shape"] = _collect_manifest_entries(normalized_root)

    if "package.json" in profile["repo_shape"]:
        _append_unique(profile["detected_languages"], "javascript")
        _append_unique(profile["toolchains"], "npm")
        package_commands = _extract_package_commands(normalized_root / "package.json")
        for command_type, commands in package_commands.items():
            for command in commands:
                _append_unique(profile["commands"][command_type], command)

    if "pyproject.toml" in profile["repo_shape"]:
        _append_unique(profile["detected_languages"], "python")
        _append_unique(profile["toolchains"], "python")

    if "go.mod" in profile["repo_shape"]:
        _append_unique(profile["detected_languages"], "go")
        _append_unique(profile["toolchains"], "go")
        _append_unique(profile["commands"]["build"], "go build ./...")
        _append_unique(profile["commands"]["test"], "go test ./...")

    if "Cargo.toml" in profile["repo_shape"]:
        _append_unique(profile["detected_languages"], "rust")
        _append_unique(profile["toolchains"], "cargo")
        _append_unique(profile["commands"]["build"], "cargo build")
        _append_unique(profile["commands"]["test"], "cargo test")

    if "Makefile" in profile["repo_shape"]:
        _append_unique(profile["toolchains"], "make")
        make_commands = _extract_makefile_commands(normalized_root / "Makefile")
        for command_type, commands in make_commands.items():
            for command in commands:
                _append_unique(profile["commands"][command_type], command)

    profile["user_confirmed_intent"] = collect_user_confirmed_intent(intent_payload)
    profile["role_cards"] = build_role_cards(profile)

    return profile
