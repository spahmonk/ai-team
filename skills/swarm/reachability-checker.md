# Reachability Checker — Swarm Worker

Verifies that claimed commands and tools are actually executable end-to-end, including smoke execution.

## Input

```json
{
  "commands": ["git", "bash"],
  "repo_surfaces": ["skills/orchestrate/SKILL.md", ".github/copilot/config/swarm-triggers.yaml"],
  "smoke_profile": ".github/copilot/config/reachability-smoke-tests.yaml",
  "project_root": "/home/monk/Workshop/ai-team"
}
```

## Output (Handoff Envelope)

```json
{
  "result": {
    "result_type": "reachability_check",
    "payload": {
      "commands_checked": ["git", "bash"],
      "available_commands": ["git", "bash"],
      "unavailable_commands": [],
      "smoke_passed_commands": ["git", "bash"],
      "smoke_failed_commands": [],
      "tools_checked": ["Swarm Mode", "dispatch_routes"],
      "available_tools": ["Swarm Mode", "dispatch_routes"],
      "unavailable_tools": [],
      "summary": "All 2 commands passed discovery + smoke checks and required swarm surfaces were found",
      "next_action": {
        "route": "orchestrator",
        "reason": "Environment ready"
      }
    }
  },
  "confidence": "high",
  "escalation": {
    "needs_full_context": false,
    "needs_retry": false,
    "requested_focus_paths": [],
    "requested_semantic_queries": [],
    "reason": ""
  }
}
```

## Algorithm

1. Load `.github/copilot/config/reachability-smoke-tests.yaml`
2. For each command:
   - run `discover` to prove it is in PATH
   - run `smoke` to prove it executes successfully
3. For each configured repo surface:
   - verify the file exists
   - verify every `required_term` is present
4. Add command failures to `unavailable_commands` or `smoke_failed_commands`
5. Add missing surface terms to `unavailable_tools`
6. Return `result_type: "reachability_check"` with both discovery and smoke results
