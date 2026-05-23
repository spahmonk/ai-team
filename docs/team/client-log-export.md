# Client Log Export Runbook

Этот runbook описывает ручной экспорт local evolution log для передачи upstream maintainers. Он нужен, чтобы отправлять только полезную, отфильтрованную сводку — без лишнего сырого лога.
Категории ошибок и формат записи берите из `docs/team/evolution-log.md`.

## What the local evolution log is for

Local evolution log помогает клиенту разбирать повторяющиеся ошибки, замечать паттерны сбоев, фиксировать локальные workaround'и и улучшать работу plugin/agent в своём окружении.

## Where the log should live

Лог должен жить вне пользовательского project repo: в plugin-local или home-local space. Точный runtime path пока не фиксирован; важно лишь, чтобы он был локальным, стабильным и не смешивался с файлами проекта.

## What the log may contain

- краткие summaries инцидентов
- error categories и частоту повторения
- версии plugin / runtime
- environment summary
- локальные workaround'и и наблюдения
- заметки о том, какие шаги помогли снизить ошибку
- см. `docs/team/evolution-log.md` для актуальных категорий ошибок и формата записи

## What should not be shared

Экспорт должен быть консервативным по приватности:

- do not send secrets
- do not send unnecessary raw transcripts
- do not send unrelated project files

Также не включайте API keys, tokens, passwords, personal data, внутренние ссылки, или полный неотредактированный контекст, если он не нужен для разбора проблемы.

## How to prepare an export

1. Выберите только релевантные записи по нужному периоду или проблеме.
2. Удалите секреты, токены, пароли, персональные данные и любые случайные вставки из project files.
3. Оставьте только curated summary: что случилось, как часто, какие симптомы повторяются, что уже пробовали.
4. Если нужен пример, сократите transcript до минимально необходимого фрагмента.
5. Проверьте, что экспорт можно прочитать без доступа к исходному local log.

## Where to send it

Отправляйте экспорт только туда, где его ожидают upstream maintainers: в согласованный support channel, issue tracker, email alias или другой официально утверждённый канал команды. Если согласованного канала ещё нет, сначала уточните его у maintainers. Не публикуйте экспорт в публичных местах без явного разрешения.

## Minimal export template

```md
- Environment summary
- Plugin version
- Error categories seen repeatedly
- Example incidents
- Local workarounds that helped
- Sensitive data removal checkpoint: confirmed before sending
```
