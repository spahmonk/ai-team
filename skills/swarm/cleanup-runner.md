# Cleanup Runner — Swarm Worker

Performs post-task cleanup: removes temp files, stale artifacts, and only explicitly allowed dangling processes.

## Input

```json
{
  "cleanup_targets": ["temp_files", "stale_artifacts", "dangling_processes"],
  "policy_file": ".github/copilot/config/cleanup-policies.yaml",
  "project_root": "/home/monk/Workshop/ai-team"
}
```

## Output (Handoff Envelope)

```json
{
  "result": {
    "result_type": "cleanup_complete",
    "payload": {
      "cleanup_targets": ["temp_files", "stale_artifacts"],
      "files_removed": [
        {
          "path": "/tmp/session-xyz.tmp",
          "age_days": 2,
          "reason": "matched tmp.age_limit_days policy"
        }
      ],
      "protected_files": [
        {
          "path": "/home/monk/.copilot/session-state/session.db",
          "reason": "critical file, skipped"
        }
      ],
      "summary": "Cleaned 42 temp files, 3 stale artifacts",
      "next_action": {
        "route": "orchestrator",
        "reason": "Cleanup complete; ready for next task"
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

1. Load `.github/copilot/config/cleanup-policies.yaml`
2. For each policy group:
   - expand configured paths
   - match only configured file patterns
   - skip anything matching `protected_patterns`
   - remove only files older than that group's `age_limit_days`
3. Attempt process cleanup only when `allow_process_cleanup: true`
4. Record removed files and protected skips separately
5. Return `result_type: "cleanup_complete"` with `files_removed` and `protected_files`
