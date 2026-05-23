# Evolution Log

Хронологический лог ошибок агентов и улучшений скиллов.
Chronicler обновляет этот файл автоматически через ctx_knowledge.

## Format

```
## YYYY-MM-DD
- Agent@model: error_type xN → action_taken
- FLAG: skill.md needs update (reason)
```

---

## Swarm Error Categories (new in 2026-05-14)

Swarm Mode workers report errors using standardized categories:

### 1. routing-loop
**Signal**: Swarm worker forwards request back to Orchestrator without progress
**Severity**: CRITICAL
**Impact**: Task execution blocked, infinite loop risk
**Recovery**: Escalate to Critic immediately, review worker instructions

### 2. weak-test-leak
**Signal**: Weak Test detector finds test cases that don't validate expected behavior
**Severity**: IMPORTANT
**Impact**: Test quality degradation, undetected regressions
**Recovery**: Flag test suite for update, require Tester to strengthen coverage

### 3. docs-surface-drift
**Signal**: Docs Sync finds examples/APIs in documentation that don't exist in code
**Severity**: IMPORTANT
**Impact**: User confusion, broken instructions
**Recovery**: Sync docs to current code state or update code to match docs

### 4. unreachable-command-claim
**Signal**: Reachability checker finds command/tool claimed as available but not callable
**Severity**: CRITICAL
**Impact**: Expected operations fail at runtime
**Recovery**: Remove from capabilities or implement the missing tool

### 5. path-escape-false-positive
**Signal**: Path Guard flags a path as unsafe, but analysis shows it's actually safe
**Severity**: WARNING
**Impact**: Valid operations blocked unnecessarily
**Recovery**: Update Path Guard rules, whitelist safe patterns

### 6. cleanup-file-retention
**Signal**: Cleanup runner finds unexpected files not deleted after session
**Severity**: MINOR
**Impact**: Disk space waste, potential security exposure of temp data
**Recovery**: Update Cleanup patterns or configure exclusions

### Example Log Entry

```
## 2026-05-14
- Swarm@gpt-4.1: weak-test-leak x2 → FLAG: tests/integration.md needs review
- Swarm@gpt-4.1: docs-surface-drift x1 → updated docs/api.md examples (4 fixes)
- Swarm@gpt-4.1: unreachable-command-claim x1 → escalated to Coder for fix
- FLAG: skills/weak-test-detector.md needs update (weak-test-leak threshold too sensitive)
```

## Swarm Monitoring Workflow

1. Append a swarm entry whenever a worker returns one of the categories defined above.
2. If the same category appears **3 or more times within 7 days**, add a `FLAG:` line naming the skill or config that must be reviewed.
3. Review swarm entries weekly and classify the required follow-up as one of:
   - worker skill text update
   - `.github/copilot/config/*.yaml` policy change
   - orchestrator routing change
4. Chronicler should reuse the exact category names from this file so trend counting stays stable.
5. If a flagged category is intentionally deferred, record the deferral reason in the next weekly log entry.

---

## Upstream Intake Note

Помимо swarm monitoring, входом для maintainer review могут быть curated client export summaries. Они считаются valid intake source только после maintainer review и не заменяют основной Chronicler-owned журнал swarm категорий. См. runbook: `docs/team/maintainer-evolution-runbook.md`.

Если maintainer принимает такой summary как источник upstream follow-up, результат review может быть отражён в `docs/team/evolution-log.md` как maintainer-reviewed note через тот же Chronicler/ctx_knowledge flow. Любой repo-side evolution change по-прежнему начинается только после такого human review.

<!-- Chronicler appends entries below this line -->
