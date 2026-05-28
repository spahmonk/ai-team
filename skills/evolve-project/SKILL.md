---
name: evolve-project
description: "Refresh local project profile with diff-first confirmation"
---

# evolve-project — обновление project profile

## Purpose
Обновить локальный project profile и role cards, когда структура/инструменты проекта изменились.

## Preconditions
- Существующий профиль уже создан через `init-project`.

## Process
1. Запусти dry-run:
   - `python3 -m runtime.ai_team_core.cli evolve-project --root "<root>" --dry-run`
2. Покажи пользователю diff (`changes`, `requires_confirmation`).
3. Если подтверждено — выполни запись:
   - `python3 -m runtime.ai_team_core.cli evolve-project --root "<root>" --confirm`
4. Верни обновлённые refs:
   - `profile_ref`
   - `role_card_refs`

## Rules
- Никогда не писать профиль без явного подтверждения при наличии diff.
- Если профиль не найден — остановиться и отправить в `init-project`.
- При малой уверенности просить точечные read-сигналы, а не полный repo scan.
