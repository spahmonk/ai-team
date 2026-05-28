from __future__ import annotations

from typing import Any


def build_role_cards(profile: dict[str, Any]) -> dict[str, dict[str, Any]]:
    intent = profile.get("user_confirmed_intent", {})
    commands = profile.get("commands", {})

    return {
        "architect": {
            "project_stage": intent.get("stage", ""),
            "near_term_goals": intent.get("near_term_goals", []),
            "planned_migrations": intent.get("planned_migrations", []),
            "repo_shape": profile.get("repo_shape", []),
            "risk_surfaces": profile.get("risk_surfaces", []),
        },
        "coder": {
            "languages": profile.get("detected_languages", []),
            "toolchains": profile.get("toolchains", []),
            "build_commands": commands.get("build", []),
            "lint_commands": commands.get("lint", []),
            "conventions": profile.get("conventions", []),
            "do_not_break": intent.get("do_not_break", []),
            "expected_task_types": intent.get("expected_task_types", []),
        },
        "tester": {
            "test_commands": commands.get("test", []),
            "risk_surfaces": profile.get("risk_surfaces", []),
            "do_not_break": intent.get("do_not_break", []),
            "expected_task_types": intent.get("expected_task_types", []),
        },
    }
