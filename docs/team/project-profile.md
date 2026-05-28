# Project profile (локальный профиль проекта)

**Project profile** — это локальный JSON‑файл, который фиксирует минимально‑достаточные факты о проекте для маршрутизации и планирования в MCP‑first потоке.
Он создаётся командой `init-project` и обновляется через `evolve-project`.

Важно:

- profile **не хранится в репозитории** и не должен коммититься.
- профиль **не строит планы «по догадкам»**: планирование опирается на явные ответы пользователя (см. `user_confirmed_intent`).

## Зачем он нужен

Project profile решает практическую проблему: у агентов должен быть устойчивый, дешёвый и проверяемый источник контекста.
Вместо того чтобы каждый раз читать весь репозиторий и «додумывать» команды/стек, система:

- снимает компактный **снимок формы репозитория** (`repo_shape`);
- фиксирует **команды build/test/lint**, если их можно извлечь из манифестов;
- формирует **role cards** — краткие карточки для Architect/Coder/Tester.

## Что содержит profile

Текущая версия схемы: `profile_version: "1"`.

Минимальный состав полей (смысл, не полный список):

- `project_id` — стабильный идентификатор корня проекта (хэш пути).
- `root_path` — абсолютный путь до корня.
- `repo_shape` — allowlist‑снимок ключевых файлов (например, `package.json`, `pyproject.toml`, `.github/workflows/...`, `README.md`).
- `detected_languages`, `toolchains` — сигналы стека (например, `javascript` + `npm`).
- `commands.build|test|lint` — нормализованные команды (например, `npm test`, `go test ./...`).
- `user_confirmed_intent` — **только явные** ответы пользователя (стадия, near‑term goals, do‑not‑break и т.д.).
- `role_cards` — производные «карточки ролей» (см. ниже).

### Role cards

Role cards — это компактные выжимки из profile, специально под задачи разных ролей.
Это часть runtime‑контракта: они предназначены для машинного чтения и дешёвого handoff.

Текущие role cards:

- `role_cards.architect`: `project_stage`, `near_term_goals`, `planned_migrations`, `repo_shape`, `risk_surfaces`
- `role_cards.coder`: `languages`, `toolchains`, `build_commands`, `lint_commands`, `conventions`, `do_not_break`, `expected_task_types`
- `role_cards.tester`: `test_commands`, `risk_surfaces`, `do_not_break`, `expected_task_types`

## Где хранится локальный профиль и как удалить

Профиль хранится в **state‑директории** пользователя (вне репозитория), в каталоге `ai-team/profiles/`.
На Linux по умолчанию это:

- `~/.local/state/ai-team/profiles/<project_id>.json`

Если задан `XDG_STATE_HOME`, используется он.
На macOS/Windows используется соответствующий platform state dir.

### Как найти точный путь

Самый простой способ — dry‑run:

```bash
python3 -m runtime.ai_team_core.cli init-project --root . --dry-run | jq -r .profile_path
```

(Если `jq` отсутствует, можно просто посмотреть поле `profile_path` в выводе JSON.)

### Как удалить

1) Удалить профиль конкретного проекта:

```bash
rm -f "$(python3 -m runtime.ai_team_core.cli init-project --root . --dry-run | python3 -c 'import json,sys; print(json.load(sys.stdin)["profile_path"])')"
```

2) Полностью очистить все локальные профили (сброс для всей установки):

```bash
rm -rf ~/.local/state/ai-team/profiles
```

## Явный intent: планы только из ответов пользователя

Поле `user_confirmed_intent` заполняется **только** из переданного payload через:

- `init-project --intent-json '{...}'`
- `init-project --intent-file path/to/intent.json`

Если intent не передан, значения остаются пустыми (например, `stage: ""`).
Это сделано специально: проектные планы и ограничения должны приходить из **явных ответов пользователя**, а не из «инференса» по коду.

Пример payload:

```json
{
  "stage": "active",
  "near_term_goals": ["stabilize auth"],
  "do_not_break": ["public API"],
  "planned_migrations": ["move to new router"],
  "expected_task_types": ["bugfix", "refactor"]
}
```
