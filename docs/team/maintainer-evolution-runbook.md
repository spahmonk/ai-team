# Maintainer Evolution Runbook

Этот runbook описывает, как maintainers принимают curated client exports, решают что действительно относится к upstream, и превращают подтверждённые наблюдения в аккуратные изменения репозитория.

## Intake sources

Основной источник intake для upstream maintainers — curated client export summaries. Это краткие, отредактированные сводки из локального client-side evolution, подготовленные на стороне клиента по правилам `docs/team/client-log-export.md` и уже очищенные от сырых логов, секретов и лишнего контекста. Maintainer работает именно с такой summary, а не с полным local log.

Дополнительно maintainers могут учитывать уже принятые записи из `docs/team/evolution-log.md`, если они помогают связать новый export с повторяющейся проблемой. Но новый repo-side evolution начинается именно с maintainer review входящей сводки.

## How to classify incoming exports

Каждый входящий export сначала разбирается на отдельные инциденты или повторяющиеся сигналы. Для каждого сигнала maintainer выбирает один основной bucket:

- docs problem
- skill problem
- config/policy problem
- routing problem
- local-only client issue

Практическое правило простое: выбирайте bucket по тому, где должен жить основной fix. Если проблема лучше всего устраняется через документацию — это `docs problem`; если нужен пересмотр текста навыка или инструкции агента — это `skill problem`; если источник в правилах, guardrails или YAML-настройках — это `config/policy problem`; если сбой вызван неверным handoff или выбором исполнителя — это `routing problem`. Если же summary описывает только особенности конкретной локальной установки и не требует общего repo change, это `local-only client issue`.

Если в одном export есть несколько разных причин, не пытайтесь насильно свести всё к одному bucket на весь документ: лучше разбить export на несколько инцидентов и классифицировать их отдельно.

Эти пять buckets — maintainer-facing intake classification. Они шире, чем runtime categories из `docs/team/evolution-log.md`, и нужны не для замены swarm taxonomy, а для решения, какой тип repo-side follow-up нужен.

| Swarm category | Default bucket | Note |
| --- | --- | --- |
| `docs-surface-drift` | `docs problem` | Обычно связан с несоответствием docs и кода. |
| `routing-loop` | `routing problem` | Обычно указывает на неверный handoff или выбор исполнителя. |
| `weak-test-leak` | `skill problem` | В `config/policy problem` переносите только если корень в threshold, guardrail или policy. |
| `unreachable-command-claim` | `config/policy problem` | Если review не показывает, что проблему создал text skill или operator guidance. |
| `path-escape-false-positive` | `config/policy problem` | Обычно это вопрос правил, а не локального клиента. |
| `cleanup-file-retention` | `config/policy problem` | Обычно это вопрос cleanup/policy, а не локального клиента. |

Если summary не даёт общего upstream action, используйте `local-only client issue` даже тогда, когда локальный симптом напоминает известную swarm category.

## How to decide local-only vs upstream issue

Maintainer считает сигнал upstream-worthy только если он указывает на изменение, которое имеет смысл делать в репозитории для всех пользователей или для общей maintainer surface.

Используйте такой фильтр:

1. Повторяется ли проблема за пределами одной локальной установки или выглядит правдоподобно воспроизводимой в общем случае?
2. Можно ли адресовать её через repo artifact: docs, skill text, config/policy или routing rules?
3. Не сводится ли проблема только к частному окружению клиента, локальным секретам, сетевым ограничениям или персональному workflow?

Если ответ на первые два вопроса — "да", а на третий — "нет", инцидент можно принимать как upstream issue. Если сигнал остаётся привязанным к конкретному client environment и не даёт общего repo-side action, его нужно оставить как `local-only client issue` без repo-side evolution change.

## How to record accepted incidents

Передавайте в логирующий поток `docs/team/evolution-log.md` только те инциденты, которые maintainer уже просмотрел и принял к дальнейшему разбору. Сам файл по-прежнему ведётся через существующий Chronicler/ctx_knowledge flow: maintainer формулирует краткое maintainer-reviewed summary, а затем именно этот summary попадает в журнал, а не сырой client export. Запись должна быть короткой и пригодной для последующего weekly review:

- дата review
- краткое описание принятого сигнала
- выбранный bucket
- planned follow-up на стороне репозитория или отметка, что сигнал оставлен local-only

Не переносите в лог сырые клиентские фрагменты без необходимости. Лог нужен как maintainer-facing журнал принятых наблюдений и решений, а не как зеркало исходного export.

## How to run repository-side evolution

Repo-side evolution остаётся human-controlled и проходит вручную:

1. Maintainer читает curated client export summary.
2. Maintainer классифицирует сигналы и отделяет `local-only client issue` от кандидатов в upstream work.
3. Для принятых upstream incidents maintainer формулирует конкретное изменение в репозитории: docs update, skill text update, config/policy update или routing change.
4. Изменение выполняется через обычный repo workflow — отдельный diff, review и понятный follow-up в истории репозитория.
5. После этого maintainer передаёт краткий результат review в существующий Chronicler/ctx_knowledge logging flow для `docs/team/evolution-log.md`, чтобы было видно, какой intake привёл к какому repo-side действию, не меняя human-controlled характер самого решения. Этот handoff остаётся manual today.

Важно: сам факт получения export не означает автоматического изменения repo. Сначала review, потом решение, и только затем ручное изменение репозитория.

## Expected outputs

После корректного maintainer review должны появиться понятные результаты:

- классифицированный набор инцидентов из client export summary
- явное решение по каждому сигналу: upstream follow-up или local-only disposition
- maintainer-reviewed запись о принятых инцидентах в `docs/team/evolution-log.md`
- при необходимости — отдельный issue, PR или docs/skill/config/routing diff в репозитории

Этого достаточно, чтобы превращать curated client exports в осмысленную repo-side эволюцию без автоматического ingest и без потери human review.
