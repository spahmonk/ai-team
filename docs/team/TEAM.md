# AI Dev Team — Reference

## Agents

| Agent | Model | Type | Role |
|---|---|---|---|
| 🎯 Orchestrator | `gpt-5.4` | general-purpose | Координатор, декомпозиция, диспатч |
| 🏛️ Architect | `gpt-5.2` / `gpt-5.4` (Arena) | general-purpose | Планы, системный дизайн |
| 💻 Coder | `gpt-5.3-codex` / `gpt-5.2-codex` (Ensemble) | general-purpose | Написание кода |
| 🔍 Critic | `claude-sonnet-4.5` | code-review | Code review, синтез Arena/Ensemble |
| 🧪 Tester | `claude-haiku-4.5` | task | Тесты, билды |
| 📚 Chronicler | `gpt-5-mini` | task | Память (ctx_knowledge), эволюция |
| 🔎 Scout | `gpt-4.1` | explore | Только чтение: grep, glob, view |
| ⚙️ Runner | `gpt-4.1` | task | Shell-команды, файловые операции |
| 🗂️ GitOps | `gpt-4.1` | task | git commit, push, branch, PR |
| 🛡️ Path Guard | `gpt-4.1` | task | Swarm | Валидация путей и безопасность |
| 📋 Docs Sync | `gpt-4.1` | task | Swarm | Проверка дрейфа документации |
| 🔌 Reachability | `gpt-4.1` | task | Swarm | Проверка доступности команд |
| 🧪 Weak Test | `gpt-4.1` | task | Swarm | Анализ качества тестов |
| 🧹 Cleanup | `gpt-4.1` | task | Swarm | Очистка временных файлов |

## Dispatch Modes

- **Single**: одна задача → один агент (по умолчанию)
- **Arena**: Architect × 2 (gpt-5.2 + gpt-5.4) → Critic синтезирует (для планирования)
- **Ensemble**: Coder × 2 (codex-5.3 + codex-5.2) → Critic объединяет (для сложного кода)
- **Swarm**: 5 дешевых воркеров (path-guard, docs-sync-checker, reachability-checker, weak-test-detector, cleanup-runner) → простые атомарные задачи

## Swarm Mode Workers

**Swarm Mode** — параллельный режим для независимых validation и cleanup задач. Пять специализированных воркеров автоматически проверяют результаты основных агентов и исправляют проблемы.

### Worker Capabilities

- **🛡️ Path Guard**: Валидирует пути в коде, исключает path escapes, проверяет безопасность file operations
- **📋 Docs Sync**: Обнаруживает дрейф документации между кодом и docs, синхронизирует examples
- **🔌 Reachability**: Проверяет доступность команд и tools, верифицирует что все ссылки вызываемы
- **🧪 Weak Test**: Анализирует качество тестов, выявляет слабое покрытие и low-depth проверки
- **🧹 Cleanup**: Удаляет временные файлы, логи, артефакты, очищает рабочее пространство

### Swarm Dispatch

Swarm активируется автоматически при:
1. Успешном завершении основной задачи (post-implementation check)
2. После запуска тестов (test quality gate)
3. Перед git commit (pre-commit validation)
4. В конце каждой сессии (session cleanup)

Каждый воркер возвращает стандартизованный handoff envelope с результатами.

## Handoff Envelope Contract (Swarm Mode) — REDESIGNED

Each swarm worker returns a **type-specific result** to enable deterministic routing.

### path-guard Result Schema

```json
{
  "result_type": "path_validation",
  "valid_paths": ["src/auth.rs", "tests/auth_test.rs"],
  "invalid_paths": [
    {
      "path": "../../../etc/passwd",
      "reason": "path_escape_detected",
      "severity": "critical",
      "evidence": "resolves to /etc/passwd (outside allowed_roots)"
    }
  ],
  "summary": "3 paths validated, 1 escape detected",
  "next_action": {
    "route": "orchestrator|critic|coder",
    "reason": "brief explanation"
  }
}
```

### docs-sync-checker Result Schema

```json
{
  "result_type": "docs_drift_check",
  "surfaces": [
    {
      "name": "README",
      "tools_found": ["semantic_search", "multi_read", "fill"]
    },
    {
      "name": "setup_mcp",
      "tools_found": ["semantic_search", "multi_read"]
    },
    {
      "name": "MCP_tools",
      "tools_found": ["semantic_search", "multi_read", "fill", "overview"]
    },
    {
      "name": "help_output",
      "tools_found": ["semantic_search", "multi_read", "fill"]
    }
  ],
  "gaps": [
    {
      "surface1": "MCP_tools",
      "surface2": "setup_mcp",
      "missing_tools": ["fill", "overview"],
      "severity": "important"
    }
  ],
  "summary": "1 drift detected: MCP lists 4 tools but setup_mcp documents 2",
  "next_action": {
    "route": "coder|architect",
    "reason": "Documentation needs update"
  }
}
```

### reachability-checker Result Schema

```json
{
  "result_type": "reachability_check",
  "commands_checked": ["cargo", "npm", "git"],
  "available_commands": ["cargo", "npm", "git"],
  "unavailable_commands": [],
  "tools_checked": ["semantic_search", "multi_read"],
  "available_tools": ["semantic_search", "multi_read"],
  "unavailable_tools": [],
  "summary": "All 3 commands and 2 tools are available and executable",
  "next_action": {
    "route": "orchestrator",
    "reason": "Environment ready"
  }
}
```

### weak-test-detector Result Schema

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
  "summary": "Found 2 weak tests in 5 files (40% of tests need hardening)",
  "next_action": {
    "route": "tester|coder",
    "reason": "Tests need assertions"
  }
}
```

### cleanup-runner Result Schema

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
  "summary": "Cleaned 8 temp files, protected 2 critical files",
  "next_action": {
    "route": "orchestrator",
    "reason": "Cleanup complete"
  }
}
```

### Orchestrator Dispatch Rules (Updated)

The Orchestrator examines `result_type` and `next_action.route` to determine what to do:

```
result_type == "path_validation" AND next_action.route == "critic"
  → Escalate to Critic with full invalid_paths list

result_type == "docs_drift_check" AND gaps.length > 0
  → Route to next_action.route (coder or architect)

result_type == "test_quality_check" AND weak_tests.length > 0
  → Route to Tester with specific test locations and issues

result_type == "cleanup_complete"
  → Proceed to next task (cleanup finished)

ANY result with next_action.route == "blocked"
  → Escalate to Critic with full context
```

## Routing Rules

```
read/search/explore  → Scout  (gpt-4.1)
shell/file-write     → Runner (gpt-4.1)
git-*                → GitOps (gpt-4.1)
test/build/lint      → Tester (claude-haiku-4.5)
memory/log           → Chronicler (gpt-5-mini)
plan, importance=high → Arena(Architect×2) → Critic
plan, importance=normal → Architect (gpt-5.2)
code, complexity=high → Ensemble(Coder×2) → Critic
code, complexity=normal → Coder (gpt-5.3-codex)
review               → Critic (claude-sonnet-4.5)
```

## Entry Point

```
skill orchestrate
```

## Evolution

Chronicler автоматически логирует ошибки агентов. При ≥3 ошибках одного типа
флагует скилл для обновления. Смотри: `docs/team/evolution-log.md`
