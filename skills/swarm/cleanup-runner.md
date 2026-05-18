# Cleanup Runner — Swarm Worker

Performs post-task cleanup: removes temp files, stale artifacts, dangling processes.

## Input

```json
{
  "cleanup_targets": ["temp_files", "stale_artifacts", "dangling_processes"],
  "safe_paths": ["/tmp", "~/.copilot/session-state", "build/"],
  "project_root": "/home/monk/Workshop/ai-team"
}
```

## Output (Handoff Envelope)

```json
{
  "result_type": "cleanup_complete",
  "cleanup_targets": ["temp_files", "stale_artifacts"],
  "files_removed": [
    {
      "path": "/tmp/session-xyz.tmp",
      "age_days": 15,
      "reason": "temp file older than 7 days"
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
```

## Algorithm

1. Scan safe_paths for temp files (*.tmp, .lock, .bak)
2. Remove stale artifacts older than 7 days
3. Kill dangling processes matching project_root
4. Log all actions
5. Return handoff with status ok
