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
  "result_type": "test_quality_check",
  "files_analyzed": 5,
  "weak_tests": [
    {
      "file": "tests/auth_test.rs",
      "line": 42,
      "test_name": "test_login_smoke",
      "issues": ["no_assertions"],
      "severity": "important",
      "suggestion": "Add assert_eq! for expected value"
    }
  ],
  "summary": "Found 3 weak tests: no assertions, tautologies, or smoke-only",
  "next_action": {
    "route": "tester",
    "reason": "Weak tests need hardening with real assertions"
  }
}
```

## Heuristics

1. No `assert*` macro → smoke-only test
2. All asserts are tautologies (`assert!(true)` or `assert_eq!(x, x)`)
3. Test name suggests mock/stub but no mocking framework detected
4. Test setup exceeds test logic by 5:1 ratio
