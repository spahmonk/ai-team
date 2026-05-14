# Weak Test Detector — Swarm Worker

Heuristically detects smoke-only tests, missing assertions, and tautologies.

## Input

```json
{
  "test_files": ["tests/auth_test.rs", "tests/api_test.rs"],
  "project_root": "/home/monk/Workshop/ai-team"
}
```

## Output (Handoff Envelope)

```json
{
  "handoff": {
    "status": "ok|needs_escalation",
    "capability": "weak-test-detector",
    "summary": "Found 3 weak tests: no assertions, tautologies, or smoke-only",
    "artifacts": [
      {
        "type": "log",
        "path": "tests/auth_test.rs",
        "ref": "line 15-22"
      }
    ],
    "findings": [
      {
        "severity": "important",
        "message": "Test has no assertions (smoke-only)",
        "evidence": "fn test_login() { client.login(...); } ← missing assert!"
      }
    ],
    "next_action": {
      "route": "tester",
      "reason": "Weak tests need hardening with real assertions"
    }
  }
}
```

## Heuristics

1. No `assert*` macro → smoke-only test
2. All asserts are tautologies (`assert!(true)` or `assert_eq!(x, x)`)
3. Test name suggests mock/stub but no mocking framework detected
4. Test setup exceeds test logic by 5:1 ratio
