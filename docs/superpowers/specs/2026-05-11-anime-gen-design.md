# Anime Generator — Design Spec

**Date:** 2026-05-11  
**Status:** Approved  
**Scope:** Автоматический пайплайн генерации аниме-видео из книги (.txt/.md)

---

## Problem Statement

Полностью автоматический инструмент: подаёшь `.txt` книгу → получаешь набор `.mp4` эпизодов (по одному на главу) + финальный склеенный файл. Работает на бесплатных API с системой чекпоинтов для возобновления при исчерпании квот.

---

## Technology Stack

| Компонент | Сервис | Модель/API | Стоимость |
|---|---|---|---|
| Анализ сцен | Google AI Studio | Gemini 1.5 Flash | Бесплатно (15 RPM, 1M tok/day) |
| Генерация изображений | xAI Grok | Aurora | $25 free credits |
| Fallback изображений | Pollinations.ai | FLUX anime | Бесплатно, без ключа |
| Аудио (TTS) | Microsoft Edge TTS | ru-RU-SvetlanaNeural | Полностью бесплатно |
| Видео сборка | MoviePy + FFmpeg | — | Open source |
| Состояние/прогресс | SQLite | — | Локально |

**Важно:** $20 Google One AI Premium — потребительская подписка, НЕ API-доступ. Используем Google AI Studio free tier (отдельная регистрация, бесплатно).

---

## Architecture

### Directory Structure

```
ai-team/anime-gen/
├── cli.py                  ← точка входа
├── config.yaml             ← API ключи, настройки
├── requirements.txt
├── pipeline/
│   ├── __init__.py
│   ├── parser.py           ← .txt → главы → сцены
│   ├── analyzer.py         ← Gemini: сцена → визуальный промпт
│   ├── image_gen.py        ← Grok/fallback → изображение
│   ├── audio_gen.py        ← Edge TTS → аудио
│   └── assembler.py        ← кадры + аудио → MP4
├── providers/
│   ├── __init__.py
│   ├── gemini.py           ← Gemini AI Studio client
│   ├── grok.py             ← xAI Grok Aurora client
│   └── pollinations.py     ← Pollinations.ai client (no auth)
├── state/
│   ├── __init__.py
│   └── db.py               ← SQLite CRUD, status management
└── output/                 ← генерируется при запуске
    └── <book-slug>/
        ├── chapter_01/
        │   ├── scenes.json
        │   ├── images/
        │   ├── audio/
        │   └── episode_01.mp4
        └── full_anime.mp4
```

### Pipeline Flow

```
Input: book.txt
       ↓
[Parser] chapters[] → scenes[]
       ↓
for each scene (resumable):
  [Analyzer / Gemini Flash]
    text → visual_prompt + narration_text
       ↓ (parallel)
  [ImageGen]              [AudioGen]
  Grok Aurora             Edge TTS ru-RU
  (fallback: Pollinations) → audio_XX.mp3
  → frame_XX.png
       ↓ (merge)
  [Assembler / FFmpeg]
  frame + audio → scene clip
       ↓
[Assembler] chapter clips → episode_XX.mp4 (Ken Burns + transitions)
       ↓
[Assembler] all episodes → full_anime.mp4
```

---

## State Machine (SQLite)

### Schema

```sql
CREATE TABLE chapters (
  id       INTEGER PRIMARY KEY,
  title    TEXT,
  status   TEXT DEFAULT 'pending',  -- pending|in_progress|done
  video_path TEXT
);

CREATE TABLE scenes (
  id           TEXT PRIMARY KEY,     -- "ch01_s03"
  chapter_id   INTEGER,
  scene_idx    INTEGER,
  raw_text     TEXT,
  visual_prompt TEXT,
  narration    TEXT,
  image_path   TEXT,
  audio_path   TEXT,
  clip_path    TEXT,
  status       TEXT DEFAULT 'pending',
  -- pending|analyzing|imaging|audio|assembling|done|failed
  image_provider TEXT,               -- "grok" | "pollinations"
  error_msg    TEXT,
  FOREIGN KEY (chapter_id) REFERENCES chapters(id)
);
```

### Status Transitions

```
pending → analyzing → imaging → audio → assembling → done
                              ↘ failed (сохраняет error_msg)
```

При `QuotaError` (HTTP 429):
- Статус сцены остаётся на текущем шаге (не переходит в failed)
- Программа завершается с сообщением: `⏸ Квота исчерпана. Запустить завтра: python cli.py run`
- Следующий запуск продолжает с того же места

### Fallback Logic

```python
try:
    image = grok.generate(prompt)
    db.set_provider(scene_id, "grok")
except QuotaError:
    raise  # propagate — stop and checkpoint
except GrokError:
    image = pollinations.generate(prompt)
    db.set_provider(scene_id, "pollinations")
```

---

## Component Specifications

### Parser (`pipeline/parser.py`)

**Input:** путь к .txt файлу  
**Output:** `List[Chapter]` — каждая глава содержит список сцен

Алгоритм деления на главы: ищет заголовки вида `Глава N`, `Chapter N`, `ГЛАВА`, `##`, `#` (markdown). Если заголовков нет — делит по N абзацев (настраивается в config).

Деление главы на сцены: разбивка по абзацам или по двойному переносу строки. Минимум 50 слов на сцену, максимум 300 слов (остаток идёт в следующую сцену).

### Analyzer (`pipeline/analyzer.py`)

**Input:** текст сцены  
**Output:** `{visual_prompt: str, narration: str}`

Промпт к Gemini Flash:
```
Ты — аниматор. Получи текст сцены и верни JSON:
{
  "visual_prompt": "anime style, [место], [время], [персонажи], [действие], [настроение], masterpiece, high quality, detailed background, soft lighting",
  "narration": "текст для озвучки (сокращённый, max 200 символов)"
}
Текст сцены: {text}
```

### Image Generator (`pipeline/image_gen.py`)

**Input:** visual_prompt (строка)  
**Output:** путь к .png файлу

- Grok Aurora: POST `https://api.x.ai/v1/images/generations`  
  - `model: "grok-2-image"`, `n: 1`, `size: "1920x1080"`
- Pollinations.ai fallback: GET `https://image.pollinations.ai/prompt/{encoded_prompt}?width=1920&height=1080&model=flux&nologo=true`

### Audio Generator (`pipeline/audio_gen.py`)

**Input:** текст на русском  
**Output:** путь к .mp3 файлу

Edge TTS: `edge-tts --voice ru-RU-SvetlanaNeural --text "{narration}" --write-media output.mp3`  
Голос: `ru-RU-SvetlanaNeural` (женский, чистый). Альтернатива: `ru-RU-DmitryNeural` (мужской).

### Assembler (`pipeline/assembler.py`)

**Clip (сцена → видеофрагмент):**
1. Загрузить frame.png как ImageClip
2. Длительность = длина аудио + 0.5с
3. Ken Burns: `resize(lambda t: 1 + 0.02*t)` (2% zoom за всё время)
4. Добавить аудио
5. Сохранить как `clip_XX.mp4`

**Episode (глава → эпизод):**
1. Склеить clips с crossfade 0.3с
2. Сохранить как `episode_XX.mp4`

**Full (все эпизоды → итог):**
1. Конкатенация эпизодов без перехода (или с 0.5с fade)
2. Сохранить как `full_anime.mp4`

---

## CLI Interface

```bash
# Основные команды
python cli.py run book.txt          # запустить/возобновить генерацию
python cli.py run book.txt --dry-run # показать план без генерации

# Управление
python cli.py status                # таблица прогресса по главам/сценам
python cli.py render chapter 3      # пересобрать эпизод из готовых файлов
python cli.py reset chapter 3       # сбросить главу (удалить из DB и файлы)
python cli.py reset all             # полный сброс

# Утилиты  
python cli.py config --set grok_api_key=XXX
python cli.py config --validate     # проверить все API ключи
```

---

## Configuration (`config.yaml`)

```yaml
apis:
  gemini_api_key: ""       # Google AI Studio
  grok_api_key: ""         # xAI (x.ai)

tts:
  voice: "ru-RU-SvetlanaNeural"
  rate: "+0%"              # скорость речи

image:
  style: "anime, studio ghibli style"
  negative_prompt: "lowres, bad anatomy, watermark, text, blurry, nsfw"
  size: "1920x1080"

video:
  fps: 24
  transition_duration: 0.3  # crossfade в секундах
  scene_padding: 0.5         # тишина после аудио
  ken_burns_scale: 0.02      # масштаб zoom эффекта (0 = отключить)

parser:
  min_scene_words: 50
  max_scene_words: 300
  chapter_patterns:          # regex для определения глав
    - "^(Глава|Chapter|ГЛАВА)\\s+\\d+"
    - "^#+\\s+"
```

---

## Error Handling

| Ошибка | Действие |
|---|---|
| QuotaError (429) | Сохранить прогресс, завершить с инструкцией |
| ImageGenError (не квота) | Fallback на Pollinations.ai |
| TTS Error | Retry x3, затем failed |
| Gemini Error | Retry x2, затем использовать raw text как narration |
| FFmpeg Error | Logged + scene.status = failed, продолжить следующую |

---

## Dependencies (`requirements.txt`)

```
google-generativeai>=0.7
edge-tts>=6.1
moviepy>=1.0
requests>=2.31
pyyaml>=6.0
click>=8.1
rich>=13.0          # красивый CLI output
```

---

## Out of Scope

- Настоящая покадровая анимация (движение персонажей)
- Многоголосая озвучка (разные голоса для разных персонажей)
- Субтитры
- Фоновая музыка
- Web-интерфейс

---

## Success Criteria

1. `python cli.py run book.txt` генерирует все эпизоды без ручного вмешательства
2. При QuotaError прогресс сохраняется, повторный запуск продолжает с места остановки
3. При ошибке Grok → автоматически fallback на Pollinations.ai
4. Каждая глава → отдельный MP4 + итоговый `full_anime.mp4`
5. Видео: 1920×1080 HD, аудио RU, Ken Burns эффект
