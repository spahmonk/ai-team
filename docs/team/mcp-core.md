# MCP core (локальное ядро ai-team)

Этот документ описывает **локальное ядро** (`MCP core`) в текущей поставке `ai-team` и его публичные поверхности.

Ключевая идея: `ai-team` — **MCP-first** система, но первый и основной адаптер сейчас — **Copilot CLI** (skills + агенты).
Ядро предоставляет стабильные JSON‑команды и данные (project profile / role cards), чтобы агенты не «додумывали» контекст.

## MCP-first позиционирование (без лишней магии)

- **Core**: `runtime/ai_team_core` — маленький runtime‑пакет, который умеет строить/обновлять локальный project profile и отдавать машинно‑читаемые результаты.
- **Adapter #1 (сегодня)**: Copilot CLI — именно через него пользователь запускает skills (`skill mediator`, `skill init-project`, `skill evolve-project`).
- **MCP server**: команда `serve-mcp` уже присутствует как контрактная поверхность, но в текущей реализации это readiness‑stub (не поднимает сервер и не предоставляет tools).

То есть сейчас «MCP-first» означает: ядро и интерфейсы проектируются как отдельный core‑слой с явными контрактами, а Copilot CLI — первый реальный транспорт/адаптер.

## Init/Evolve workflow

Поток работы вокруг профиля всегда двухшаговый:

1. **init-project** — создать локальный profile (bootstrap).
2. **evolve-project** — пересобрать profile и показать diff; запись выполняется только после явного подтверждения.

Практически это используется так:

- если profile отсутствует → предложить `init-project`;
- если проект заметно изменился (манифесты/команды/stack) → предложить `evolve-project`.

## Команды core (runtime CLI)

Команды доступны через:

```bash
python3 -m runtime.ai_team_core.cli --help
```

### init-project

Dry-run (без записи):

```bash
python3 -m runtime.ai_team_core.cli init-project --root . --dry-run
```

Запись профиля:

```bash
python3 -m runtime.ai_team_core.cli init-project --root .
```

Вывод всегда JSON и содержит, среди прочего:

- `profile_version`
- `profile_path` (абсолютный путь вне репозитория)
- `repo_shape`, `detected_languages`, `toolchains`
- `commands` (build/test/lint)
- `user_confirmed_intent`
- `role_cards`

### evolve-project

Dry-run (diff-first):

```bash
python3 -m runtime.ai_team_core.cli evolve-project --root . --dry-run
```

Если есть изменения, результат включает:

- `changes` — список отличий (field/before/after)
- `requires_confirmation: true`

Применение (только с подтверждением):

```bash
python3 -m runtime.ai_team_core.cli evolve-project --root . --confirm
```

### project-status

```bash
python3 -m runtime.ai_team_core.cli project-status
```

### serve-mcp

```bash
python3 -m runtime.ai_team_core.cli serve-mcp
```

На текущем этапе команда возвращает JSON‑readiness (версия Python и статус) и служит «контрактной точкой», чтобы внешний слой мог проверить наличие core.

## Где лежат локальные данные

Project profile хранится в state‑директории пользователя (см. подробнее: `docs/team/project-profile.md`).

Важно: это **локальные** данные установки, их можно безопасно удалять для сброса состояния.

## Почему планы не «инферятся» автоматически

Core фиксирует факты и явные пользовательские ответы.
Поля `user_confirmed_intent` заполняются только из `--intent-json/--intent-file`.
Это сделано сознательно: проектные планы должны быть результатом **явных ответов пользователя**, а repo‑side изменения и эволюция остаются curated/manual (см. `docs/team/evolution-strategy.md`).
