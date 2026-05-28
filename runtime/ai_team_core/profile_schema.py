from __future__ import annotations

from copy import deepcopy

PROFILE_VERSION = "1"

ROLE_CARD_NAMES = ("architect", "coder", "tester")

PROFILE_TEMPLATE = {
    "profile_version": PROFILE_VERSION,
    "project_id": "",
    "root_path": "",
    "detected_languages": [],
    "toolchains": [],
    "commands": {"build": [], "test": [], "lint": []},
    "repo_shape": [],
    "risk_surfaces": [],
    "conventions": [],
    "user_confirmed_intent": {
        "stage": "",
        "near_term_goals": [],
        "do_not_break": [],
        "planned_migrations": [],
        "expected_task_types": [],
    },
    "role_cards": {name: {} for name in ROLE_CARD_NAMES},
}


def make_profile_template() -> dict:
    return deepcopy(PROFILE_TEMPLATE)
