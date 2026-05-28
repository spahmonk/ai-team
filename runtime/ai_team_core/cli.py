from __future__ import annotations

import argparse


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="ai-team-core")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("init-project")
    sub.add_parser("evolve-project")
    sub.add_parser("project-status")
    sub.add_parser("serve-mcp")
    return parser


def main() -> int:
    parser = build_parser()
    parser.parse_args()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
