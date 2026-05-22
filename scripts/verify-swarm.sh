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

for skill in \
  skills/swarm/path-guard.md \
  skills/swarm/docs-sync-checker.md \
  skills/swarm/reachability-checker.md \
  skills/swarm/weak-test-detector.md \
  skills/swarm/cleanup-runner.md
do
  check_file "$skill"
done

for worker_skill in \
  skills/swarm/path-guard.md \
  skills/swarm/docs-sync-checker.md \
  skills/swarm/reachability-checker.md \
  skills/swarm/weak-test-detector.md \
  skills/swarm/cleanup-runner.md
do
  check_contains "$worker_skill" '"confidence"'
  check_contains "$worker_skill" '"escalation"'
  check_contains "$worker_skill" '"result_type"'
done

for agent in \
  .github/copilot/agents/swarm/path-guard.yaml \
  .github/copilot/agents/swarm/docs-sync-checker.yaml \
  .github/copilot/agents/swarm/reachability-checker.yaml \
  .github/copilot/agents/swarm/weak-test-detector.yaml \
  .github/copilot/agents/swarm/cleanup-runner.yaml
do
  check_file "$agent"
done

for config in \
  .github/copilot/config/swarm-triggers.yaml \
  .github/copilot/config/cleanup-policies.yaml \
  .github/copilot/config/reachability-smoke-tests.yaml
do
  check_file "$config"
done

check_contains .github/copilot/config/swarm-triggers.yaml "result.result_type"
check_contains .github/copilot/config/swarm-triggers.yaml "top-level \`result_type\`"
check_contains .github/copilot/config/swarm-triggers.yaml "path_guard:result.result_type == path_validation AND result.payload.invalid_paths[severity=critical].length > 0 AND result.payload.next_action.route == critic"
check_contains .github/copilot/config/swarm-triggers.yaml "reachability_checker:result.result_type == reachability_check"
check_contains .github/copilot/config/swarm-triggers.yaml "result.payload.invalid_paths[severity=critical].length > 0"
check_contains .github/copilot/config/swarm-triggers.yaml "result.payload.unavailable_commands.length > 0"
check_contains .github/copilot/config/swarm-triggers.yaml "result.payload.next_action.route == critic"
check_contains .github/copilot/config/swarm-triggers.yaml "path_guard:effective_result_type == path_validation AND result.payload.invalid_paths[severity=critical].length > 0 AND result.payload.next_action.route == critic"
check_contains .github/copilot/config/swarm-triggers.yaml "canonical envelope shape"

check_contains docs/team/TEAM.md "Swarm Mode Workers"
check_contains docs/team/TEAM.md "Handoff Envelope Contract"
check_contains docs/team/evolution-log.md "Swarm Error Categories"
check_contains docs/team/evolution-log.md "Swarm Monitoring Workflow"
check_file docs/team/swarm-production-pilot.md
check_contains docs/team/swarm-production-pilot.md "Swarm Production Pilot"
check_contains skills/orchestrate/SKILL.md "Swarm Mode"
check_contains skills/orchestrate/SKILL.md "Swarm Dispatch Triggers"
check_contains skills/orchestrate/SKILL.md "verify-swarm.sh"
check_contains skills/orchestrate/SKILL.md "result.payload.invalid_paths[severity=critical].length > 0"
check_contains skills/orchestrate/SKILL.md "result.payload.weak_tests.length > THRESHOLD (10)"
check_contains docs/team/TEAM.md '"confidence"'
check_contains docs/team/TEAM.md '"escalation"'

check_file scripts/verify-hive-leanctx.sh
check_file scripts/verify-hive-leanctx.ps1
check_contains README.md "skill mediator"
check_contains docs/team/TEAM.md "Mediator"

echo "Swarm verification passed."
