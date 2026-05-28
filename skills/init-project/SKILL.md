---
name: init-project
description: "Bootstrap local project profile and role cards for MCP-first routing"
---

# init-project — явный bootstrap project profile

## Purpose
Создать локальный **project profile** и role cards для текущего корня проекта через runtime CLI.

## When to use
- Профиль отсутствует.
- Пользователь впервые запускает ai-team в репозитории.
- Mediator сообщает, что profile refs недоступны.

## Process
1. Определи корень проекта (`--root`), по умолчанию текущая директория.
2. Запусти dry-run:
   - `python3 -m runtime.ai_team_core.cli init-project --root "<root>" --dry-run`
3. Покажи пользователю summary (языки, toolchains, команды, role_cards).
4. После подтверждения пользователя запусти запись:
   - `python3 -m runtime.ai_team_core.cli init-project --root "<root>"`
5. Верни:
   - `profile_path`
   - refs на role cards
   - рекомендацию вызывать `evolve-project` при заметном дрейфе проекта.

## Rules
- Не делай широких сканов, если в dry-run уже хватает сигналов.
- Не выполняй build/test/lint в фоне во время init.
- Если пользователь просит только проверку, оставь dry-run без записи.
