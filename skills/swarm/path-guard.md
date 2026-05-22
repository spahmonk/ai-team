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
  "result": {
    "result_type": "path_validation",
    "payload": {
      "valid_paths": ["src/auth.rs", "tests/auth_test.rs"],
      "invalid_paths": [
        {
          "path": "../../../etc/passwd",
          "reason": "path_escape_detected",
          "severity": "critical",
          "evidence": "resolves to /etc/passwd (outside allowed_roots)"
        }
      ],
      "summary": "2 paths validated, 1 escape detected",
      "next_action": {
        "route": "orchestrator|critic|coder",
        "reason": "Invalid paths detected; user must correct"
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

1. Receive `paths` array and `allowed_roots`
2. For each path:
   - Resolve relative path to absolute
   - Check if resolved path is under any allowed_root
   - If not, add to findings with severity=critical, status=blocked
3. Return handoff envelope with status ok/blocked
