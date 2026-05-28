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

FIXTURE_OUTPUT="$(python3 -m runtime.ai_team_core.cli init-project --root "$FIXTURE_ROOT" --dry-run)"
FIXTURE_PATH="$(printf '%s' "$FIXTURE_OUTPUT" | python3 -c 'import json,sys; print(json.load(sys.stdin)["profile_path"])')"
[[ "$FIXTURE_PATH" != "$ROOT"/* ]] || fail "fixture profile_path must be outside repo root: $FIXTURE_PATH"
[[ ! -f "$FIXTURE_PATH" ]] || fail "dry-run must not write profile file: $FIXTURE_PATH"

rm -rf "$FIXTURE_ROOT"

echo "Init profile verification passed."
