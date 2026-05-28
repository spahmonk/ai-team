from __future__ import annotations

import hashlib
import json
import os
import sys
from pathlib import Path

from .profile_schema import make_profile_template


def _platform_state_dir() -> Path:
    home = Path.home()
    if sys.platform == "darwin":
        return home / "Library" / "Application Support"
    if os.name == "nt":
        local_app_data = os.environ.get("LOCALAPPDATA")
        if local_app_data:
            return Path(local_app_data)
        app_data = os.environ.get("APPDATA")
        if app_data:
            return Path(app_data)
        return home / "AppData" / "Local"

    xdg_state_home = os.environ.get("XDG_STATE_HOME")
    if xdg_state_home:
        return Path(xdg_state_home)
    return home / ".local" / "state"


def profiles_dir() -> Path:
    return _platform_state_dir() / "ai-team" / "profiles"


def project_id_for_root(root_path: Path) -> str:
    normalized_root = str(root_path.resolve())
    digest = hashlib.sha256(normalized_root.encode("utf-8")).hexdigest()
    return digest[:16]


def profile_path_for_root(root_path: Path) -> Path:
    return profiles_dir() / f"{project_id_for_root(root_path)}.json"


def load_profile_for_root(root_path: Path) -> dict:
    profile_path = profile_path_for_root(root_path)
    return json.loads(profile_path.read_text(encoding="utf-8"))


def save_profile_for_root(root_path: Path, profile: dict) -> Path:
    profile_path = profile_path_for_root(root_path)
    profile_path.parent.mkdir(parents=True, exist_ok=True)
    profile_path.write_text(json.dumps(profile, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    return profile_path


def build_profile(root_path: Path) -> dict:
    normalized_root = root_path.resolve()
    profile = make_profile_template()
    profile["project_id"] = project_id_for_root(normalized_root)
    profile["root_path"] = str(normalized_root)
    return profile


def init_project_profile(root_path: Path, dry_run: bool) -> dict:
    profile = build_profile(root_path)
    profile_path = profile_path_for_root(root_path)
    output = {
        **profile,
        "profile_path": str(profile_path),
        "dry_run": dry_run,
    }

    if not dry_run:
        save_profile_for_root(root_path, profile)

    return output
