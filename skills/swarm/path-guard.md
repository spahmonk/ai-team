# Path Guard — Swarm Worker

Validates and normalizes paths against allowlist rules.

## Input

```json
{
  "paths": ["src/auth.rs", "../../../etc/passwd"],
  "allowed_roots": ["/home/monk/Workshop/ai-team"]
}
```

## Output (Handoff Envelope)

```json
{
  "handoff": {
    "status": "ok|blocked",
    "capability": "path-guard",
    "summary": "All paths are within allowed roots",
    "artifacts": [],
    "findings": [
      {
        "severity": "critical",
        "message": "Path escape detected: ../../../etc/passwd",
        "evidence": "../../../etc/passwd resolves to /etc/passwd (outside allowed roots)"
      }
    ],
    "next_action": {
      "route": "orchestrator",
      "reason": "Invalid paths detected; user must correct"
    }
  }
}
```

## Algorithm

1. Receive `paths` array and `allowed_roots`
2. For each path:
   - Resolve relative path to absolute
   - Check if resolved path is under any allowed_root
   - If not, add to findings with severity=critical, status=blocked
3. Return handoff envelope with status ok/blocked
