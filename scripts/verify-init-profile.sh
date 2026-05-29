#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

python3 -m runtime.ai_team_core.cli --help | grep -q "init-project"
python3 -m runtime.ai_team_core.cli --help | grep -q "evolve-project"
python3 -m runtime.ai_team_core.cli --help | grep -q "serve-mcp"

MISSING_PROFILE_FIXTURE="$ROOT/.verify-evolve-missing-profile-fixture"
rm -rf "$MISSING_PROFILE_FIXTURE"
mkdir -p "$MISSING_PROFILE_FIXTURE"
MISSING_PROFILE_DRY_RUN_OUTPUT="$(python3 -m runtime.ai_team_core.cli evolve-project --root "$MISSING_PROFILE_FIXTURE" --dry-run)"
echo "$MISSING_PROFILE_DRY_RUN_OUTPUT" | grep -q '"profile_not_found": true'
echo "$MISSING_PROFILE_DRY_RUN_OUTPUT" | grep -q '"changes": \[\]'
echo "$MISSING_PROFILE_DRY_RUN_OUTPUT" | grep -q '"requires_confirmation": false'
set +e
MISSING_PROFILE_ERROR_OUTPUT="$(python3 -m runtime.ai_team_core.cli evolve-project --root "$MISSING_PROFILE_FIXTURE" 2>&1)"
MISSING_PROFILE_EXIT_CODE=$?
set -e
[[ "$MISSING_PROFILE_EXIT_CODE" -ne 0 ]] || fail "evolve-project must fail when profile is missing"
echo "$MISSING_PROFILE_ERROR_OUTPUT" | grep -q "run init-project first"
rm -rf "$MISSING_PROFILE_FIXTURE"

PROFILE_OUTPUT="$(python3 -m runtime.ai_team_core.cli init-project --root . --dry-run)"
echo "$PROFILE_OUTPUT" | grep -q '"profile_version"'
echo "$PROFILE_OUTPUT" | grep -q '"user_confirmed_intent"'
echo "$PROFILE_OUTPUT" | grep -q '"role_cards"'

PROFILE_PATH="$(printf '%s' "$PROFILE_OUTPUT" | python3 -c 'import json,sys; print(json.load(sys.stdin)["profile_path"])')"
[[ "$PROFILE_PATH" = /* ]] || fail "profile_path must be absolute: $PROFILE_PATH"
[[ "$PROFILE_PATH" != "$ROOT"/* ]] || fail "profile_path must be outside repo root: $PROFILE_PATH"

FIXTURE_ROOT="$ROOT/.verify-init-profile-fixture"
rm -rf "$FIXTURE_ROOT"
mkdir -p "$FIXTURE_ROOT"
printf '{ "name": "demo", "scripts": { "test": "vitest run" } }\n' > "$FIXTURE_ROOT/package.json"
printf 'target/\nnode_modules/\n' > "$FIXTURE_ROOT/.gitignore"

fixture_profile_path() {
  python3 - "$1" <<'PY'
from pathlib import Path
import sys
from runtime.ai_team_core.profile_store import profile_path_for_root
print(profile_path_for_root(Path(sys.argv[1])))
PY
}

file_fingerprint() {
  python3 - "$1" <<'PY'
import hashlib
import json
import pathlib
import sys

p = pathlib.Path(sys.argv[1])
s = p.stat()
print(json.dumps({
    "sha256": hashlib.sha256(p.read_bytes()).hexdigest(),
    "size": s.st_size,
    "mtime_ns": s.st_mtime_ns,
    "ctime_ns": s.st_ctime_ns,
}, sort_keys=True))
PY
}

FIXTURE_PATH="$(fixture_profile_path "$FIXTURE_ROOT")"
FIXTURE_PATH_EXISTED=0
FIXTURE_PATH_BEFORE=""
if [[ -f "$FIXTURE_PATH" ]]; then
  FIXTURE_PATH_EXISTED=1
  FIXTURE_PATH_BEFORE="$(file_fingerprint "$FIXTURE_PATH")"
fi

FIXTURE_OUTPUT="$(python3 -m runtime.ai_team_core.cli init-project --root "$FIXTURE_ROOT" --dry-run)"
FIXTURE_OUTPUT_PATH="$(printf '%s' "$FIXTURE_OUTPUT" | python3 -c 'import json,sys; print(json.load(sys.stdin)["profile_path"])')"
[[ "$FIXTURE_OUTPUT_PATH" = "$FIXTURE_PATH" ]] || fail "fixture output profile_path mismatch: expected $FIXTURE_PATH, got $FIXTURE_OUTPUT_PATH"
[[ "$FIXTURE_PATH" != "$ROOT"/* ]] || fail "fixture profile_path must be outside repo root: $FIXTURE_PATH"
echo "$FIXTURE_OUTPUT" | grep -q '"package.json"'
echo "$FIXTURE_OUTPUT" | grep -q '"npm test"'
if [[ "$FIXTURE_PATH_EXISTED" -eq 1 ]]; then
  FIXTURE_PATH_AFTER="$(file_fingerprint "$FIXTURE_PATH")"
  [[ "$FIXTURE_PATH_AFTER" = "$FIXTURE_PATH_BEFORE" ]] || fail "dry-run must not modify existing profile file: $FIXTURE_PATH"
else
  [[ ! -f "$FIXTURE_PATH" ]] || fail "dry-run must not write profile file: $FIXTURE_PATH"
fi

python3 -m runtime.ai_team_core.cli init-project --root "$FIXTURE_ROOT" > /dev/null
FIXTURE_PATH_BEFORE_EVOLVE="$(file_fingerprint "$FIXTURE_PATH")"
python3 -m runtime.ai_team_core.cli evolve-project --root "$FIXTURE_ROOT" --dry-run > "$FIXTURE_ROOT/evolve.json"
grep -q '"changes"' "$FIXTURE_ROOT/evolve.json"
grep -q '"requires_confirmation"' "$FIXTURE_ROOT/evolve.json"
FIXTURE_PATH_AFTER_EVOLVE="$(file_fingerprint "$FIXTURE_PATH")"
[[ "$FIXTURE_PATH_AFTER_EVOLVE" = "$FIXTURE_PATH_BEFORE_EVOLVE" ]] || fail "evolve dry-run must not write profile file: $FIXTURE_PATH"

printf '{ "name": "demo", "scripts": { "test": "vitest run", "build": "vite build" } }\n' > "$FIXTURE_ROOT/package.json"
python3 -m runtime.ai_team_core.cli evolve-project --root "$FIXTURE_ROOT" --dry-run > "$FIXTURE_ROOT/evolve-after-change-dry-run.json"
grep -q '"requires_confirmation": true' "$FIXTURE_ROOT/evolve-after-change-dry-run.json"

FIXTURE_PATH_BEFORE_NO_CONFIRM="$(file_fingerprint "$FIXTURE_PATH")"
python3 -m runtime.ai_team_core.cli evolve-project --root "$FIXTURE_ROOT" > "$FIXTURE_ROOT/evolve-after-change-no-confirm.json"
grep -q '"requires_confirmation": true' "$FIXTURE_ROOT/evolve-after-change-no-confirm.json"
grep -q '"applied": false' "$FIXTURE_ROOT/evolve-after-change-no-confirm.json"
FIXTURE_PATH_AFTER_NO_CONFIRM="$(file_fingerprint "$FIXTURE_PATH")"
[[ "$FIXTURE_PATH_AFTER_NO_CONFIRM" = "$FIXTURE_PATH_BEFORE_NO_CONFIRM" ]] || fail "evolve without --confirm must not write profile file when changes exist: $FIXTURE_PATH"

python3 -m runtime.ai_team_core.cli evolve-project --root "$FIXTURE_ROOT" --confirm > "$FIXTURE_ROOT/evolve-after-change-confirmed.json"
grep -q '"requires_confirmation": false' "$FIXTURE_ROOT/evolve-after-change-confirmed.json"
grep -q '"applied": true' "$FIXTURE_ROOT/evolve-after-change-confirmed.json"
FIXTURE_PATH_AFTER_CONFIRM="$(file_fingerprint "$FIXTURE_PATH")"
[[ "$FIXTURE_PATH_AFTER_CONFIRM" != "$FIXTURE_PATH_AFTER_NO_CONFIRM" ]] || fail "evolve with --confirm must write profile file when changes exist: $FIXTURE_PATH"

python3 -m runtime.ai_team_core.cli evolve-project --root "$FIXTURE_ROOT" --dry-run > "$FIXTURE_ROOT/evolve-after-confirm-dry-run.json"
grep -q '"changes": \[\]' "$FIXTURE_ROOT/evolve-after-confirm-dry-run.json"
grep -q '"requires_confirmation": false' "$FIXTURE_ROOT/evolve-after-confirm-dry-run.json"

rm -rf "$FIXTURE_ROOT"

test -f skills/init-project/SKILL.md || fail "missing skill: skills/init-project/SKILL.md"
test -f skills/evolve-project/SKILL.md || fail "missing skill: skills/evolve-project/SKILL.md"
grep -q "skills/orchestrate/SKILL.md" agents/orchestrator.yaml || fail "orchestrator skill path must be skills/orchestrate/SKILL.md"
grep -q "skills/orchestrate/SKILL.md" .github/copilot/agents/orchestrator.yaml || fail "mirrored orchestrator skill path must be skills/orchestrate/SKILL.md"
grep -q "evolutionist" agents/orchestrator.yaml || fail "orchestrator must reference evolutionist"
grep -q "project profile" skills/mediator/SKILL.md || fail "mediator skill must mention project profile"
test -f scripts/install.ps1 || fail "missing installer: scripts/install.ps1"
grep -q "skill init-project" install.sh || fail "install.sh must guide to skill init-project"
grep -q "skill init-project" scripts/install.ps1 || fail "scripts/install.ps1 must guide to skill init-project"
test -f runtime/ai_team_core/policy.py || fail "missing policy layer: runtime/ai_team_core/policy.py"
grep -q "collect_profile_repo_shape" runtime/ai_team_core/profiler.py || fail "profiler must use policy repo-shape collector"
if grep -q "def build_profile" runtime/ai_team_core/profile_store.py; then
  fail "profile_store.py must not expose dead build_profile helper"
fi
if grep -q "def init_project_profile" runtime/ai_team_core/profile_store.py; then
  fail "profile_store.py must not expose dead init_project_profile helper"
fi
test -f skills/evolutionist/SKILL.md || fail "missing skill: skills/evolutionist/SKILL.md"
grep -q "skill: skills/evolutionist/SKILL.md" agents/evolutionist.yaml || fail "evolutionist must point to combined init/evolve skill"
grep -q "init-project" skills/evolutionist/SKILL.md || fail "evolutionist skill must cover init-project flow"
grep -q "evolve-project" skills/evolutionist/SKILL.md || fail "evolutionist skill must cover evolve-project flow"

for AGENT in orchestrator mediator evolutionist; do
  test -f ".github/copilot/agents/${AGENT}.yaml" || fail "missing mirrored agent: .github/copilot/agents/${AGENT}.yaml"
  diff -u "agents/${AGENT}.yaml" ".github/copilot/agents/${AGENT}.yaml" > /dev/null || fail "agent mirror drift detected for ${AGENT}.yaml"
done

require_file() {
  local path="$1"
  local message="$2"
  [[ -f "$path" ]] || fail "$message"
}

require_contains() {
  local path="$1"
  local needle="$2"
  local message="$3"
  grep -Fq -- "$needle" "$path" || fail "$message ($path): missing '$needle'"
}

require_contains README.md "init-project" "README must mention init-project"
require_contains README.md "evolve-project" "README must mention evolve-project"
require_file docs/team/product-overview.md "missing doc: docs/team/product-overview.md"
require_contains docs/team/product-overview.md "project profile" "product overview must mention project profile"
require_file docs/team/runtime-contract-layer.md "missing doc: docs/team/runtime-contract-layer.md"
require_contains docs/team/runtime-contract-layer.md "role card" "runtime contract layer must mention role cards"

require_file docs/team/project-profile.md "missing doc: docs/team/project-profile.md"
require_contains docs/team/project-profile.md "Что содержит profile" "project profile doc must describe profile contents"
require_contains docs/team/project-profile.md "profile_version" "project profile doc must mention schema version"
require_contains docs/team/project-profile.md "user_confirmed_intent" "project profile doc must explain explicit user intent"
require_contains docs/team/project-profile.md "~/.local/state/ai-team/profiles" "project profile doc must describe storage location"
require_contains docs/team/project-profile.md "Как удалить" "project profile doc must describe deletion/reset steps"
require_contains docs/team/project-profile.md "инферен" "project profile doc must state plans are not inferred"

require_file docs/team/mcp-core.md "missing doc: docs/team/mcp-core.md"
require_contains docs/team/mcp-core.md "MCP-first" "mcp-core doc must describe MCP-first positioning"
require_contains docs/team/mcp-core.md "Copilot CLI" "mcp-core doc must name Copilot CLI as the first adapter"
require_contains docs/team/mcp-core.md "Init/Evolve workflow" "mcp-core doc must describe init/evolve workflow"
require_contains docs/team/mcp-core.md "serve-mcp" "mcp-core doc must mention serve-mcp surface"
require_contains docs/team/mcp-core.md "инфер" "mcp-core doc must state plans are not inferred"
require_contains docs/team/mcp-core.md "curated/manual" "mcp-core doc must mention curated/manual repo-side evolution"

echo "Init profile verification passed."
