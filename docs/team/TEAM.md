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
