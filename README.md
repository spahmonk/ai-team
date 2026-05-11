# AI Dev Team — Copilot CLI Plugin

9 специализированных агентов для разработки с оркестрацией через один скилл.

## Агенты

| Агент | Модель | Роль |
|---|---|---|
| **Orchestrator** | gpt-5.4 | Главная точка входа, разбивает задачи, диспетчеризует |
| **Architect** | gpt-5.2 | Технические решения, ADR, дизайн системы |
| **Coder** | gpt-5.3-codex | Реализация кода (TDD flow) |
| **Critic** | claude-sonnet-4.5 | Ревью, синтез Arena/Ensemble |
| **Tester** | claude-haiku-4.5 | Тест-спецификации, валидация |
| **Chronicler** | gpt-5-mini | Документация, evolution-log |
| **Scout** | gpt-4.1 | Исследование, чтение файлов |
| **Runner** | gpt-4.1 | Shell команды, билды |
| **GitOps** | gpt-4.1 | Git операции, PR, коммиты |

## Установка

```bash
curl -sL https://raw.githubusercontent.com/spahmonk/ai-team/master/install.sh | bash
```

После установки — перезапустить Copilot CLI.

## Использование

```
skill orchestrate
```

Затем описать задачу на русском или английском — оркестратор сам разобьёт на подзадачи и делегирует нужным агентам.

## Режимы диспетчеризации

- **Single** — один агент, быстрая задача
- **Arena** — два Architect конкурируют, Critic выбирает лучший
- **Ensemble** — два Coder решают независимо, Critic синтезирует

## Структура

```
skills/         ← 9 SKILL.md (Copilot CLI формат)
agents/         ← YAML конфиги агентов
install.sh      ← установщик
```
