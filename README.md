# AI Dev Team — Copilot CLI Plugin

Для краткого и понятного введения в продукт (онбординг и быстрый старт) см. [docs/team/product-overview.md](docs/team/product-overview.md).

10 специализированных агентов для разработки с cheap-mediator-first оркестрацией.

## Агенты

| Агент | Модель | Роль |
|---|---|---|
| **Mediator** | gpt-5-mini | Главная точка входа, дешёвый triage, compact handoff |
| **Orchestrator** | gpt-5.4 | Координатор после handoff, разбивает задачи, диспетчеризует |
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

```text
skill mediator
```

`skill orchestrate` остаётся доступным как прямой expert path, но по умолчанию теперь рекомендуется **Mediator**.

Затем описать задачу на русском или английском — mediator соберёт минимальный контекст, применит risk/model policies и передаст компактный handoff в orchestrator или узкому агенту.

## MCP-first bootstrap: init-project / evolve-project

`ai-team` теперь опирается на локальный **project profile** (вне репозитория): это минимальная машинно‑читаемая «карта проекта» и **role cards** для маршрутизации.

Основной workflow:

```text
skill init-project
skill evolve-project
```

Под капотом skills вызывают runtime CLI:

- `python3 -m runtime.ai_team_core.cli init-project --root .`
- `python3 -m runtime.ai_team_core.cli evolve-project --root .`

Где лежит профиль, что в нём есть и как удалить локальные данные: `docs/team/project-profile.md`.
Обзор core‑слоя и контрактных поверхностей: `docs/team/mcp-core.md`.

## Что изменилось в v2.1

- **cheap mediator by default**
- **lean-ctx-first / semantic compression** вместо пересылки полной истории
- **deterministic risk gates** для git/network/CI-infra/file deletion
- **binding model selection** с правилом cheapest-match
- **conservative rollout** для снижения ошибок

## Проверка

```bash
bash scripts/verify-swarm.sh
bash scripts/verify-hive-leanctx.sh
```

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

## Документация по эволюции

- [Модель и границы эволюции](docs/team/evolution-strategy.md)
- [Экспорт локальных логов для клиентов](docs/team/client-log-export.md)
- [Приём и обработка curated export для maintainers](docs/team/maintainer-evolution-runbook.md)
- [Журнал эволюции и accepted incidents](docs/team/evolution-log.md)
