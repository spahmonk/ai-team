# AI Team — Swarm Execution Mode (Design Spec)

**Date:** 2026-05-13  
**Status:** Proposed (offline-autopilot draft)  
**Scope:** Добавить в `ai-team` режим роя микро-агентов при сохранении единой точки входа через Orchestrator.

---

## Problem Statement

Текущая команда уже разделена по ролям, но часть простых подзадач всё ещё проходит через «тяжёлые» универсальные траектории. Нужен режим **Swarm**, где:
- Orchestrator остаётся единственным входом для пользователя.
- Простые атомарные действия выполняются дешёвыми capability-scoped воркерами.
- Сложные архитектурные и кодовые решения остаются за Architect/Coder/Critic.
- Добавляются явные контракты handoff, cleanup hooks и автоматические quality guards.

---

## Assumptions

1. Пользователь сейчас офлайн; этот документ подготовлен автономно для последующего ревью.
2. В этом цикле выполняется только дизайн/спека, без реализации.
3. Swarm нужен как дополнительный режим диспатча, а не замена существующей команды.

---

## Approaches (2–3) and Trade-offs

### 1. Full-mesh Swarm
Каждый микро-агент может напрямую делегировать любому другому.

**Плюсы:** гибкость, высокая распараллеливаемость.  
**Минусы:** сложная трассировка, риск циклов/дубликатов, дорогой контроль качества.

### 2. Orchestrator-centric Swarm (**Recommended**)
Микро-агенты не делегируют напрямую друг другу; все handoff идут через Orchestrator (через структурированный контракт).

**Плюсы:** предсказуемость, детерминированный audit trail, простая блокировка плохих маршрутов.  
**Минусы:** больше нагрузки на Orchestrator.

### 3. Hybrid Escalation Mesh
Прямой handoff разрешён только в whitelisted парах (например Scout→Runner), остальные маршруты через Orchestrator.

**Плюсы:** баланс гибкости/контроля.  
**Минусы:** сложнее policy-матрица и диагностика.

**Recommendation:** стартовать с **Approach 2**; при стабильности добавить ограниченные mesh-пути как эволюцию.

---

## Target Architecture

### Core layers

1. **Ingress:** User → `skills/orchestrate/SKILL.md`
2. **Planner:** декомпозиция задачи на атомарные work-items
3. **Dispatcher:** выбор `single | arena | ensemble | swarm`
4. **Workers:** capability-scoped микро-агенты + текущие specialist-агенты
5. **Quality Gates:** Critic + policy checks + weak-test detection
6. **Memory/Evolution:** Chronicler + evolution log

### New Swarm workers (cheap tier)

- `path-guard` — нормализация/разрешённость путей
- `docs-sync-checker` — drift между README/help/setup/tool-list
- `reachability-checker` — проверка, что команды/инструменты реально достижимы
- `weak-test-detector` — эвристика «пустых»/слабых тестов (smoke-only, no assertions, tautologies)
- `cleanup-runner` — post-task cleanup (temp files, stale artifacts)

Модели: `gpt-4.1` или `gpt-5-mini` (по стоимости и детерминизму выполнения микрозадач).

---

## Handoff Contract (mandatory)

Каждый swarm worker возвращает унифицированный envelope:

```yaml
handoff:
  status: ok | needs_escalation | blocked
  capability: <worker-capability-id>
  summary: <one-line>
  artifacts:
    - type: file|diff|log|metric
      path: <optional>
      ref: <optional>
  findings:
    - severity: critical|important|minor
      message: <short>
      evidence: <file:line or command output>
  next_action:
    route: orchestrator|critic|coder|tester|runner
    reason: <short>
```

Правило: любой ответ без `status` или `next_action` считается невалидным и перезапускается 1 раз, затем эскалируется в Orchestrator.

---

## Execution Flow (Swarm Mode)

1. Orchestrator декомпозирует задачу.
2. Для атомарных cheap-check подзадач выбирается Swarm worker.
3. Результаты агрегируются в единый decision bundle.
4. При `critical/important` → Critic gate обязателен.
5. После merge результата выполняется `cleanup-runner`.
6. Chronicler фиксирует outcome + ошибки маршрутизации.

---

## Quality and Safety Rules

1. **Docs-sync gate:** любые изменения surface-команд требуют совпадения в `README`, `setup_mcp`, help и MCP tool-list.
2. **Reachability gate:** каждая заявленная команда/тул должна иметь минимум 1 end-to-end smoke/assertion.
3. **Weak-test gate:** тест помечается как слабый, если:
   - нет проверок результата,
   - только `status.success()` без содержательных assertions,
   - assertions дублируют константную правду.
4. **Cleanup gate:** удаление временных файлов и артефактов до финального отчёта.

---

## Error Handling

- `blocked` у воркера → возврат в Orchestrator с причиной и альтернативным маршрутом.
- `needs_escalation` → прямой handoff в Critic или specialist-агента.
- Повторный запуск одного и того же swarm worker ограничен 2 попытками.
- После 2 провалов: mandatory Chronicler log + fallback на specialist.

---

## Evolution Loop Updates

Добавить новые категории ошибок в `evolution-log`:
- `routing-loop`
- `weak-test-leak`
- `docs-surface-drift`
- `unreachable-command-claim`

При >=3 повторениях типа ошибки за 7 дней — флаг на обновление соответствующего skill.

---

## Out of Scope

- Полный P2P mesh между всеми агентами.
- Автоматическое изменение моделей на лету без policy.
- Кросс-репозиторная оркестрация.

---

## Success Criteria

1. Для простых задач доля выполнения cheap-tier workers >= 60%.
2. Количество пост-фактум правок из-за docs/help drift уменьшается.
3. Снижается число «успешных, но слабых» тестовых прогонов.
4. Orchestrator сохраняет единый, читаемый audit trail по всем handoff.

---

## Spec Self-Review

- Placeholder scan: `TODO/TBD` отсутствуют.
- Contradictions: не обнаружены; модель управления едина (orchestrator-centric).
- Scope: ограничен Swarm mode для текущего `ai-team`.
- Ambiguity: deterministic правила заданы через явные контракты/gates.

