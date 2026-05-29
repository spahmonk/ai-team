# AI Team MCP-first Init and Evolution Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first MCP-first local core for `ai-team`, add explicit `init-project` / `evolve-project` flows, and make the current Copilot CLI plugin consume a safe local project profile without breaking the mediator-first workflow.

**Architecture:** Keep the existing plugin as the first UX adapter, but move durable project intelligence into a local MCP-backed core with explicit profile storage outside the repo. Use lean-ctx-first profiling plus a short user-confirmed project-intent step so downstream agents receive compact role cards rather than broad ad-hoc repo scans.

**Tech Stack:** Existing Copilot CLI plugin structure, YAML agent definitions, SKILL.md skills, shell/PowerShell installers, Python 3 standard library for local runtime/profile storage, Markdown docs, existing verification scripts plus targeted new verification for init/evolve/profile behavior.

---

## File map

### Create
- `runtime/ai_team_core/__init__.py` — package marker for the local runtime.
- `runtime/ai_team_core/server.py` — MCP entrypoint and command dispatch.
- `runtime/ai_team_core/profile_schema.py` — canonical project profile and role-card shapes.
- `runtime/ai_team_core/profiler.py` — lean-ctx-first manifest/config discovery.
- `runtime/ai_team_core/profile_store.py` — local profile persistence outside repos.
- `runtime/ai_team_core/role_cards.py` — Architect/Coder/Tester card generation.
- `runtime/ai_team_core/evolve.py` — diff builder and evolve write flow.
- `runtime/ai_team_core/policy.py` — profile read/write guards and allowlist/blocklist logic.
- `runtime/ai_team_core/cli.py` — CLI wrapper used by plugin skills and install diagnostics.
- `skills/init-project/SKILL.md` — explicit project bootstrap skill.
- `skills/evolve-project/SKILL.md` — explicit profile refresh skill.
- `agents/evolutionist.yaml` — agent/role for profile creation and evolution tasks.
- `scripts/install.ps1` — Windows installer matching the shell installer surface.
- `scripts/verify-init-profile.sh` — verification script for init/evolve/profile invariants.
- `scripts/verify-init-profile.ps1` — Windows verification parity.
- `docs/team/project-profile.md` — user-facing explanation of profile contents, location, and deletion.
- `docs/team/mcp-core.md` — user/admin-facing runtime overview for the local MCP core.

### Modify
- `install.sh` — install runtime files, register plugin, point users to `skill init-project`, and check Python availability.
- `README.md` — reposition product as MCP-first local intelligence layer with CLI bootstrap.
- `docs/team/product-overview.md` — add init/evolve journey and MCP-first framing.
- `docs/team/evolution-strategy.md` — align local project profiling with existing client-local evolution boundaries.
- `docs/team/runtime-contract-layer.md` — add profile refs / role-card refs as contract-supported context surfaces.
- `agents/mediator.yaml` — allow mediator to route through project-aware init/profile surfaces.
- `agents/orchestrator.yaml` — allow orchestrator to consume role-card-aware handoffs.
- `skills/mediator/SKILL.md` — teach mediator when to request/use project profiles.
- `skills/orchestrate/SKILL.md` — teach orchestrator how to request role-specific context.
- `skills/mediator.md` — keep compatibility bridge accurate if canonical skill wording changes.

### Tests / verification
- Existing: `scripts/verify-swarm.sh`
- Existing: `scripts/verify-hive-leanctx.sh`
- New: `scripts/verify-init-profile.sh`
- New: `scripts/verify-init-profile.ps1`

## Task 1: Scaffold the MCP-first local runtime

**Files:**
- Create: `runtime/ai_team_core/__init__.py`
- Create: `runtime/ai_team_core/server.py`
- Create: `runtime/ai_team_core/cli.py`
- Create: `runtime/ai_team_core/profile_schema.py`

- [ ] **Step 1: Write the failing runtime smoke test/check**

Create `scripts/verify-init-profile.sh` with an initial failing check that expects the runtime CLI to expose the planned commands:

```bash
#!/usr/bin/env bash
set -euo pipefail

python3 -m runtime.ai_team_core.cli --help | grep -q "init-project"
python3 -m runtime.ai_team_core.cli --help | grep -q "evolve-project"
python3 -m runtime.ai_team_core.cli --help | grep -q "serve-mcp"
```

- [ ] **Step 2: Run the check to verify it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because `runtime.ai_team_core.cli` does not exist yet.

- [ ] **Step 3: Add the minimal runtime package and CLI entrypoint**

Create the first package skeleton and CLI command table:

```python
# runtime/ai_team_core/cli.py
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
```

Add the initial server and schema placeholders as real code files, not empty stubs:

```python
# runtime/ai_team_core/profile_schema.py
PROFILE_VERSION = "1"

ROLE_CARD_NAMES = ("architect", "coder", "tester")
```

```python
# runtime/ai_team_core/server.py
from __future__ import annotations


def serve() -> int:
    return 0
```

- [ ] **Step 4: Run the check to verify it passes**

Run: `bash scripts/verify-init-profile.sh`  
Expected: PASS for the command-surface check.

- [ ] **Step 5: Commit**

```bash
git add runtime/ai_team_core/__init__.py runtime/ai_team_core/cli.py runtime/ai_team_core/profile_schema.py runtime/ai_team_core/server.py scripts/verify-init-profile.sh
git commit -m "feat: scaffold ai-team local runtime core"
```

## Task 2: Implement project profile schema and local store

**Files:**
- Create: `runtime/ai_team_core/profile_store.py`
- Modify: `runtime/ai_team_core/profile_schema.py`
- Test: `scripts/verify-init-profile.sh`

- [ ] **Step 1: Extend the failing verification with storage expectations**

Append checks that validate the runtime writes profiles outside the repo and emits the required top-level fields:

```bash
PROFILE_OUTPUT="$(python3 -m runtime.ai_team_core.cli init-project --root . --dry-run)"
echo "$PROFILE_OUTPUT" | grep -q '"profile_version"'
echo "$PROFILE_OUTPUT" | grep -q '"user_confirmed_intent"'
echo "$PROFILE_OUTPUT" | grep -q '"role_cards"'
```

- [ ] **Step 2: Run the verification to confirm it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because `init-project --dry-run` does not emit the structured profile yet.

- [ ] **Step 3: Implement the profile shape and storage layout**

Use an explicit structure like:

```python
PROFILE_TEMPLATE = {
    "profile_version": "1",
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
    "role_cards": {
        "architect": {},
        "coder": {},
        "tester": {},
    },
}
```

Persist it under a user-local directory chosen by platform-aware helper code, never under the repository root.

- [ ] **Step 4: Re-run the verification**

Run: `bash scripts/verify-init-profile.sh`  
Expected: PASS for dry-run structure checks and profile-path invariants.

- [ ] **Step 5: Commit**

```bash
git add runtime/ai_team_core/profile_schema.py runtime/ai_team_core/profile_store.py scripts/verify-init-profile.sh
git commit -m "feat: add local project profile schema and storage"
```

## Task 3: Add lean-ctx-first profiling and explicit user-confirmed project intent

**Files:**
- Create: `runtime/ai_team_core/profiler.py`
- Create: `runtime/ai_team_core/role_cards.py`
- Modify: `runtime/ai_team_core/cli.py`
- Test: `scripts/verify-init-profile.sh`

- [ ] **Step 1: Add a failing verification for manifest-first profiling**

Add checks that create a temp repo fixture and expect `init-project --dry-run` to detect manifests and avoid deep scanning by default:

```bash
TMP_REPO="$(mktemp -d)"
printf '{ "name": "demo", "scripts": { "test": "npm test" } }\n' > "$TMP_REPO/package.json"
printf 'target/\nnode_modules/\n' > "$TMP_REPO/.gitignore"
python3 -m runtime.ai_team_core.cli init-project --root "$TMP_REPO" --dry-run > "$TMP_REPO/out.json"
grep -q '"package.json"' "$TMP_REPO/out.json"
grep -q '"npm test"' "$TMP_REPO/out.json"
```

- [ ] **Step 2: Run the verification to confirm it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because manifest detection and command extraction are not implemented.

- [ ] **Step 3: Implement lean-ctx-first profiling**

In `profiler.py`, start with an allowlist-driven pass over files such as:

```python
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
```

Add a separate collection path for user-confirmed project intent so the system can store:

```python
{
    "stage": "prototype|active|stabilizing|migration",
    "near_term_goals": ["..."],
    "do_not_break": ["..."],
    "planned_migrations": ["..."],
    "expected_task_types": ["..."],
}
```

Generate the first role-card projections from those facts.

- [ ] **Step 4: Re-run the verification**

Run: `bash scripts/verify-init-profile.sh`  
Expected: PASS and the profile output should show manifest-derived commands plus empty-or-provided user intent fields.

- [ ] **Step 5: Commit**

```bash
git add runtime/ai_team_core/profiler.py runtime/ai_team_core/role_cards.py runtime/ai_team_core/cli.py scripts/verify-init-profile.sh
git commit -m "feat: add lean-ctx project profiling and role cards"
```

## Task 4: Implement explicit evolve-project with diff-and-confirm behavior

**Files:**
- Create: `runtime/ai_team_core/evolve.py`
- Modify: `runtime/ai_team_core/cli.py`
- Modify: `runtime/ai_team_core/profile_store.py`
- Test: `scripts/verify-init-profile.sh`

- [ ] **Step 1: Add a failing evolve verification**

Extend the verification script to:

```bash
python3 -m runtime.ai_team_core.cli evolve-project --root "$TMP_REPO" --dry-run > "$TMP_REPO/evolve.json"
grep -q '"changes"' "$TMP_REPO/evolve.json"
grep -q '"requires_confirmation"' "$TMP_REPO/evolve.json"
```

- [ ] **Step 2: Run the verification to confirm it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because evolve diff output does not exist yet.

- [ ] **Step 3: Implement the minimal evolve diff flow**

Add code that compares the saved profile and the newly profiled candidate and emits:

```python
{
    "changes": [
        {"field": "commands.test", "before": ["cargo test"], "after": ["cargo test --workspace"]},
    ],
    "requires_confirmation": True,
}
```

Writes must only occur when an explicit confirm flag is present.

- [ ] **Step 4: Re-run the verification**

Run: `bash scripts/verify-init-profile.sh`  
Expected: PASS with a dry-run diff and no silent writes.

- [ ] **Step 5: Commit**

```bash
git add runtime/ai_team_core/evolve.py runtime/ai_team_core/cli.py runtime/ai_team_core/profile_store.py scripts/verify-init-profile.sh
git commit -m "feat: add explicit project evolution flow"
```

## Task 5: Wire init/evolve into skills and agent definitions

**Files:**
- Create: `skills/init-project/SKILL.md`
- Create: `skills/evolve-project/SKILL.md`
- Create: `agents/evolutionist.yaml`
- Modify: `agents/mediator.yaml`
- Modify: `agents/orchestrator.yaml`
- Modify: `skills/mediator/SKILL.md`
- Modify: `skills/mediator.md`
- Modify: `skills/orchestrate/SKILL.md`

- [ ] **Step 1: Add failing verification for skill/agent discoverability**

Extend the verification script with checks like:

```bash
test -f skills/init-project/SKILL.md
test -f skills/evolve-project/SKILL.md
grep -q "evolutionist" agents/orchestrator.yaml
grep -q "project profile" skills/mediator/SKILL.md
```

- [ ] **Step 2: Run the verification to confirm it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because the new skills and agent wiring do not exist yet.

- [ ] **Step 3: Add the new skills and route definitions**

Create the new agent config in this shape:

```yaml
name: evolutionist
description: Project bootstrap and evolution specialist — builds and refreshes local project profiles
model: gpt-5-mini
agent_type: general-purpose
role: analyze
skill: skills/evolve-project/SKILL.md
```

Update mediator/orchestrator guidance so:

- mediator suggests `init-project` when a profile is missing or stale;
- orchestrator requests `context.for_role` / role-card refs instead of broad repo scans when a profile exists.

- [ ] **Step 4: Re-run the verification**

Run: `bash scripts/verify-init-profile.sh`  
Expected: PASS for skill presence and routing references.

- [ ] **Step 5: Commit**

```bash
git add skills/init-project/SKILL.md skills/evolve-project/SKILL.md agents/evolutionist.yaml agents/mediator.yaml agents/orchestrator.yaml skills/mediator/SKILL.md skills/mediator.md skills/orchestrate/SKILL.md scripts/verify-init-profile.sh
git commit -m "feat: wire project init and evolution into ai-team routing"
```

## Task 6: Add cross-platform install and runtime bootstrap

**Files:**
- Create: `scripts/install.ps1`
- Modify: `install.sh`
- Modify: `runtime/ai_team_core/cli.py`
- Test: `scripts/verify-init-profile.sh`
- Test: `scripts/verify-init-profile.ps1`

- [ ] **Step 1: Add failing install-surface checks**

Create a PowerShell verification companion and extend the shell verifier:

```powershell
Test-Path scripts/install.ps1 | Should -BeTrue
Select-String -Path install.sh -Pattern 'skill init-project' | Out-Null
Select-String -Path scripts/install.ps1 -Pattern 'skill init-project' | Out-Null
```

- [ ] **Step 2: Run verification to confirm it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because the Windows installer and updated install messaging are missing.

- [ ] **Step 3: Implement the installers**

Ensure both installers:

- install the plugin payload;
- register it in the expected Copilot settings surface;
- surface Python/runtime prerequisites clearly;
- end with guidance similar to:

```text
Restart Copilot CLI, then run:
  skill init-project
```

- [ ] **Step 4: Re-run verification**

Run: `bash scripts/verify-init-profile.sh`  
Run: `pwsh -File scripts/verify-init-profile.ps1`  
Expected: PASS on both Unix and PowerShell checks.

- [ ] **Step 5: Commit**

```bash
git add install.sh scripts/install.ps1 scripts/verify-init-profile.sh scripts/verify-init-profile.ps1
git commit -m "feat: add cross-platform ai-team runtime bootstrap"
```

## Task 7: Update docs and runtime contract surfaces

**Files:**
- Create: `docs/team/project-profile.md`
- Create: `docs/team/mcp-core.md`
- Modify: `README.md`
- Modify: `docs/team/product-overview.md`
- Modify: `docs/team/evolution-strategy.md`
- Modify: `docs/team/runtime-contract-layer.md`

- [ ] **Step 1: Add failing documentation checks**

Extend the verification script with expectations:

```bash
grep -q "init-project" README.md
grep -q "evolve-project" README.md
grep -q "project profile" docs/team/product-overview.md
grep -q "role card" docs/team/runtime-contract-layer.md
test -f docs/team/project-profile.md
test -f docs/team/mcp-core.md
```

- [ ] **Step 2: Run verification to confirm it fails**

Run: `bash scripts/verify-init-profile.sh`  
Expected: FAIL because the docs have not been updated yet.

- [ ] **Step 3: Update docs to match the shipped behavior**

Cover these exact topics:

- MCP-first positioning with Copilot CLI as the first adapter;
- init/evolve workflow;
- what the project profile contains;
- where local profile data lives and how to delete it;
- that project plans come from explicit user answers, not inference;
- that repo-side evolution remains curated/manual.

- [ ] **Step 4: Re-run documentation and existing verification**

Run: `bash scripts/verify-init-profile.sh`  
Run: `bash scripts/verify-swarm.sh`  
Run: `bash scripts/verify-hive-leanctx.sh`  
Expected: PASS across the new and existing checks.

- [ ] **Step 5: Commit**

```bash
git add README.md docs/team/product-overview.md docs/team/evolution-strategy.md docs/team/runtime-contract-layer.md docs/team/project-profile.md docs/team/mcp-core.md scripts/verify-init-profile.sh
git commit -m "docs: describe MCP core and project profile flows"
```

## Task 8: Final integration verification and cleanup

**Files:**
- Verify: `runtime/ai_team_core/*`
- Verify: `skills/init-project/SKILL.md`
- Verify: `skills/evolve-project/SKILL.md`
- Verify: `agents/evolutionist.yaml`
- Verify: installers and docs updated above

- [ ] **Step 1: Run the full verification stack**

Run:

```bash
bash scripts/verify-init-profile.sh
bash scripts/verify-swarm.sh
bash scripts/verify-hive-leanctx.sh
python3 -m runtime.ai_team_core.cli init-project --root . --dry-run
python3 -m runtime.ai_team_core.cli evolve-project --root . --dry-run
```

Expected: PASS, with dry-run profile/evolve output and no repo-local profile writes.

- [ ] **Step 2: Spot-check no unsafe durable outputs landed in the repo**

Run:

```bash
git --no-pager status --short
find . -maxdepth 3 \( -name '*.jsonl' -o -name 'profile.json' -o -name 'evidence.json' \) | cat
```

Expected: no unexpected local profile artifacts inside the repository tree.

- [ ] **Step 3: Prepare the final integration commit**

```bash
git add runtime/ai_team_core skills/init-project skills/evolve-project agents/evolutionist.yaml install.sh scripts/install.ps1 scripts/verify-init-profile.sh scripts/verify-init-profile.ps1 README.md docs/team/product-overview.md docs/team/evolution-strategy.md docs/team/runtime-contract-layer.md docs/team/project-profile.md docs/team/mcp-core.md
git commit -m "feat: add MCP-first project init and evolution flow"
```

- [ ] **Step 4: Request review**

Use the repo’s normal review flow after the final integration commit so the new runtime, skills, docs, and installers are checked together.

## Self-review coverage

- **Spec coverage:** Architecture, init/evolve flow, local storage, role cards, safety boundaries, contract updates, docs, rollout foundation, and adapter positioning all map to Tasks 1-8.
- **No placeholders:** Each task names exact files, concrete commands, and expected outputs.
- **Consistency:** The plan uses one runtime package (`runtime/ai_team_core`), one profile concept, one evolve flow, and one role-card model throughout.
