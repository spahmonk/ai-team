# Swarm Operational Hardening Design

**Problem:** Swarm Mode exists and the core routing model is in place, but four operational gaps remain: cleanup policy safety, reachability smoke verification, end-to-end swarm integration checks, and concrete monitoring hooks for evolution tracking.

**Recommended approach:** Add one small config surface per operational concern instead of expanding the worker schemas again. Keep workers capability-scoped, but move risky thresholds and smoke commands into explicit config so the Orchestrator and future workers can evolve without rewriting prose-only rules.

## Scope

This design covers:

1. Safer cleanup policy configuration for `cleanup-runner`
2. Reachability smoke-check configuration for `reachability-checker`
3. A repeatable swarm integration verification script
4. A monitoring playbook for appending swarm error categories consistently

This design does **not** add runtime executors for the workers. The repository still defines the team through skills, configs, and verification artifacts.

## Approach options

### 1. Minimal safe hardening (**recommended**)

- Add YAML policy files for cleanup and reachability
- Update worker skill docs to consume those policies
- Add a shell verification script for chained checks
- Add a monitoring workflow section in docs

**Why:** closes the real safety and operability gaps without inventing a new runtime layer.

### 2. Full runtime orchestration layer

- Build an executable swarm runner that parses worker output and executes checks directly

**Trade-off:** strongest validation, but too large for the current repo shape.

### 3. Docs-only hardening

- Update markdown guidance without adding configs or scripts

**Trade-off:** cheapest, but still leaves drift between intent and execution.

## Design

### Cleanup safety

Move retention rules out of prose and into `.github/copilot/config/cleanup-policies.yaml`.

Each cleanup zone defines:

- `patterns`
- `age_limit_days`
- `protected_patterns`
- `allow_process_cleanup`

`cleanup-runner` should reference this file directly and describe cleanup as policy-driven, not “older than 7 days” globally.

### Reachability smoke verification

Add `.github/copilot/config/reachability-smoke-tests.yaml` with:

- commands to locate
- smoke commands to execute
- expected exit behavior
- tool identifiers to confirm in repo/config surfaces

`reachability-checker` should explicitly distinguish:

1. command found in PATH
2. smoke command executed successfully
3. tool/config surface discovered

### Swarm integration verification

Add `scripts/verify-swarm.sh` as the single operator entry point.

The script should verify:

1. all 5 skill files exist
2. all 5 agent YAML files exist
3. the trigger config exists
4. the cleanup and reachability configs exist
5. required sections are present in `TEAM.md`, `evolution-log.md`, and `skills/orchestrate/SKILL.md`

This is a repository verification script, not a worker runtime.

### Monitoring hook

Keep monitoring lightweight and explicit:

- add a “Swarm Monitoring Workflow” section in `docs/team/evolution-log.md`
- document when to append entries
- define a weekly review rule for repeated categories
- point Chronicler to use the same category names already defined

## File map

- Create: `.github/copilot/config/cleanup-policies.yaml`
- Create: `.github/copilot/config/reachability-smoke-tests.yaml`
- Create: `scripts/verify-swarm.sh`
- Modify: `skills/swarm/cleanup-runner.md`
- Modify: `skills/swarm/reachability-checker.md`
- Modify: `skills/orchestrate/SKILL.md`
- Modify: `docs/team/evolution-log.md`

## Success criteria

- cleanup policy no longer depends on one hard-coded global 7-day rule
- reachability docs include smoke execution, not only PATH detection
- one command verifies the full swarm repository surface
- monitoring workflow is explicit enough to run without guesswork
