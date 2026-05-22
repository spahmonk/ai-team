# Runtime contract layer

This document explains the runtime contract layer used by the `ai-team` agent system (Lean-CTX Hive v2.1).
The goal is to make agent-to-agent handoffs stable, machine-readable, and resilient to environment variance.

## Why it exists

The runtime contract layer is the thin, explicit agreement between:

- callers (Mediator / Orchestrator / workers), and
- receivers (other agents, validators, or downstream consumers of agent output).

It exists because multi-agent systems fail in predictable ways when the interface is implicit:

1. Handoffs drift into prose.
   - Free-form text makes routing brittle and hard to validate.
2. Tool availability is not guaranteed.
   - In different environments, a tool may be missing, blocked by policy, or error.
3. Debugging becomes nondeterministic.
   - Without a stable envelope, "what happened" is spread across chat text.
4. Security posture is weaker.
   - Without a strict interface, it is easier to leak raw context or accept untrusted instructions.

The contract layer is intentionally not a new transport engine. It is a format + semantics + fallback rules
that can be adopted incrementally.

## Canonical envelope

All machine-to-machine outputs MUST be wrapped in a canonical envelope.
The envelope is designed to be:

- stable (required keys are consistent),
- extensible (additive fields are allowed),
- validatable (cheap to lint/grep and easy to parse),
- routing-friendly (explicit "what next?" guidance).

### Envelope shape (canonical)

The canonical envelope used in `ai-team` is:

```json
{
  "result": {
    "result_type": "<type>",
    "payload": {}
  },
  "confidence": "high|medium|low",
  "escalation": {
    "needs_full_context": false,
    "needs_retry": false,
    "requested_focus_paths": [],
    "requested_semantic_queries": [],
    "reason": ""
  }
}
```

### Required semantics

- result.result_type
  - A stable identifier used for routing and downstream handling.
  - Should be capability-oriented, not implementation-oriented.
- result.payload
  - Structured data only.
  - May include file paths, line numbers, command outputs, refs.
- confidence
  - Expresses how safe it is for the caller to proceed without more context.
- escalation.*
  - Machine-readable flags for what is missing and how to recover.

### Backwards compatibility

During rollout, legacy shapes may appear (for example: older workers returning a flat result_type).
Compatibility can be tolerated temporarily, but canonical form is required for new or updated workers.

## Lean-ctx-first path

The preferred execution path is lean-ctx-first:

1. Identify intent
   - Convert user prose into a stable task intent.
   - Extract constraints (paths, safety rules, "do not commit", etc.).
2. Acquire context via lean-ctx tools
   - Prefer semantic recall, compact summaries, and explicit references.
   - Pull only what is needed for the current step.
3. Compress and reference
   - Produce a compact context summary.
   - Attach ctx_refs / focus paths instead of raw transcript forwarding.
4. Execute with minimal surface area
   - Run the smallest set of tool calls necessary.
   - Record evidence as structured artifacts.
5. Return canonical envelope
   - Always return the same envelope shape.
   - Populate escalation when context is insufficient.

Why lean-ctx-first matters:

- "Agents forwarding chats" produces high variance, high token cost, and low determinism.
- "Agents operating on references" is more auditable and stable as conversations grow.

## Compact fallback semantics

Compact fallback is a contract-preserving mode used only for the current step when required lean-ctx tool
calls are unavailable.

### When fallback triggers

Fallback activates if a required lean-ctx tool call is:

- missing from the runtime manifest,
- blocked by policy,
- or returns an execution error.

### Invariants (what must not change)

Even in fallback:

1. Canonical envelope is preserved.
2. Task intent is preserved.
3. Safety posture is preserved (no raw transcript dumps; no unbounded file reads).

### What changes in fallback

Fallback changes context acquisition strategy:

- Prefer a short context summary derived from what is currently available.
- Include targeted evidence (small snippets, exact file/line refs, command outputs).
- Populate escalation hints so the caller can recover deterministically.

### Escalation guidance

In fallback, use escalation fields to make recovery explicit:

- needs_full_context: true when compact summary may miss critical details.
- needs_retry: true when the failure looks transient (tool execution error).
- requested_focus_paths when the next agent should read specific files.
- requested_semantic_queries when semantic recall is required to proceed safely.

#### Example: concrete fallback escalation

Scenario: a worker needs to validate that its output matches the runtime contract, but a required lean-ctx
semantic recall tool is unavailable (missing/blocked). The worker keeps the canonical envelope, returns a
partial result, and escalates with specific paths + queries for the next agent.

```json
{
  "result": {
    "result_type": "runtime_contract.validation_partial",
    "payload": {
      "checked": ["canonical envelope shape"],
      "skipped": ["cross-doc consistency check"],
      "notes": "Semantic recall unavailable; unable to confirm the latest wording and invariants across docs."
    }
  },
  "confidence": "low",
  "escalation": {
    "needs_full_context": true,
    "needs_retry": false,
    "requested_focus_paths": [
      "docs/team/runtime-contract-layer.md",
      "docs/team/runtime-contract-presentation-plan.md"
    ],
    "requested_semantic_queries": [
      "compact fallback invariants",
      "escalation requested_focus_paths requested_semantic_queries example",
      "installability verification tooling requirements"
    ],
    "reason": "Cannot safely verify cross-document contract semantics without semantic recall; next agent should read the focus paths and resolve the queries."
  }
}
```

## Stability model

The stability model defines what can change without breaking downstream automation.

1) Stable wire keys

The following keys are treated as stable and should not be renamed:

- result.result_type
- result.payload
- confidence
- escalation (and its current subkeys)

Additive changes are allowed inside payload (payload is the extension point).

2) Additive evolution, not rewrites

- Add new optional fields without breaking consumers.
- Keep old fields until all known consumers have migrated.
- Prefer "new field + deprecate old" over "rename in place".

3) Validation as a gate

Treat envelope validation as a cheap quality gate:

- missing required fields -> retry once
- repeated invalid output -> escalate to Orchestrator/Critic with reason

4) Deterministic fallback rules

Fallback behavior is part of the contract. If lean-ctx calls fail, the system should degrade in a
predictable way instead of inventing new formats.

## Known trade-offs

- More upfront structure: authors must think in schemas and payloads.
- Less creative flexibility: contract reduces output freedom (by design).
- Risk of under-context: compression can omit details; escalation must be used honestly.
- Maintenance cost: contract versioning and consumer compatibility need periodic review.
- Not a full transport: contract does not provide delivery guarantees, persistence, or retries by itself.
