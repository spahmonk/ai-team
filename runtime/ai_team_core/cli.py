from __future__ import annotations

import argparse
import json
from pathlib import Path

from .profile_store import init_project_profile


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="ai-team-core")
    sub = parser.add_subparsers(dest="command", required=True)

    init_parser = sub.add_parser("init-project")
    init_parser.add_argument("--root", default=".")
    init_parser.add_argument("--dry-run", action="store_true")

    sub.add_parser("evolve-project")
    sub.add_parser("project-status")
    sub.add_parser("serve-mcp")
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()

    if args.command == "init-project":
        output = init_project_profile(Path(args.root), dry_run=args.dry_run)
        print(json.dumps(output, indent=2, sort_keys=True))

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
