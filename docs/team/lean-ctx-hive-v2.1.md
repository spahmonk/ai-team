# Lean-CTX Hive v2.1

`ai-team` now targets a **mediator-first** architecture:

1. **Mediator** is the cheap default entrypoint.
2. **Orchestrator** handles decomposition and multi-agent routing after a compact handoff.
3. Agent-to-agent communication uses **compact envelopes** and prefers **semantic compression** over raw transcript forwarding.

## Core flow

`User -> Mediator -> Orchestrator -> Specialists -> Validators -> Chronicler`

## Default communication strategy

- Prefer **compact summaries**, `focus_paths`, and `ctx_refs`.
- Prefer **semantic compression** and structured handoff envelopes.
- Expand to full context only for:
  - low confidence
  - retry after failure
  - high-risk work

## Conservative mode

The default rollout is intentionally conservative:

- cheapest acceptable model first
- deterministic risk gates
- explicit confirmation for high-risk actions
- no aggressive context expansion by default

## High-risk actions

These always require policy handling and explicit approval:

- git write / push
- external network
- CI / infra changes
- file deletion

## Verification

Use:

```bash
bash scripts/verify-swarm.sh
bash scripts/verify-hive-leanctx.sh
```

On Windows:

```powershell
pwsh -File scripts/verify-hive-leanctx.ps1
```
