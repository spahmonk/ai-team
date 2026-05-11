# AI Team Agent Pipeline — Design Spec

**Date:** 2026-05-11  
**Status:** Approved  
**Scope:** Универсальный агентный конвейер разработки, управляемый оркестратором

---

## Problem Statement

Пользователь взаимодействует только с одним агентом — оркестратором. Все остальные агенты получают задачи от оркестратора и могут запускаться параллельно. Цель: максимальная эффективность при минимальных затратах на токены — самая дешёвая модель для каждой задачи.

---

## Architecture

### Directory Structure

```
ai-team/
├── .github/
│   └── copilot/
│       └── agents/               ← YAML-конфиги агентов
│           ├── orchestrator.yaml
│           ├── architect.yaml
│           ├── coder.yaml
│           ├── tester.yaml
│           ├── critic.yaml
│           ├── scout.yaml
│           ├── runner.yaml
│           ├── gitops.yaml
│           └── chronicler.yaml
├── skills/                       ← Рабочие процессы агентов
│   ├── orchestrate.md            ← Главный вход (пользователь вызывает этот)
│   ├── architect.md
│   ├── code.md
│   ├── test.md
│   ├── review.md
│   ├── scout.md
│   ├── run.md
│   ├── gitops.md
│   └── chronicle.md
└── docs/
    ├── superpowers/specs/        ← Спек-документы
    └── team/
        ├── TEAM.md               ← Справочник команды
        └── evolution-log.md      ← Лог ошибок и эволюции скиллов
```

### Control Flow

```
User → skill:orchestrate
  ↓
Orchestrator (gpt-5.4) декомпозирует задачу
  ↓ (параллельно где возможно)
  ├── Scout: исследует кодбейз (read-only)
  ├── Architect × 2: Arena Mode для планирования
  │     ├── Architect@gpt-5.2
  │     └── Architect@gpt-5.4
  │           ↓
  │     Critic синтезирует лучший план
  ↓
  ├── Coder: реализует (Single или Ensemble)
  ├── Tester: пишет/запускает тесты параллельно
  ↓
  Critic: финальный code review
  ↓
  GitOps: git add/commit/push если нужно
  ↓
  Chronicler: записывает память, лог эволюции
  ↓
User ← финальный ответ
```

---

## Agent Team (9 агентов)

### Стратегические агенты

| Агент | Модель | agent_type | Роль |
|---|---|---|---|
| **Orchestrator** | `gpt-5.4` | `general-purpose` | Координатор, декомпозиция, диспатч |
| **Architect** | `gpt-5.2` (default) / `gpt-5.4` (Arena) | `general-purpose` | Планы, дизайн системы |
| **Coder** | `gpt-5.3-codex` (default) / `gpt-5.2-codex` (Ensemble) | `general-purpose` | Написание кода, рефакторинг |
| **Critic** | `claude-sonnet-4.5` | `code-review` | Code review, синтез Arena/Ensemble, качество |

### Операционные агенты

| Агент | Модель | agent_type | Роль |
|---|---|---|---|
| **Tester** | `claude-haiku-4.5` | `task` | Написание тестов, запуск билдов |
| **Chronicler** | `gpt-5-mini` | `task` | Память (ctx_knowledge), лог эволюции |

### Микро-агенты (минимальная модель)

| Агент | Модель | agent_type | Роль |
|---|---|---|---|
| **Scout** | `gpt-4.1` | `explore` | Только чтение: grep, glob, view, исследование |
| **Runner** | `gpt-4.1` | `task` | Shell-команды, файловые операции (запись) |
| **GitOps** | `gpt-4.1` | `task` | Все git-операции: commit, push, branch, PR |

---

## Dispatch Modes

Оркестратор выбирает режим автоматически:

### Single Mode (по умолчанию)
```
task(agent, model=default) → результат
```
Использовать для: простые задачи, Scout, Runner, GitOps, Tester, Chronicler.

### Arena Mode (критические решения)
```
parallel:
  task(Architect @ gpt-5.2) → plan_A
  task(Architect @ gpt-5.4) → plan_B
↓
task(Critic) → синтез / выбор лучшего → final_plan
```
Использовать для: архитектурные решения, планирование сложных фич, ключевые design decisions.

### Ensemble Mode (сложная реализация)
```
parallel:
  task(Coder @ gpt-5.3-codex) → impl_A
  task(Coder @ gpt-5.2-codex) → impl_B
↓
task(Critic) → объединяет лучшие части → final_impl
```
Использовать для: алгоритмически сложный код, когда Arena не дала уверенного результата.

**Правило экономии:** Оркестратор предпочитает Single Mode. Arena/Ensemble — только если задача высокой важности или прошлые Single-попытки дали плохой результат.

---

## Memory System (Chronicler)

Chronicler использует `lean-ctx-ctx_knowledge` для персистентной памяти:

```yaml
categories:
  architecture:   # паттерны дизайна, решения
  api:            # найденные API, интерфейсы, контракты
  testing:        # что работает в тестах данного проекта
  deployment:     # как деплоить этот проект
  conventions:    # code style, naming conventions
  dependencies:   # зависимости, версии, совместимость
  evolution:      # ошибки агентов, предложения улучшений скиллов
```

### Evolution Loop

1. Агент возвращает ошибку или неожиданный результат
2. Orchestrator вызывает Chronicler с типом события: `agent-error`
3. Chronicler записывает в `evolution` category: `key: <agent>-<error-type>`
4. При накоплении ≥3 событий одного типа — Chronicler флагует скилл как требующий обновления
5. Orchestrator периодически (или по запросу пользователя) проверяет флаги
6. Если флаг подтверждён — вызывает `writing-skills` скилл для обновления

### Evolution Log File

`docs/team/evolution-log.md` — человекочитаемый лог для ревью пользователем:
```markdown
## 2026-05-11
- Coder@gpt-5.3-codex: import path error x2 → scout.md needs import resolution step
- GitOps: commit without staged files x1
```

---

## Skill Format Convention

Каждый скилл следует структуре:

```markdown
---
name: <agent-name>
model: <primary-model>
agent_type: <explore|task|general-purpose|code-review>
---

## Input
Что получает агент: формат входных данных.

## Process
Пошаговый рабочий процесс.

## Output
Формат ответа (краткий, структурированный).

## Error Handling
Что делать при ошибке: retry / escalate to Orchestrator / flag Chronicler.

## Memory
Что записывать через Chronicler (категория, ключ, значение).
```

---

## Communication Protocol

Агенты используют `lean-ctx-ctx_agent` message bus:

```
register(agent_type, role)          ← при старте
post(category, message, to_agent?)  ← отправка результата
read()                              ← чтение ответов
status(active|idle|finished)       ← обновление статуса
```

Orchestrator читает все сообщения после parallel dispatch и агрегирует результаты.

---

## Skill Selection Rule for Orchestrator

```
if task.type in [read, search, explore]       → Scout (gpt-4.1)
if task.type in [shell, file-write, install]  → Runner (gpt-4.1)
if task.type in [git-*]                       → GitOps (gpt-4.1)
if task.type in [test, build, lint]           → Tester (claude-haiku-4.5)
if task.type in [memory, log]                 → Chronicler (gpt-5-mini)
if task.type == plan AND importance == high   → Arena(Architect×2) → Critic
if task.type == plan AND importance == normal → Architect (gpt-5.2)
if task.type == code AND complexity == high   → Ensemble(Coder×2) → Critic
if task.type == code AND complexity == normal → Coder (gpt-5.3-codex)
if task.type == review                        → Critic (claude-sonnet-4.5)
```

---

## Out of Scope

- CI/CD pipeline integration (за пределами git push)
- Multi-repository coordination
- Real-time streaming responses between agents
- User authentication / secrets management

---

## Success Criteria

1. Пользователь может дать задачу оркестратору и получить результат без ручного управления агентами
2. Простые задачи (git, чтение файлов) используют только дешёвые модели
3. Планирование критических решений проходит через Arena Mode
4. Chronicler фиксирует паттерны и флагует устаревшие скиллы
5. Все агентские скиллы самодокументированы и независимо тестируемы
