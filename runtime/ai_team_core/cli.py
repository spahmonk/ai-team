from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

from .evolve import evolve_project_profile
from .profile_store import profile_path_for_root, project_id_for_root, save_profile_for_root
from .profiler import build_project_profile


def _load_intent_payload(args: argparse.Namespace) -> dict | None:
    if args.intent_json and args.intent_file:
        raise ValueError("use either --intent-json or --intent-file, not both")

    if args.intent_json:
        loaded = json.loads(args.intent_json)
    elif args.intent_file:
        loaded = json.loads(Path(args.intent_file).read_text(encoding="utf-8"))
    else:
        return None

    if not isinstance(loaded, dict):
        raise ValueError("user-confirmed intent payload must be a JSON object")

    return loaded


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="ai-team-core")
    sub = parser.add_subparsers(dest="command", required=True)

    init_parser = sub.add_parser("init-project")
    init_parser.add_argument("--root", default=".")
    init_parser.add_argument("--dry-run", action="store_true")
    init_parser.add_argument("--intent-json")
    init_parser.add_argument("--intent-file")

    evolve_parser = sub.add_parser("evolve-project")
    evolve_parser.add_argument("--root", default=".")
    evolve_parser.add_argument("--dry-run", action="store_true")
    evolve_parser.add_argument("--confirm", action="store_true")
    sub.add_parser("project-status")
    sub.add_parser("serve-mcp")
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()

    if args.command == "init-project":
        try:
            intent_payload = _load_intent_payload(args)
            root_path = Path(args.root)
            profile = build_project_profile(root_path, intent_payload)
        except (json.JSONDecodeError, OSError, ValueError) as exc:
            parser.error(str(exc))

        profile_path = profile_path_for_root(root_path)
        profile["project_id"] = project_id_for_root(root_path)

        output = {
            **profile,
            "profile_path": str(profile_path),
            "dry_run": args.dry_run,
        }

        if not args.dry_run:
            save_profile_for_root(root_path, profile)

        print(json.dumps(output, indent=2, sort_keys=True))
    elif args.command == "evolve-project":
        try:
            result = evolve_project_profile(Path(args.root), args.dry_run, args.confirm)
        except (json.JSONDecodeError, OSError, ValueError) as exc:
            parser.error(str(exc))

        print(json.dumps(result, indent=2, sort_keys=True))
    elif args.command == "project-status":
        print(
            json.dumps(
                {
                    "status": "ready",
                    "commands": ["init-project", "evolve-project", "project-status", "serve-mcp"],
                },
                indent=2,
                sort_keys=True,
            )
        )
    elif args.command == "serve-mcp":
        print(
            json.dumps(
                {
                    "status": "ready",
                    "python_executable": sys.executable,
                    "python_version": sys.version.split()[0],
                },
                indent=2,
                sort_keys=True,
            )
        )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
