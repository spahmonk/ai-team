from __future__ import annotations

from pathlib import Path
from typing import Any

from .profile_store import load_profile_for_root, profile_path_for_root, project_id_for_root, save_profile_for_root
from .profiler import build_project_profile


_MISSING = object()
_MISSING_PAYLOAD = {"missing": True}


def _normalize_diff_value(value: Any) -> Any:
    return _MISSING_PAYLOAD if value is _MISSING else value


def _diff_profiles(before: Any, after: Any, path: str = "") -> list[dict[str, Any]]:
    if isinstance(before, dict) and isinstance(after, dict):
        changes: list[dict[str, Any]] = []
        for key in sorted(set(before) | set(after)):
            child_path = f"{path}.{key}" if path else str(key)
            before_value = before[key] if key in before else _MISSING
            after_value = after[key] if key in after else _MISSING
            changes.extend(_diff_profiles(before_value, after_value, child_path))
        return changes

    if before != after:
        return [
            {
                "field": path,
                "before": _normalize_diff_value(before),
                "after": _normalize_diff_value(after),
            }
        ]

    return []


def evolve_project_profile(root_path: Path, dry_run: bool, confirm: bool) -> dict[str, Any]:
    normalized_root = root_path.resolve()
    project_id = project_id_for_root(normalized_root)
    profile_path = profile_path_for_root(normalized_root)

    try:
        existing_profile = load_profile_for_root(normalized_root)
    except FileNotFoundError:
        if not dry_run:
            raise ValueError(
                f"project profile not found at {profile_path}; run init-project first for this root"
            ) from None

        return {
            "project_id": project_id,
            "profile_path": str(profile_path),
            "dry_run": True,
            "profile_not_found": True,
            "changes": [],
            "requires_confirmation": False,
            "applied": False,
        }

    intent_payload = None
    if isinstance(existing_profile, dict):
        candidate_intent = existing_profile.get("user_confirmed_intent")
        if isinstance(candidate_intent, dict):
            intent_payload = candidate_intent

    candidate_profile = build_project_profile(normalized_root, intent_payload)
    candidate_profile["project_id"] = project_id

    changes = _diff_profiles(existing_profile, candidate_profile)
    requires_confirmation = bool(changes) and not confirm
    applied = False

    if changes and not dry_run and confirm:
        save_profile_for_root(normalized_root, candidate_profile)
        applied = True

    return {
        "project_id": project_id,
        "profile_path": str(profile_path),
        "dry_run": dry_run,
        "profile_not_found": False,
        "changes": changes,
        "requires_confirmation": requires_confirmation,
        "applied": applied,
    }
