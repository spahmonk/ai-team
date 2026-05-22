#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

check_file() {
  local path="$1"
  [[ -f "$path" ]] || fail "missing file: $path"
}

check_contains() {
  local path="$1"
  local pattern="$2"
  grep -q "$pattern" "$path" || fail "missing pattern '$pattern' in $path"
}

check_file skills/mediator/SKILL.md
check_file skills/mediator.md
check_file agents/mediator.yaml
check_file .github/copilot/agents/mediator.yaml

for config in \
  .github/copilot/config/handoff-envelope.yaml \
  .github/copilot/config/risk-rules.yaml \
  .github/copilot/config/network-allowlist.yaml \
  .github/copilot/config/model-selection.yaml
do
  check_file "$config"
done

check_file docs/team/lean-ctx-hive-v2.1.md

check_contains agents/mediator.yaml "entry_point: true"
check_contains .github/copilot/agents/mediator.yaml "entry_point: true"

if grep -q "entry_point: true" agents/orchestrator.yaml; then
  fail "orchestrator still marked as entry point in agents/orchestrator.yaml"
fi
if grep -q "entry_point: true" .github/copilot/agents/orchestrator.yaml; then
  fail "orchestrator still marked as entry point in .github/copilot/agents/orchestrator.yaml"
fi

check_contains skills/mediator/SKILL.md "lean-ctx-first"
check_contains skills/mediator/SKILL.md "lean-ctx-ctx_read"
check_contains skills/mediator/SKILL.md "lean-ctx-ctx_compress"
check_contains skills/orchestrate/SKILL.md "Deterministic Policy Gate"
check_contains README.md "Mediator"
check_contains README.md "skill mediator"
check_contains docs/team/TEAM.md "Mediator"
check_contains docs/team/lean-ctx-hive-v2.1.md "semantic compression"

echo "Lean-ctx hive verification passed."
