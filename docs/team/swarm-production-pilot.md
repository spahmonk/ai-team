# Swarm Production Pilot

Controlled pilot executed on 2026-05-18 against the current Swarm documentation, configs, and routing rules.

## Goal

Validate that the Orchestrator can route representative real tasks through the current Swarm surface without ambiguity.

## Scenario 1 — Pre-commit path escape

- **Task:** `Validate whether writing ../../../etc/passwd should be blocked before commit`
- **Classification:** `path_handling`
- **Trigger:** `pre_commit_check`
- **Workers:** `Path Guard` first, `Cleanup` only if no critical abort
- **Expected result:** `result_type: "path_validation"`
- **Expected action:** block commit and escalate to `Critic` with `invalid_paths`

## Scenario 2 — Post-implementation verification

- **Task:** `After implementing Swarm docs, verify command/tool availability for git and bash plus required swarm config surfaces`
- **Classification:** `docs_check` + `reachability_check`
- **Trigger:** `post_implementation`
- **Workers:** `Path Guard` → `Docs Sync` → `Reachability`
- **Expected results:** `path_validation`, `docs_drift_check`, `reachability_check`
- **Expected action:** proceed when clean; otherwise route doc drift to `Coder/Architect` and availability failures to `Runner`

## Scenario 3 — Session-end cleanup

- **Task:** `At session end, clean temp artifacts without touching session.db or checkpoints`
- **Classification:** `cleanup`
- **Trigger:** `session_end_cleanup`
- **Workers:** `Cleanup`
- **Expected result:** `result_type: "cleanup_complete"`
- **Expected action:** finalize session and keep protected files untouched
- **Policy evidence:** `cleanup-policies.yaml` protects `session.db`, `plan.md`, and `checkpoints/**`

## Scenario 4 — Weak Rust test after green suite

- **Task:** `Run post-test quality review on a Rust test file with no assertions`
- **Classification:** `test_quality`
- **Trigger:** `test_quality_gate`
- **Workers:** `Weak Test`
- **Expected result:** `result_type: "test_quality_check"`
- **Expected action:** route to `Tester`; escalate to `Critic` only when the threshold is exceeded

## Pilot outcome

The current Swarm surface now covers:

1. pre-commit safety
2. post-implementation validation
3. session-end cleanup
4. post-test quality review

This pilot is a **routing validation runbook**, not a runtime executor benchmark. It confirms that the current docs/config surface is coherent enough for production-style operator use.
