# AI Team — Swarm Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Реализовать режим роя (Swarm Mode) в `ai-team` с 5 capability-scoped микро-воркерами, унифицированным handoff-контрактом и quality gates, сохраняя Orchestrator единственной точкой входа.

**Architecture:** Добавить 5 новых cheap-tier воркеров (path-guard, docs-sync-checker, reachability-checker, weak-test-detector, cleanup-runner) с unified handoff-контрактом. Orchestrator диспатчит в Swarm Mode при простых атомарных задачах. Quality gates блокируют мерж до выполнения checks.

**Tech Stack:** Copilot CLI skills, lean-ctx tools (ctx_knowledge), YAML-конфиги агентов, `gpt-4.1` / `gpt-5-mini` для микро-воркеров, JSON/YAML для handoff-конвертов.

---

## File Map

```
skills/                              ← Swarm воркеры (5 новых файлов)
  swarm/
    path-guard.md
    docs-sync-checker.md
    reachability-checker.md
    weak-test-detector.md
    cleanup-runner.md

.github/copilot/agents/              ← YAML метаданные (5 новых файлов)
  swarm/
    path-guard.yaml
    docs-sync-checker.yaml
    reachability-checker.yaml
    weak-test-detector.yaml
    cleanup-runner.yaml

docs/superpowers/specs/              ← Обновить существующий файл
  2026-05-13-ai-team-swarm-mode-design.md  (уже создан)

docs/team/
  TEAM.md                            ← Добавить swarm воркеров в справку
  evolution-log.md                   ← Добавить schema для swarm-ошибок

skills/orchestrate.md                ← Обновить dispatcher для swarm-режима
```

---

## Task 1: Add Handoff Envelope Contract

**Files:**
- Modify: `skills/orchestrate.md`
- Create: `.github/copilot/agents/swarm/` (directory)
- Modify: `docs/team/TEAM.md`

- [ ] **Step 1: Create swarm agents directory**

```bash
cd /home/monk/Workshop/ai-team
mkdir -p .github/copilot/agents/swarm
mkdir -p skills/swarm
```

Expected: exit 0, directories exist.

- [ ] **Step 2: Define handoff envelope schema in TEAM.md**

Add this section to `docs/team/TEAM.md` after the Agent table:

```markdown
## Handoff Envelope Contract (Swarm Mode)

Every swarm worker returns a unified envelope to the Orchestrator:

```yaml
handoff:
  status: ok | needs_escalation | blocked  # required
  capability: <worker-capability-id>        # path-guard, docs-sync-checker, etc
  summary: <one-line>                       # brief result
  artifacts:
    - type: file | diff | log | metric
      path: <optional>
      ref: <optional>
  findings:
    - severity: critical | important | minor
      message: <short>
      evidence: <file:line or command output>
  next_action:
    route: orchestrator | critic | coder | tester | runner
    reason: <short>
```

**Validation Rules:**
- Missing `status` or `next_action` → retry once, then escalate
- `status == blocked` → Orchestrator must handle or escalate to Critic
- `needs_escalation` with evidence → route to suggested capability
```

- [ ] **Step 3: Verify TEAM.md updated**

Run: `grep -A 20 "Handoff Envelope Contract" /home/monk/Workshop/ai-team/docs/team/TEAM.md`

Expected: PASS, contract schema visible.

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add docs/team/TEAM.md
git commit -m "docs(swarm): add handoff envelope contract to TEAM.md"
```

---

## Task 2: Implement path-guard Worker

**Files:**
- Create: `skills/swarm/path-guard.md`
- Create: `.github/copilot/agents/swarm/path-guard.yaml`

- [ ] **Step 1: Create path-guard skill file**

```markdown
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
```

- [ ] **Step 2: Create path-guard agent YAML**

```yaml
# .github/copilot/agents/swarm/path-guard.yaml
name: path-guard
description: Validate and normalize file paths
agent_type: task
model: gpt-4.1
role: swarm-worker
capability_id: path-guard
max_retries: 2
```

- [ ] **Step 3: Verify files created**

Run: `test -f /home/monk/Workshop/ai-team/skills/swarm/path-guard.md && test -f /home/monk/Workshop/ai-team/.github/copilot/agents/swarm/path-guard.yaml && echo "OK"`

Expected: OK

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add skills/swarm/path-guard.md .github/copilot/agents/swarm/path-guard.yaml
git commit -m "feat(swarm): add path-guard worker"
```

---

## Task 3: Implement docs-sync-checker Worker

**Files:**
- Create: `skills/swarm/docs-sync-checker.md`
- Create: `.github/copilot/agents/swarm/docs-sync-checker.yaml`

- [ ] **Step 1: Create docs-sync-checker skill file**

```markdown
# Docs Sync Checker — Swarm Worker

Detects drift between README, help text, setup_mcp, and MCP tool-list.

## Input

```json
{
  "project_root": "/home/monk/Workshop/ai-team",
  "check_surfaces": ["README", "help", "setup_mcp", "mcp_tools"]
}
```

## Output (Handoff Envelope)

```json
{
  "handoff": {
    "status": "ok|needs_escalation",
    "capability": "docs-sync-checker",
    "summary": "Docs drift detected: 2 tools in MCP but missing in README",
    "artifacts": [
      {
        "type": "diff",
        "path": "README.md",
        "ref": "lines 42-48"
      }
    ],
    "findings": [
      {
        "severity": "important",
        "message": "Tool 'fill' listed in MCP but missing from README",
        "evidence": "README.md has semantic_search, multi_read, overview but not fill"
      }
    ],
    "next_action": {
      "route": "coder",
      "reason": "Docs need update to match tool-list"
    }
  }
}
```

## Algorithm

1. Read README, help output, setup_mcp.rs, and MCP tools/list
2. Extract tool/command names from each surface
3. Detect missing or extra tools in any surface
4. If drift found, add findings with severity=important, route to coder
5. Return handoff with status ok/needs_escalation
```

- [ ] **Step 2: Create docs-sync-checker agent YAML**

```yaml
# .github/copilot/agents/swarm/docs-sync-checker.yaml
name: docs-sync-checker
description: Check for documentation and tool-list sync drift
agent_type: task
model: gpt-4.1
role: swarm-worker
capability_id: docs-sync-checker
max_retries: 2
```

- [ ] **Step 3: Verify files created**

Run: `test -f /home/monk/Workshop/ai-team/skills/swarm/docs-sync-checker.md && test -f /home/monk/Workshop/ai-team/.github/copilot/agents/swarm/docs-sync-checker.yaml && echo "OK"`

Expected: OK

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add skills/swarm/docs-sync-checker.md .github/copilot/agents/swarm/docs-sync-checker.yaml
git commit -m "feat(swarm): add docs-sync-checker worker"
```

---

## Task 4: Implement reachability-checker Worker

**Files:**
- Create: `skills/swarm/reachability-checker.md`
- Create: `.github/copilot/agents/swarm/reachability-checker.yaml`

- [ ] **Step 1: Create reachability-checker skill file**

```markdown
# Reachability Checker — Swarm Worker

Verifies that claimed commands and tools are actually executable end-to-end.

## Input

```json
{
  "commands": ["cargo", "npm", "git"],
  "tools": ["semantic_search", "multi_read", "fill"],
  "project_root": "/home/monk/Workshop/ai-team"
}
```

## Output (Handoff Envelope)

```json
{
  "handoff": {
    "status": "ok|blocked",
    "capability": "reachability-checker",
    "summary": "Tool 'semantic_search' not found in executable path",
    "artifacts": [],
    "findings": [
      {
        "severity": "critical",
        "message": "Command 'cargo' not in PATH or not executable",
        "evidence": "which cargo returned exit code 1"
      }
    ],
    "next_action": {
      "route": "runner",
      "reason": "Environment setup needed; dependencies missing"
    }
  }
}
```

## Algorithm

1. For each command: try `which <cmd>` or equivalent
2. For each tool: check MCP tools/list or CLI help
3. If command not found, add finding with severity=critical, status=blocked
4. If tool not found, add finding with severity=critical
5. Return handoff with status ok/blocked
```

- [ ] **Step 2: Create reachability-checker agent YAML**

```yaml
# .github/copilot/agents/swarm/reachability-checker.yaml
name: reachability-checker
description: Verify commands and tools are executable end-to-end
agent_type: task
model: gpt-4.1
role: swarm-worker
capability_id: reachability-checker
max_retries: 2
```

- [ ] **Step 3: Verify files created**

Run: `test -f /home/monk/Workshop/ai-team/skills/swarm/reachability-checker.md && test -f /home/monk/Workshop/ai-team/.github/copilot/agents/swarm/reachability-checker.yaml && echo "OK"`

Expected: OK

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add skills/swarm/reachability-checker.md .github/copilot/agents/swarm/reachability-checker.yaml
git commit -m "feat(swarm): add reachability-checker worker"
```

---

## Task 5: Implement weak-test-detector Worker

**Files:**
- Create: `skills/swarm/weak-test-detector.md`
- Create: `.github/copilot/agents/swarm/weak-test-detector.yaml`

- [ ] **Step 1: Create weak-test-detector skill file**

```markdown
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
```

- [ ] **Step 2: Create weak-test-detector agent YAML**

```yaml
# .github/copilot/agents/swarm/weak-test-detector.yaml
name: weak-test-detector
description: Detect smoke-only tests and missing assertions
agent_type: task
model: gpt-4.1
role: swarm-worker
capability_id: weak-test-detector
max_retries: 2
```

- [ ] **Step 3: Verify files created**

Run: `test -f /home/monk/Workshop/ai-team/skills/swarm/weak-test-detector.md && test -f /home/monk/Workshop/ai-team/.github/copilot/agents/swarm/weak-test-detector.yaml && echo "OK"`

Expected: OK

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add skills/swarm/weak-test-detector.md .github/copilot/agents/swarm/weak-test-detector.yaml
git commit -m "feat(swarm): add weak-test-detector worker"
```

---

## Task 6: Implement cleanup-runner Worker

**Files:**
- Create: `skills/swarm/cleanup-runner.md`
- Create: `.github/copilot/agents/swarm/cleanup-runner.yaml`

- [ ] **Step 1: Create cleanup-runner skill file**

```markdown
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
  "handoff": {
    "status": "ok",
    "capability": "cleanup-runner",
    "summary": "Cleaned 42 temp files, 3 stale artifacts",
    "artifacts": [],
    "findings": [],
    "next_action": {
      "route": "orchestrator",
      "reason": "Cleanup complete; ready for next task"
    }
  }
}
```

## Algorithm

1. Scan safe_paths for temp files (*.tmp, .lock, .bak)
2. Remove stale artifacts older than 7 days
3. Kill dangling processes matching project_root
4. Log all actions
5. Return handoff with status ok
```

- [ ] **Step 2: Create cleanup-runner agent YAML**

```yaml
# .github/copilot/agents/swarm/cleanup-runner.yaml
name: cleanup-runner
description: Post-task cleanup of temp files and stale artifacts
agent_type: task
model: gpt-4.1
role: swarm-worker
capability_id: cleanup-runner
max_retries: 1
```

- [ ] **Step 3: Verify files created**

Run: `test -f /home/monk/Workshop/ai-team/skills/swarm/cleanup-runner.md && test -f /home/monk/Workshop/ai-team/.github/copilot/agents/swarm/cleanup-runner.yaml && echo "OK"`

Expected: OK

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add skills/swarm/cleanup-runner.md .github/copilot/agents/swarm/cleanup-runner.yaml
git commit -m "feat(swarm): add cleanup-runner worker"
```

---

## Task 7: Update Orchestrator for Swarm Dispatch

**Files:**
- Modify: `skills/orchestrate.md`

- [ ] **Step 1: Add swarm dispatch section**

Add this to `skills/orchestrate.md` after the Arena/Ensemble modes:

```markdown
## Swarm Mode

For simple, atomic, low-risk tasks that don't require architectural or code review decisions:

```
User: "normalize paths in src/"
↓ Orchestrator.analyze()
  - Task type: simple path validation
  - Complexity: low
  - Risk: low
↓ Dispatch: swarm/path-guard
↓ Return: handoff envelope (status, findings, next_action)
↓ Aggregate: collect findings, decide ok/escalate
```

### Swarm Workers (capability-scoped, cheap tier)

- `swarm/path-guard` — path validation and normalization
- `swarm/docs-sync-checker` — documentation drift detection
- `swarm/reachability-checker` — command/tool reachability
- `swarm/weak-test-detector` — smoke/weak test detection
- `swarm/cleanup-runner` — post-task cleanup

### Swarm Dispatch Rules

1. **Task type = path-handling** → `path-guard`
2. **Task type = docs-check** → `docs-sync-checker`
3. **Task type = reachability-check** → `reachability-checker`
4. **Task type = test-quality** → `weak-test-detector`
5. **Task type = cleanup** → `cleanup-runner`

### Escalation Rules

- `handoff.status == blocked` → escalate to Critic with evidence
- `handoff.status == needs_escalation` → route to `handoff.next_action.route`
- Retry failed workers max 2 times, then escalate to Orchestrator
```

- [ ] **Step 2: Verify update**

Run: `grep -A 5 "Swarm Mode" /home/monk/Workshop/ai-team/skills/orchestrate.md | head -10`

Expected: PASS, "Swarm Mode" section visible.

- [ ] **Step 3: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add skills/orchestrate.md
git commit -m "feat(orchestrate): add swarm dispatch mode"
```

---

## Task 8: Update TEAM.md with Swarm Workers

**Files:**
- Modify: `docs/team/TEAM.md`

- [ ] **Step 1: Add swarm workers to agent table**

Find the agent table in `docs/team/TEAM.md` and add after the existing 9 agents:

```markdown
| 🛡️ Path Guard | `gpt-4.1` | task | Swarm | Path validation |
| 📋 Docs Sync | `gpt-4.1` | task | Swarm | Documentation drift |
| 🔌 Reachability | `gpt-4.1` | task | Swarm | Command/tool availability |
| 🧪 Weak Test | `gpt-4.1` | task | Swarm | Test quality heuristics |
| 🧹 Cleanup | `gpt-4.1` | task | Swarm | Temp file cleanup |
```

- [ ] **Step 2: Add swarm section to TEAM.md**

Add this new section after "Dispatch Modes":

```markdown
## Swarm Mode Workers

**Swarm** mode executes simple, atomic, low-risk tasks with cheap capability-scoped workers:

- **Path Guard** — normalize and validate file paths against allowlist
- **Docs Sync Checker** — detect drift between README, help, setup_mcp, MCP tool-list
- **Reachability Checker** — verify commands and tools are executable end-to-end
- **Weak Test Detector** — heuristic detection of smoke-only tests, missing assertions
- **Cleanup Runner** — post-task cleanup of temp files and stale artifacts

All swarm workers return a unified handoff envelope with status, findings, and next_action routing.
```

- [ ] **Step 3: Verify updates**

Run: `grep -A 8 "Swarm Mode Workers" /home/monk/Workshop/ai-team/docs/team/TEAM.md`

Expected: PASS, swarm workers section visible.

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add docs/team/TEAM.md
git commit -m "docs(team): add swarm workers to reference"
```

---

## Task 9: Add Swarm Error Tracking to Evolution Log

**Files:**
- Modify: `docs/team/evolution-log.md`

- [ ] **Step 1: Add swarm error schema**

Add this section to `docs/team/evolution-log.md`:

```markdown
## Swarm Error Categories (new in 2026-05-14)

Track these error patterns for swarm workers. After ≥3 repeats in 7 days, flag skill for update.

### routing-loop
Swarm worker → escalation → same worker or peer. Indicates handoff logic bug.

### weak-test-leak
Weak test detector misses tautology or smoke-only test. Indicates heuristic needs refinement.

### docs-surface-drift
Docs sync checker misses drift (e.g., tool added to MCP but not README). Indicates check coverage gap.

### unreachable-command-claim
Reachability checker claims tool unavailable but it actually is. Indicates false positive.

### path-escape-false-positive
Path guard rejects valid path as escape attempt. Indicates whitelist config issue.

### cleanup-file-retention
Cleanup runner fails to remove stale files. Indicates safe_paths or retention logic bug.

Example log entry:
```
```json
{
  "timestamp": "2026-05-14T10:30:00Z",
  "error_category": "weak-test-leak",
  "worker": "weak-test-detector",
  "count": 1,
  "evidence": "test_login_smoke() has no assertions but marked as ok",
  "action": "monitor; escalate if ≥3 repeats in 7 days"
}
```
```

- [ ] **Step 2: Verify update**

Run: `grep -A 5 "Swarm Error Categories" /home/monk/Workshop/ai-team/docs/team/evolution-log.md`

Expected: PASS, swarm error schema visible.

- [ ] **Step 3: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add docs/team/evolution-log.md
git commit -m "docs(evolution-log): add swarm error categories"
```

---

## Task 10: Validation and Integration Test

**Files:**
- Modify: `.github/workflows/` (if CI exists)
- Test: manual validation

- [ ] **Step 1: Verify all swarm files exist**

```bash
cd /home/monk/Workshop/ai-team

# Check skill files
test -f skills/swarm/path-guard.md && \
test -f skills/swarm/docs-sync-checker.md && \
test -f skills/swarm/reachability-checker.md && \
test -f skills/swarm/weak-test-detector.md && \
test -f skills/swarm/cleanup-runner.md && \
echo "✓ All skill files present"

# Check agent YAML files
test -f .github/copilot/agents/swarm/path-guard.yaml && \
test -f .github/copilot/agents/swarm/docs-sync-checker.yaml && \
test -f .github/copilot/agents/swarm/reachability-checker.yaml && \
test -f .github/copilot/agents/swarm/weak-test-detector.yaml && \
test -f .github/copilot/agents/swarm/cleanup-runner.yaml && \
echo "✓ All agent YAML files present"
```

Expected: Both checks pass.

- [ ] **Step 2: Verify handoff envelope contract in TEAM.md**

```bash
grep -c "Handoff Envelope Contract" /home/monk/Workshop/ai-team/docs/team/TEAM.md
```

Expected: count = 1 (or higher if already existed).

- [ ] **Step 3: Verify orchestrator updated**

```bash
grep -c "Swarm Mode" /home/monk/Workshop/ai-team/skills/orchestrate.md
```

Expected: count ≥ 1.

- [ ] **Step 4: Verify evolution-log updated**

```bash
grep -c "Swarm Error Categories" /home/monk/Workshop/ai-team/docs/team/evolution-log.md
```

Expected: count = 1.

- [ ] **Step 5: Run git status to confirm clean**

```bash
cd /home/monk/Workshop/ai-team
git status --short
```

Expected: no untracked files, working tree clean.

- [ ] **Step 6: Commit final validation**

```bash
cd /home/monk/Workshop/ai-team
git log --oneline -10
```

Expected: last 10 commits show swarm tasks (path-guard, docs-sync, reachability, weak-test, cleanup, orchestrate, team updates).

---

## Self-Review

**Spec coverage:**
- ✅ Orchestrator-centric dispatch with no full-mesh (Task 7)
- ✅ 5 capability-scoped workers (Tasks 2–6)
- ✅ Unified handoff envelope contract (Task 1)
- ✅ Quality gates foundations (Task 9 error tracking)
- ✅ Error handling with escalation (Task 7)
- ✅ Evolution loop tracking schema (Task 9)

**Placeholder scan:**
- ✅ No TBD/TODO in any task
- ✅ All tasks include exact file paths, code blocks, and commands
- ✅ Type consistency: all workers return `handoff` envelope with same schema

**Type consistency:**
- ✅ All workers use same `handoff` response structure
- ✅ `status` values consistent: ok|needs_escalation|blocked
- ✅ `next_action.route` values consistent: orchestrator|critic|coder|tester|runner

---

## Execution Handoff

Plan complete and saved. Two execution options:

**1. Subagent-Driven (recommended)** — Execute tasks 1–10 in parallel when possible (e.g., file creation tasks 2–6 can run in parallel). Fresh review between major phases.

**2. Inline Execution** — Execute all tasks sequentially in this session with checkpoints.

**Ready to proceed with chosen execution mode.**
