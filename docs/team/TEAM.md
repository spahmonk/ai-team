# AI Dev Team — Reference

## Agents

| Agent | Model | Type | Role |
|---|---|---|---|
| 🎯 Orchestrator | `gpt-5.4` | general-purpose | Координатор, декомпозиция, диспатч |
| 🏛️ Architect | `gpt-5.2` / `gpt-5.4` (Arena) | general-purpose | Планы, системный дизайн |
| 💻 Coder | `gpt-5.3-codex` / `gpt-5.2-codex` (Ensemble) | general-purpose | Написание кода |
| 🔍 Critic | `claude-sonnet-4.5` | code-review | Code review, синтез Arena/Ensemble |
| 🧪 Tester | `claude-haiku-4.5` | task | Тесты, билды |
| 📚 Chronicler | `gpt-5-mini` | task | Память (ctx_knowledge), эволюция |
| 🔎 Scout | `gpt-4.1` | explore | Только чтение: grep, glob, view |
| ⚙️ Runner | `gpt-4.1` | task | Shell-команды, файловые операции |
| 🗂️ GitOps | `gpt-4.1` | task | git commit, push, branch, PR |

## Dispatch Modes

- **Single**: одна задача → один агент (по умолчанию)
- **Arena**: Architect × 2 (gpt-5.2 + gpt-5.4) → Critic синтезирует (для планирования)
- **Ensemble**: Coder × 2 (codex-5.3 + codex-5.2) → Critic объединяет (для сложного кода)

## Routing Rules

```
read/search/explore  → Scout  (gpt-4.1)
shell/file-write     → Runner (gpt-4.1)
git-*                → GitOps (gpt-4.1)
test/build/lint      → Tester (claude-haiku-4.5)
memory/log           → Chronicler (gpt-5-mini)
plan, importance=high → Arena(Architect×2) → Critic
plan, importance=normal → Architect (gpt-5.2)
code, complexity=high → Ensemble(Coder×2) → Critic
code, complexity=normal → Coder (gpt-5.3-codex)
review               → Critic (claude-sonnet-4.5)
```

## Entry Point

```
skill orchestrate
```

## Evolution

Chronicler автоматически логирует ошибки агентов. При ≥3 ошибках одного типа
флагует скилл для обновления. Смотри: `docs/team/evolution-log.md`
