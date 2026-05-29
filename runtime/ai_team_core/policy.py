from __future__ import annotations

from pathlib import Path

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


def _append_unique(values: list[str], candidate: str) -> None:
    if candidate and candidate not in values:
        values.append(candidate)


def collect_profile_repo_shape(root_path: Path) -> list[str]:
    normalized_root = root_path.resolve()
    entries: list[str] = []

    for name in MANIFEST_ALLOWLIST:
        manifest_path = normalized_root / name
        if name == ".github/workflows":
            if manifest_path.is_dir():
                _append_unique(entries, name)
                for workflow in sorted(manifest_path.glob("*.y*ml")):
                    relative = workflow.relative_to(normalized_root).as_posix()
                    if relative.startswith(".github/workflows/"):
                        _append_unique(entries, relative)
            continue

        if manifest_path.is_file():
            _append_unique(entries, name)

    return entries
