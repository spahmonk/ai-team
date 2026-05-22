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
  grep -Fq "$pattern" "$path" || fail "missing pattern '$pattern' in $path"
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
check_contains .github/copilot/config/handoff-envelope.yaml "mediator_to_orchestrator:"
check_contains .github/copilot/config/handoff-envelope.yaml "required_fields:"
check_contains .github/copilot/config/handoff-envelope.yaml "        - confidence"
check_contains .github/copilot/config/handoff-envelope.yaml "        - escalation"
check_contains .github/copilot/config/handoff-envelope.yaml 'confidence: {type: enum, values: [high, medium, low]}'
check_contains .github/copilot/config/handoff-envelope.yaml "escalation:"
check_contains .github/copilot/config/model-selection.yaml "tier_transition_semantics:"
check_contains .github/copilot/config/model-selection.yaml 'bump_one_tier: "Apply tier_transitions exactly once per evaluation; multiple triggers never skip tiers."'
check_contains .github/copilot/config/model-selection.yaml 'candidate_selection: "After transition, pick the cheapest candidate that satisfies the resulting tier and constraints."'
check_contains .github/copilot/config/model-selection.yaml "tier_transitions:"
check_contains .github/copilot/config/model-selection.yaml "cheap: standard"
check_contains .github/copilot/config/model-selection.yaml "standard: premium"
check_contains .github/copilot/config/model-selection.yaml "premium: premium"
for skill in \
  skills/orchestrate/SKILL.md \
  skills/architect/SKILL.md \
  skills/scout/SKILL.md \
  skills/coder/SKILL.md \
  skills/tester/SKILL.md \
  skills/chronicler/SKILL.md
do
  check_contains "$skill" "Если эти инструменты недоступны в runtime"
  check_contains "$skill" "сначала краткое summary"
  check_contains "$skill" "затем точечные file refs"
  check_contains "$skill" "только потом расширение контекста"
done
check_contains README.md "Mediator"
check_contains README.md "skill mediator"
check_contains docs/team/TEAM.md "Mediator"
check_contains docs/team/lean-ctx-hive-v2.1.md "semantic compression"

echo "Lean-ctx hive verification passed."
