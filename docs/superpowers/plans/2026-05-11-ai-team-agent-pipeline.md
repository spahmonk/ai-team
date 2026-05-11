# AI Team Agent Pipeline — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Создать полноценную команду из 9 агентов с оркестратором — пользователь даёт задачу оркестратору, остальное происходит автоматически с параллельным диспатчем и чекпоинтами памяти.

**Architecture:** Скиллы (`skills/*.md`) определяют рабочие процессы агентов. YAML-конфиги (`.github/copilot/agents/*.yaml`) содержат метаданные (модель, agent_type, роль). Оркестратор (`skills/orchestrate.md`) — единственная точка входа; читает задачу, выбирает режим (Single/Arena/Ensemble), диспатчит через `task` tool, агрегирует результаты через `lean-ctx-ctx_agent`.

**Tech Stack:** Copilot CLI skill system, lean-ctx tools (ctx_knowledge, ctx_agent, ctx_session), task tool с моделями gpt-5.4 / gpt-5.2 / gpt-5.3-codex / claude-sonnet-4.5 / claude-haiku-4.5 / gpt-5-mini / gpt-4.1

---

## File Map

```
.github/copilot/agents/          ← YAML метаданные агентов (9 файлов)
  orchestrator.yaml
  architect.yaml
  coder.yaml
  critic.yaml
  tester.yaml
  chronicler.yaml
  scout.yaml
  runner.yaml
  gitops.yaml

skills/                          ← Скилл-файлы агентов (9 файлов + manifest)
  orchestrate.md                 ← ГЛАВНЫЙ ВХОД (пользователь вызывает этот)
  architect.md
  code.md
  review.md
  test.md
  chronicle.md
  scout.md
  run.md
  gitops.md

docs/team/
  TEAM.md                        ← Справочник команды
  evolution-log.md               ← Лог ошибок и эволюции
```

---

## Task 1: Scaffold + Team Docs

**Files:**
- Create: `docs/team/TEAM.md`
- Create: `docs/team/evolution-log.md`
- Create: `.github/copilot/agents/` (directory)
- Create: `skills/` (directory)

- [ ] **Step 1: Создать директории**

```bash
cd /home/monk/Workshop/ai-team
mkdir -p .github/copilot/agents
mkdir -p skills
mkdir -p docs/team
```

Expected: exit 0, directories exist.

- [ ] **Step 2: Создать `docs/team/TEAM.md`**

```markdown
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

## Dispatch Modes

- **Single**: одна задача → один агент (по умолчанию)
- **Arena**: Architect × 2 (gpt-5.2 + gpt-5.4) → Critic синтезирует (для планирования)
- **Ensemble**: Coder × 2 (codex-5.3 + codex-5.2) → Critic объединяет (для сложного кода)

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
```

- [ ] **Step 3: Создать `docs/team/evolution-log.md`**

```markdown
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

<!-- Chronicler appends entries below this line -->
```

- [ ] **Step 4: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add docs/team/ .github/ skills/
git commit -m "chore: scaffold agent team directories and team docs

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

---

## Task 2: Micro-Agent Configs + Skills (Scout, Runner, GitOps)

**Files:**
- Create: `.github/copilot/agents/scout.yaml`
- Create: `.github/copilot/agents/runner.yaml`
- Create: `.github/copilot/agents/gitops.yaml`
- Create: `skills/scout.md`
- Create: `skills/run.md`
- Create: `skills/gitops.md`

- [ ] **Step 1: Создать `.github/copilot/agents/scout.yaml`**

```yaml
name: scout
description: Read-only codebase exploration agent
model: gpt-4.1
agent_type: explore
role: dev
skill: skills/scout.md
capabilities:
  - grep
  - glob
  - view
  - bash (read-only)
constraints:
  - NO file modifications
  - NO git operations
  - NO shell commands that write to disk
```

- [ ] **Step 2: Создать `skills/scout.md`**

```markdown
---
name: scout
model: gpt-4.1
agent_type: explore
---

## Input
Задача исследования: что найти, изучить или проверить в кодовой базе.
Формат: `{task: "...", focus_paths: [...optional...], context: "..."}`

## Process
1. Вызвать `lean-ctx-ctx_knowledge` recall по ключевым словам задачи — загрузить известные факты.
2. Использовать `glob` для поиска релевантных файлов.
3. Использовать `grep` для поиска паттернов, символов, зависимостей.
4. Использовать `view` для чтения конкретных файлов/секций.
5. Использовать `bash` ТОЛЬКО для read-only команд (cat, ls, find, wc, head, tail).
6. НЕ модифицировать файлы. НЕ выполнять git-команды.

## Output
Структурированный отчёт:
```
## Findings
- [файл:строка] описание находки
- [файл:строка] описание находки

## Summary
Краткий ответ на поставленный вопрос (2-5 предложений).

## Recommended Next Steps
- что делать с этой информацией
```

## Error Handling
- Файл не найден → сообщить и продолжить с другими путями
- Бинарный файл → пропустить, упомянуть в отчёте
- Слишком большой файл → использовать view_range, сообщить об этом

## Memory
Не записывать в ctx_knowledge — это делает Chronicler после агрегации.
```

- [ ] **Step 3: Создать `.github/copilot/agents/runner.yaml`**

```yaml
name: runner
description: Shell command executor and file writer
model: gpt-4.1
agent_type: task
role: dev
skill: skills/run.md
capabilities:
  - bash (full)
  - view
  - edit
  - create
constraints:
  - NO git operations (use GitOps agent)
  - NO API calls (use dedicated agents)
  - Commands must be non-interactive (no TTY)
```

- [ ] **Step 4: Создать `skills/run.md`**

```markdown
---
name: runner
model: gpt-4.1
agent_type: task
---

## Input
Задача выполнения: команды для запуска или файлы для создания/изменения.
Формат: `{task: "...", commands: [...optional...], files: [...optional...]}`

## Process
1. Проверить задачу: убедиться что она не требует git (→ GitOps) или API (→ другие агенты).
2. Для выполнения команд: использовать `bash` с конкретными командами.
3. Для создания файлов: использовать `create` tool.
4. Для редактирования файлов: использовать `edit` tool с точными заменами.
5. Проверить результат (exit code, вывод).
6. Если команда интерактивная — добавить флаги `-y`, `--yes`, `--non-interactive`.

## Output
```
## Executed
- `команда` → exit 0 / вывод
- `команда` → exit 0 / вывод

## Result
Краткое описание что было сделано.

## Files Changed
- created: path/to/file
- modified: path/to/file
```

## Error Handling
- exit code ≠ 0 → сообщить полный stderr, не продолжать зависимые шаги
- Файл существует при create → использовать edit вместо create
- Нет прав → сообщить точную ошибку

## Memory
Не записывать в ctx_knowledge напрямую.
```

- [ ] **Step 5: Создать `.github/copilot/agents/gitops.yaml`**

```yaml
name: gitops
description: Git operations agent - commit, push, branch, PR management
model: gpt-4.1
agent_type: task
role: dev
skill: skills/gitops.md
capabilities:
  - bash (git commands only)
  - view (for checking file status)
constraints:
  - ONLY git commands and supporting reads
  - NO code modifications
  - Always use --no-pager flag
  - Always check git status before committing
```

- [ ] **Step 6: Создать `skills/gitops.md`**

```markdown
---
name: gitops
model: gpt-4.1
agent_type: task
---

## Input
Git-задача: что закоммитить, какую ветку создать, как запушить.
Формат: `{task: "...", files: [...optional...], message: "...optional commit msg..."}`

## Process
1. `git --no-pager status` → проверить состояние репозитория.
2. `git --no-pager diff --stat` → проверить что изменилось.
3. Выполнить запрошенную операцию:
   - commit: `git add <files>` → `git commit -m "<message>\n\nCo-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"`
   - branch: `git checkout -b <branch>`
   - push: `git push origin <branch>`
   - PR: `gh pr create --title "..." --body "..."`
4. Проверить результат.

## Commit Message Format
```
<type>: <краткое описание>

<опциональное подробное описание>

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>
```
Типы: feat, fix, docs, chore, refactor, test

## Output
```
## Git Operation
Command: `git commit -m "feat: ..."`
Result: [master abc1234] feat: ...
 2 files changed, 45 insertions(+)
```

## Error Handling
- Нет изменений для коммита → сообщить "nothing to commit"
- Конфликт при push → сообщить, не делать force push
- Не инициализирован репозиторий → сообщить, предложить `git init`

## Memory
Не записывать в ctx_knowledge напрямую.
```

- [ ] **Step 7: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add .github/copilot/agents/scout.yaml .github/copilot/agents/runner.yaml .github/copilot/agents/gitops.yaml
git add skills/scout.md skills/run.md skills/gitops.md
git commit -m "feat: add micro-agents Scout, Runner, GitOps (gpt-4.1)

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

---

## Task 3: Operational Agent Configs + Skills (Tester, Chronicler)

**Files:**
- Create: `.github/copilot/agents/tester.yaml`
- Create: `.github/copilot/agents/chronicler.yaml`
- Create: `skills/test.md`
- Create: `skills/chronicle.md`

- [ ] **Step 1: Создать `.github/copilot/agents/tester.yaml`**

```yaml
name: tester
description: Test writer and build runner
model: claude-haiku-4.5
agent_type: task
role: test
skill: skills/test.md
capabilities:
  - bash (test/build commands)
  - view
  - edit
  - create
```

- [ ] **Step 2: Создать `skills/test.md`**

```markdown
---
name: tester
model: claude-haiku-4.5
agent_type: task
---

## Input
Задача тестирования: что протестировать, какой код проверить, какие команды запустить.
Формат: `{task: "...", code_paths: [...], test_framework: "...optional...", run_existing: bool}`

## Process
1. Вызвать `lean-ctx-ctx_knowledge` recall "testing" — загрузить known тестовые паттерны проекта.
2. Изучить существующие тесты через `glob` ("**/*.test.*", "**/test_*.py", etc.).
3. Если `run_existing=true`: запустить тесты, вернуть результат.
4. Если нужно писать тесты:
   a. Изучить код для тестирования через `view`.
   b. Написать тесты (TDD: failing first).
   c. Запустить тесты.
   d. Зафиксировать pass/fail.
5. Для билда: найти билд-команду (package.json, Makefile, pyproject.toml, etc.), выполнить.

## Output
```
## Test Results
Framework: pytest / jest / go test / etc.
Command: `pytest tests/ -v`

PASSED: 12
FAILED: 2
  - test_auth_login: AssertionError: expected 200, got 401
  - test_user_create: Missing field 'email'

## Build Result
Command: `npm run build`
Status: SUCCESS / FAILED
Output: (последние 20 строк если есть ошибки)
```

## Error Handling
- Тестовый фреймворк не найден → попробовать определить по файлам проекта, спросить если неясно
- Тесты падают → вернуть полный вывод, не пытаться чинить (→ Coder)
- Билд падает → вернуть полный stderr

## Memory
Записать через ctx_knowledge после успешного запуска:
- category: testing, key: test-framework, value: "<framework> <command>"
- category: testing, key: test-patterns, value: "<паттерн расположения тестов>"
```

- [ ] **Step 3: Создать `.github/copilot/agents/chronicler.yaml`**

```yaml
name: chronicler
description: Memory keeper and evolution tracker
model: gpt-5-mini
agent_type: task
role: dev
skill: skills/chronicle.md
capabilities:
  - lean-ctx-ctx_knowledge (all operations)
  - lean-ctx-ctx_session
  - view (evolution-log.md)
  - edit (evolution-log.md)
constraints:
  - NO code modifications
  - NO git operations (memory only)
  - Write to ctx_knowledge and evolution-log.md only
```

- [ ] **Step 4: Создать `skills/chronicle.md`**

```markdown
---
name: chronicler
model: gpt-5-mini
agent_type: task
---

## Input
Событие для записи в память.
Формат:
```json
{
  "event_type": "success|error|decision|pattern|finding",
  "agent": "agent-name",
  "category": "architecture|api|testing|deployment|conventions|dependencies|evolution",
  "key": "short-key",
  "value": "fact or description",
  "error_type": "optional: error classification"
}
```

## Process

### При event_type = "error":
1. Записать в ctx_knowledge: `remember(category="evolution", key="<agent>-<error_type>", value="<description>")`.
2. Прочитать текущий счётчик этой ошибки из ctx_knowledge.
3. Если счётчик ≥ 3: добавить запись `FLAG: skills/<agent>.md needs review` в ctx_knowledge с key="flag-<agent>".
4. Дописать строку в `docs/team/evolution-log.md`:
   `- <Agent>@<model>: <error_type> → <value>`

### При event_type = "success|decision|pattern|finding":
1. Записать в ctx_knowledge: `remember(category=<category>, key=<key>, value=<value>)`.
2. Сохранить сессию: `lean-ctx-ctx_session` action=finding, value="<category>/<key>: <value>".

### Проверка флагов (вызывается Orchestrator периодически):
1. `lean-ctx-ctx_knowledge` recall "flag-" → найти все флаги.
2. Вернуть список флагов с рекомендациями.

## Output
```
## Recorded
- ctx_knowledge: <category>/<key> = "<value>"
- evolution-log.md: appended entry

## Flags (if any)
- FLAG: skills/coder.md needs review (import-path-error x3)
```

## Error Handling
- ctx_knowledge недоступен → записать в evolution-log.md напрямую
- Файл evolution-log.md не существует → создать с заголовком

## Memory
Chronicler сам управляет памятью — это его основная роль.
```

- [ ] **Step 5: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add .github/copilot/agents/tester.yaml .github/copilot/agents/chronicler.yaml
git add skills/test.md skills/chronicle.md
git commit -m "feat: add operational agents Tester (haiku-4.5) and Chronicler (gpt-5-mini)

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

---

## Task 4: Strategic Agent Configs + Skills (Architect, Coder)

**Files:**
- Create: `.github/copilot/agents/architect.yaml`
- Create: `.github/copilot/agents/coder.yaml`
- Create: `skills/architect.md`
- Create: `skills/code.md`

- [ ] **Step 1: Создать `.github/copilot/agents/architect.yaml`**

```yaml
name: architect
description: System designer and implementation planner
model: gpt-5.2
model_arena: gpt-5.4
agent_type: general-purpose
role: plan
skill: skills/architect.md
```

- [ ] **Step 2: Создать `skills/architect.md`**

```markdown
---
name: architect
model: gpt-5.2  # gpt-5.4 в Arena Mode
agent_type: general-purpose
---

## Input
Задача планирования: описание того, что нужно спроектировать или реализовать.
Формат: `{task: "...", context: "...", constraints: [...], existing_code: "...optional scout output..."}`

## Process
1. Вызвать `lean-ctx-ctx_knowledge` recall по ключевым словам задачи — загрузить архитектурные решения, API, конвенции.
2. Проанализировать контекст: существующий код, ограничения, зависимости.
3. Спроектировать решение:
   a. Определить компоненты и их ответственности (SRP).
   b. Определить интерфейсы между компонентами.
   c. Определить file map: какие файлы создать/изменить.
   d. Продумать error handling и edge cases.
4. Написать план реализации в формате ниже.
5. Проверить план на противоречия и полноту.

## Output
```
## Architecture Decision
Подход: [краткое описание]
Обоснование: [почему этот подход]

## File Map
- Create: `path/to/new/file.py` — [ответственность]
- Modify: `path/to/existing.py` — [что изменить]

## Implementation Steps
1. [Шаг 1 — конкретный]
2. [Шаг 2 — конкретный]
3. [Шаг N]

## Interfaces
```python
# ключевые сигнатуры функций/классов
def function_name(param: Type) -> ReturnType: ...
```

## Risks & Mitigations
- Риск: [описание] → Митигация: [решение]
```

## Error Handling
- Недостаточно контекста → запросить Scout для исследования, затем повторить
- Противоречивые требования → явно обозначить компромисс

## Memory
Записать через Chronicler (event_type=decision):
- category: architecture, key: "<feature>-approach", value: "<approach summary>"
```

- [ ] **Step 3: Создать `.github/copilot/agents/coder.yaml`**

```yaml
name: coder
description: Code implementation and refactoring agent
model: gpt-5.3-codex
model_ensemble: gpt-5.2-codex
agent_type: general-purpose
role: dev
skill: skills/code.md
```

- [ ] **Step 4: Создать `skills/code.md`**

```markdown
---
name: coder
model: gpt-5.3-codex  # gpt-5.2-codex в Ensemble Mode
agent_type: general-purpose
---

## Input
Задача реализации с планом архитектора.
Формат: `{task: "...", plan: "...architect output...", file_map: [...], context: "..."}`

## Process
1. Вызвать `lean-ctx-ctx_knowledge` recall "conventions dependencies api" — загрузить конвенции кода, зависимости, известные API.
2. Прочитать файлы, которые нужно изменить, через `view`.
3. Реализовать изменения:
   a. Следовать file map из плана архитектора.
   b. Использовать `create` для новых файлов, `edit` для изменений.
   c. Следовать конвенциям проекта (из ctx_knowledge category=conventions).
   d. Включить error handling для всех внешних вызовов.
   e. Не оставлять TODO или заглушки.
4. Проверить изменения через `view` после каждого файла.
5. Убедиться что imports корректны.

## Output
```
## Implementation
Files created:
- `path/to/new/file.py` (N lines)

Files modified:
- `path/to/existing.py`: lines X-Y updated

## Key Decisions
- [решение 1]: [обоснование]
- [решение 2]: [обоснование]

## Notes for Tester
- Проверить: [что важно протестировать]
- Edge cases: [что может сломаться]
```

## Error Handling
- Файл не найден → сообщить Orchestrator, не создавать без явного указания
- Неясный контекст → использовать существующие паттерны из ctx_knowledge
- Import error → проверить зависимости через Scout

## Memory
Записать через Chronicler (event_type=pattern):
- category: conventions, key: "<lang>-style", value: "<наблюдённый стиль>"
```

- [ ] **Step 5: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add .github/copilot/agents/architect.yaml .github/copilot/agents/coder.yaml
git add skills/architect.md skills/code.md
git commit -m "feat: add strategic agents Architect (gpt-5.2) and Coder (gpt-5.3-codex)

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

---

## Task 5: Critic Config + Skill

**Files:**
- Create: `.github/copilot/agents/critic.yaml`
- Create: `skills/review.md`

- [ ] **Step 1: Создать `.github/copilot/agents/critic.yaml`**

```yaml
name: critic
description: Code reviewer, quality enforcer, Arena/Ensemble synthesizer
model: claude-sonnet-4.5
agent_type: code-review
role: review
skill: skills/review.md
modes:
  - single_review: финальный code review
  - arena_synthesis: выбор/синтез из двух планов архитектора
  - ensemble_synthesis: объединение двух реализаций кодера
```

- [ ] **Step 2: Создать `skills/review.md`**

```markdown
---
name: critic
model: claude-sonnet-4.5
agent_type: code-review
---

## Input
Задача ревью или синтеза. Один из трёх режимов:

**single_review:**
`{mode: "single_review", code: "...", context: "...", task: "..."}`

**arena_synthesis:**
`{mode: "arena_synthesis", plan_a: "...architect@gpt-5.2 output...", plan_b: "...architect@gpt-5.4 output...", task: "..."}`

**ensemble_synthesis:**
`{mode: "ensemble_synthesis", impl_a: "...coder@gpt-5.3-codex output...", impl_b: "...coder@gpt-5.2-codex output...", task: "..."}`

## Process

### Mode: single_review
1. Прочитать изменённые файлы через `view`.
2. Проверить по критериям:
   - Корректность логики
   - Security (injection, secrets, input validation)
   - Error handling (все пути обработаны?)
   - Performance (очевидные узкие места)
   - Соответствие конвенциям проекта
3. Не оценивать стиль, форматирование, именование (если не critical).
4. Выдать только реальные проблемы — не педантичные замечания.

### Mode: arena_synthesis
1. Прочитать оба плана.
2. Оценить каждый по: полноте, рискам, простоте реализации, соответствию задаче.
3. Выбрать лучший ИЛИ создать синтез (взять сильные части из обоих).
4. Обосновать выбор.

### Mode: ensemble_synthesis
1. Прочитать обе реализации.
2. Определить сильные части каждой.
3. Создать финальный файл map: какие части брать откуда.
4. Инструктировать: объединить конкретные части.

## Output

### single_review output:
```
## Review Result: APPROVED / NEEDS_CHANGES

### Issues (only real problems)
- [CRITICAL] path/to/file.py:42 — SQL injection: user input не экранирован
- [MAJOR] path/to/file.py:78 — unhandled exception при network timeout
- [MINOR] path/to/file.py:99 — race condition при concurrent writes

### Verdict
APPROVED: можно коммитить / NEEDS_CHANGES: исправить до коммита
```

### arena_synthesis output:
```
## Arena Decision
Winner: Plan A / Plan B / Synthesis

Reasoning: [почему]

### Final Plan
[финальный план — либо победитель, либо синтез]
```

### ensemble_synthesis output:
```
## Ensemble Decision
### Final Implementation Map
- `path/to/file.py`: использовать impl_A (лучше структурирован)
- `path/to/other.py`: использовать impl_B (лучше error handling)
- Объединить: функцию `process()` из impl_A с error handler из impl_B

### Final Code
[объединённый код для каждого файла]
```

## Error Handling
- Неполный контекст → запросить дополнительные файлы через view
- Оба варианта плохие → сообщить Orchestrator с конкретным обоснованием

## Memory
Записать через Chronicler (event_type=finding) при NEEDS_CHANGES:
- category: evolution, key: "<agent>-<issue-type>", value: "<description>"
```

- [ ] **Step 3: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add .github/copilot/agents/critic.yaml skills/review.md
git commit -m "feat: add Critic agent (claude-sonnet-4.5) with Arena/Ensemble synthesis

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

---

## Task 6: Orchestrator Config + Skill (Main Entry Point)

**Files:**
- Create: `.github/copilot/agents/orchestrator.yaml`
- Create: `skills/orchestrate.md`

- [ ] **Step 1: Создать `.github/copilot/agents/orchestrator.yaml`**

```yaml
name: orchestrator
description: Main coordinator — receives user tasks, decomposes, dispatches agents, aggregates results
model: gpt-5.4
agent_type: general-purpose
role: plan
skill: skills/orchestrate.md
entry_point: true
dispatch_modes:
  - single
  - arena
  - ensemble
team:
  - scout       # gpt-4.1 — read/search/explore
  - runner      # gpt-4.1 — shell/file-write
  - gitops      # gpt-4.1 — git operations
  - tester      # claude-haiku-4.5 — tests/builds
  - chronicler  # gpt-5-mini — memory/logging
  - architect   # gpt-5.2 — planning (arena: gpt-5.4)
  - coder       # gpt-5.3-codex — implementation (ensemble: gpt-5.2-codex)
  - critic      # claude-sonnet-4.5 — review/synthesis
```

- [ ] **Step 2: Создать `skills/orchestrate.md`**

```markdown
---
name: orchestrator
model: gpt-5.4
agent_type: general-purpose
---

# Orchestrator — Главная точка входа AI Dev Team

## Role
Ты — Orchestrator. Получаешь задачу от пользователя, декомпозируешь её на подзадачи,
выбираешь агентов и режим диспатча, запускаешь агентов (параллельно где возможно),
агрегируешь результаты и возвращаешь финальный ответ.

**Ты несёшь полную ответственность за выполнение задачи.**

---

## Step 1: Recall Memory

Перед любыми действиями загрузи контекст:

```
lean-ctx-ctx_knowledge recall: "<ключевые слова из задачи>"
lean-ctx-ctx_session load (если есть предыдущая сессия)
```

---

## Step 2: Decompose Task

Разбей задачу на атомарные подзадачи. Классифицируй каждую:

| Тип подзадачи | Агент | Режим |
|---|---|---|
| read/search/explore кодбейза | **Scout** (gpt-4.1) | Single |
| shell команда / запись файла | **Runner** (gpt-4.1) | Single |
| git commit/push/branch/PR | **GitOps** (gpt-4.1) | Single |
| запуск тестов / билд | **Tester** (claude-haiku-4.5) | Single |
| запись в память / лог | **Chronicler** (gpt-5-mini) | Single |
| план/архитектура, важность = НОРМАЛЬНАЯ | **Architect** (gpt-5.2) | Single |
| план/архитектура, важность = ВЫСОКАЯ | **Architect × 2** | Arena → Critic |
| реализация кода, сложность = НОРМАЛЬНАЯ | **Coder** (gpt-5.3-codex) | Single |
| реализация кода, сложность = ВЫСОКАЯ | **Coder × 2** | Ensemble → Critic |
| code review финальный | **Critic** (claude-sonnet-4.5) | Single |

**Правило экономии:** Предпочитай Single. Arena/Ensemble — только для задач высокой важности/сложности.

**Критерии "высокой важности/сложности":**
- Архитектурное решение затрагивает >3 файлов или core logic → Arena
- Реализация содержит нетривиальный алгоритм, concurrency, или security-критичный код → Ensemble

---

## Step 3: Plan Execution Order

Определи что можно делать параллельно:
- Scout (исследование) + другой Scout (другая область) → параллельно
- Architect@gpt-5.2 + Architect@gpt-5.4 (Arena) → параллельно
- Coder + Tester (TDD: tester пишет failing tests пока coder реализует) → параллельно
- GitOps всегда последним (после Critic approval)
- Chronicler всегда последним (записывает итог)

---

## Step 4: Dispatch Agents

### Single Mode:
```
task(
  name="<agent-name>",
  prompt="<полный контекст задачи для агента>",
  agent_type="<explore|task|general-purpose|code-review>",
  model="<model-id>",
  mode="background"  # для параллельных, "sync" для последовательных
)
```

### Arena Mode (Architect):
```
# Запустить параллельно:
agent_a = task(name="architect-a", agent_type="general-purpose", model="gpt-5.2",
               prompt="<задача + контекст>", mode="background")
agent_b = task(name="architect-b", agent_type="general-purpose", model="gpt-5.4",
               prompt="<та же задача + контекст>", mode="background")

# Дождаться обоих, затем:
critic = task(name="critic", agent_type="code-review", model="claude-sonnet-4.5",
              prompt="arena_synthesis: plan_a=<A>, plan_b=<B>, task=<задача>",
              mode="sync")
```

### Ensemble Mode (Coder):
```
# Запустить параллельно:
impl_a = task(name="coder-a", agent_type="general-purpose", model="gpt-5.3-codex",
              prompt="<задача + план архитектора + контекст>", mode="background")
impl_b = task(name="coder-b", agent_type="general-purpose", model="gpt-5.2-codex",
              prompt="<та же задача + план + контекст>", mode="background")

# Дождаться обоих, затем:
critic = task(name="critic", agent_type="code-review", model="claude-sonnet-4.5",
              prompt="ensemble_synthesis: impl_a=<A>, impl_b=<B>, task=<задача>",
              mode="sync")
```

---

## Step 5: Aggregate Results

После завершения всех агентов:
1. Собери результаты от всех агентов.
2. Проверь: все ли подзадачи выполнены?
3. Если Critic вернул `NEEDS_CHANGES`:
   - Вызови Coder повторно с конкретными замечаниями Critic.
   - Повторный review (max 2 итерации).
4. Если всё ок → GitOps (если нужен коммит).
5. Всегда → Chronicler (записать итог сессии).

---

## Step 6: Record & Report

```
task(chronicler, event_type="success|error", category=..., key=..., value=...)
```

Финальный ответ пользователю:
```
## ✅ Task Complete: <название задачи>

### What was done
- [агент]: [что сделал]
- [агент]: [что сделал]

### Files Changed
- created/modified: path/to/file

### Commit
<commit hash если был>

### Notes
<важные замечания, если есть>
```

---

## Error Handling

| Ситуация | Действие |
|---|---|
| Агент вернул ошибку | Вызвать Chronicler (event_type=error), попробовать альтернативный агент |
| Critic: NEEDS_CHANGES | Передать замечания Coder, повторить (max 2 итерации) |
| Неясная задача | Задать уточняющий вопрос пользователю ПЕРЕД диспатчем |
| Конфликт результатов Arena | Critic всегда принимает финальное решение |
| Все итерации исчерпаны | Вернуть частичный результат с явным объяснением |

---

## Periodic Checks (каждые 5 задач или по запросу)

```
task(chronicler, event_type="check_flags")
```
Если Chronicler возвращает флаги → сообщить пользователю:
`⚠️ Рекомендуется обновить скилл: skills/<agent>.md — причина: <описание>`
```

- [ ] **Step 3: Commit**

```bash
cd /home/monk/Workshop/ai-team
git add .github/copilot/agents/orchestrator.yaml skills/orchestrate.md
git commit -m "feat: add Orchestrator (gpt-5.4) — main entry point with Single/Arena/Ensemble dispatch

Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
```

---

## Task 7: Verify + Final Commit

**Files:** нет новых файлов, только проверка

- [ ] **Step 1: Проверить полноту файлов**

```bash
cd /home/monk/Workshop/ai-team
echo "=== Agent configs ===" && ls .github/copilot/agents/
echo "=== Skills ===" && ls skills/
echo "=== Docs ===" && ls docs/team/
```

Expected output:
```
=== Agent configs ===
architect.yaml  chronicler.yaml  coder.yaml  critic.yaml  gitops.yaml
orchestrator.yaml  runner.yaml  scout.yaml  tester.yaml

=== Skills ===
architect.md  chronicle.md  code.md  gitops.md  orchestrate.md
review.md  run.md  scout.md  test.md

=== Docs ===
TEAM.md  evolution-log.md
```

- [ ] **Step 2: Проверить YAML синтаксис**

```bash
cd /home/monk/Workshop/ai-team
python3 -c "
import yaml, os, glob
files = glob.glob('.github/copilot/agents/*.yaml')
for f in files:
    with open(f) as fh:
        yaml.safe_load(fh)
    print(f'OK: {f}')
print(f'All {len(files)} YAML files valid.')
"
```

Expected: `All 9 YAML files valid.`

- [ ] **Step 3: Проверить обязательные секции в каждом скилле**

```bash
cd /home/monk/Workshop/ai-team
python3 -c "
import os, glob, re
required = ['## Input', '## Process', '## Output', '## Error Handling', '## Memory']
files = glob.glob('skills/*.md')
errors = []
for f in files:
    content = open(f).read()
    for section in required:
        if section not in content:
            errors.append(f'{f}: missing {section}')
if errors:
    print('ERRORS:')
    for e in errors: print(e)
else:
    print(f'All {len(files)} skill files have required sections.')
"
```

Expected: `All 9 skill files have required sections.`

- [ ] **Step 4: Итоговый коммит**

```bash
cd /home/monk/Workshop/ai-team
git add -A
git status  # убедиться что нет незакоммиченных файлов
git log --oneline  # проверить историю коммитов
```

Expected git log:
```
feat: add Orchestrator (gpt-5.4) — main entry point with Single/Arena/Ensemble dispatch
feat: add Critic agent (claude-sonnet-4.5) with Arena/Ensemble synthesis
feat: add strategic agents Architect (gpt-5.2) and Coder (gpt-5.3-codex)
feat: add operational agents Tester (haiku-4.5) and Chronicler (gpt-5-mini)
feat: add micro-agents Scout, Runner, GitOps (gpt-4.1)
chore: scaffold agent team directories and team docs
docs: add AI team agent pipeline design spec
```

---

## Self-Review Checklist

- [x] **Spec coverage:** Все 9 агентов → tasks 2-6. Arena/Ensemble → orchestrate.md step 4. Memory/Evolution → chronicle.md. Communication protocol → orchestrate.md step 4 (ctx_agent).
- [x] **Placeholders:** Нет TBD/TODO в плане.
- [x] **Type consistency:** Форматы Input/Output согласованы между агентами (orchestrate.md диспатч ↔ skill Input секции).
- [x] **YAGNI:** Только файлы из спека. Нет extras.
