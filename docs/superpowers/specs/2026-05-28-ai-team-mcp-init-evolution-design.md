# AI Team MCP-first Init and Evolution Design

## Problem

`ai-team` is currently delivered as a Copilot CLI plugin with a strong mediator-first orchestration model, but its installation and runtime surface are tightly coupled to Copilot CLI.

That coupling blocks two goals:

1. making the core capability portable to other MCP-capable clients over time;
2. giving agents a reliable, explicit, project-aware bootstrap flow instead of relying on ad-hoc repository discovery during task execution.

The next design must preserve the current simple Copilot CLI experience while introducing a safe local foundation for cross-client use and project profiling.

## Goals

- Move `ai-team` toward an MCP-first local architecture without breaking the current Copilot CLI workflow.
- Add an explicit `init-project` flow that learns the project through lean-ctx-first profiling instead of broad repository scanning.
- Add an explicit `evolve-project` flow that refreshes the local project profile through a visible diff and confirmation step.
- Improve downstream agent performance by giving roles such as Architect, Coder, and Tester compact, role-specific project cards.
- Keep privacy and safety aligned with the existing client-local evolution model.

## Non-goals

- Shipping native GitHub Copilot extension integrations for VS Code or Visual Studio in this cycle.
- Automatic background profiling or automatic evolution updates.
- Repo-side automatic export of local evolution artifacts.
- Storing durable raw transcripts, full shell logs, or credential-adjacent data in the project profile.
- Building a cloud-hosted control plane for `ai-team`.

## Recommended approach

Use a **thin plugin adapter over a local MCP core**.

In this model:

- the Copilot CLI plugin remains the user-facing bootstrap layer;
- the shared intelligence moves into a local MCP server/core;
- project profiling, role-context generation, and profile evolution become MCP-backed capabilities;
- other client adapters can be added later against the same local core.

This is preferred over a plugin-first continuation because it removes long-term Copilot lock-in without forcing a cloud architecture or a complicated install story in the first implementation cycle.

## Alternatives considered

### 1. Plugin-first continuation

Keep all logic in the Copilot CLI plugin and add `init-project` there.

**Pros**
- Lowest implementation cost up front.
- Minimal immediate packaging change.

**Cons**
- Keeps `ai-team` tightly coupled to Copilot CLI.
- Makes future multi-client support harder.
- Keeps long-lived intelligence trapped in one adapter.

### 2. MCP-first local core with thin plugin adapters

Move durable runtime capabilities into a local MCP core and keep Copilot CLI as the first adapter.

**Pros**
- Best long-term portability.
- Preserves current UX.
- Clean boundary between product logic and client-specific presentation.

**Cons**
- Requires new local runtime surface.
- Needs careful lifecycle and policy design.

### 3. Remote/cloud core

Push the intelligence layer to a remote service.

**Pros**
- Centralized updates and global coordination.

**Cons**
- Worse privacy posture.
- More complicated install and auth story.
- Poor fit for local-first repository profiling.

### Decision

Adopt **Option 2**.

## Architecture

### 1. Copilot CLI adapter

The existing plugin remains the first-class UX surface for:

- install and update;
- user-facing skills such as `mediator`, `init-project`, and `evolve-project`;
- starting or connecting to the local MCP core;
- presenting summaries, findings, and profile diffs to the user.

This adapter should stay thin. It should not become the permanent home of project intelligence.

### 2. Local MCP core

The MCP core becomes the stable local capability layer.

Initial capabilities:

- `project.init`
- `project.evolve`
- `project.status`
- `project.profile.get`
- `context.for_role`
- `policy.evaluate`
- `handoff.validate`

The existing handoff envelope and runtime-contract work should be reused wherever possible as the canonical machine-readable boundary between orchestration layers.

### 3. Local profile store

Project intelligence is stored locally outside the repository.

Logical contents:

- current project profile;
- prior profile versions;
- role cards for Architect, Coder, and Tester;
- minimal evidence refs and freshness metadata;
- evolve diffs.

The store is client-local, not repo-local, and is never exported automatically.

### 4. Agent prompt layer

Mediator, Orchestrator, Architect, Coder, Tester, and other specialist roles remain prompt/behavior layers.

They become **profile-aware**, not **profile-dependent**:

- if a profile exists, they consume compact summaries and section refs;
- if no profile exists, they degrade gracefully to the current exploratory flow.

## Init and evolve flow

### `skill init-project`

`init-project` is an explicit bootstrap command run from the project root.

Default behavior:

- read-only;
- offline by default;
- lean-ctx-first;
- manifest-first;
- no hidden build/test execution.

Profiling order:

1. Read the most informative low-cost surfaces first:
   - manifests and lockfiles;
   - CI workflows;
   - root README and contributor-facing docs;
   - formatter, linter, and toolchain config;
   - high-level repo shape.
2. Build a confidence-scored project profile from those signals.
3. Ask the user a short structured follow-up about project plans rather than inferring them:
   - current stage;
   - near-term goals;
   - what must not be broken;
   - known migrations or rewrites;
   - task types they expect most often.
4. Store those answers separately as **user-confirmed project intent**.
5. Generate compact role cards from both repository evidence and confirmed intent.
6. Show the user a summary before saving.

If confidence remains low, the system may request permission for deeper targeted reads. It must not silently broaden the scan.

### `skill evolve-project`

`evolve-project` is an explicit refresh path.

It:

- reruns lean-ctx-first profiling;
- detects drift in manifests, repo shape, CI, commands, and conventions;
- compares the candidate profile to the saved version;
- shows a human-readable diff;
- writes the new version only after confirmation.

No background evolution is allowed in this cycle.

## Project profile model

The project profile stores **structured facts**, not durable raw history.

Recommended fields:

- project identifier and root;
- detected languages and confidence;
- manifests, package managers, and toolchains;
- candidate build/test/lint commands with provenance;
- repo topology summary;
- risk surfaces;
- coding and operational conventions;
- freshness timestamps;
- confidence levels;
- evidence refs;
- user-confirmed project intent.

Role cards are derived views over the profile:

- **Architect card** — architecture surfaces, module layout, migrations, risk zones, confirmed goals.
- **Coder card** — dominant languages, package/build surfaces, conventions, likely edit zones, confirmed non-break areas.
- **Tester card** — test commands, CI shape, validation surfaces, smoke-test candidates.

## Storage model

Store profile data outside the repository, for example under a user-local `ai-team` state directory.

Logical layout:

- `projects/<project-id>/profile.json`
- `projects/<project-id>/profiles/<timestamp>.json`
- `projects/<project-id>/cards/architect.json`
- `projects/<project-id>/cards/coder.json`
- `projects/<project-id>/cards/tester.json`
- `projects/<project-id>/evidence.json`
- `projects/<project-id>/evolve-diffs/<timestamp>.json`

The exact runtime path can vary by platform, but the design requirement is fixed: **local to the installation, outside the project repo**.

## Safety and privacy constraints

The first implementation cycle must stay conservative.

### Allowed by default

- read-only local inspection;
- manifest-first and lean-ctx-first profiling;
- storing structured profile facts, refs, confidence, and freshness metadata;
- explicit user-entered project goals and constraints.

### Not allowed by default

- hidden auto-scan after install or after sessions;
- background profile mutation;
- automatic network calls during init/evolve;
- repo-side auto-export;
- durable storage of raw transcripts or full shell logs;
- profile storage inside the repository tree.

### Hard boundaries

- credential-adjacent files must stay out of scope by default;
- project goals must come from the user when they matter, not from inference;
- agents receive derived cards and profile refs, not large raw dumps;
- all durable evolution beyond the local profile remains human-controlled.

## Consumption model

The profile should not bloat every prompt.

Instead:

- Mediator receives a short project summary plus a profile ref.
- Orchestrator receives the same summary plus the ability to pull specific sections.
- Specialist roles request only the sections they need.

Examples:

- Coder pulls conventions, language/tooling surfaces, and likely edit zones.
- Tester pulls test commands, CI signals, and validation surfaces.
- Architect pulls architecture surfaces, repo shape, and confirmed goals.

This keeps the system aligned with lean-ctx-first and compact handoff principles.

## Rollout plan

### Phase 1: MCP core foundation

- Introduce the local MCP core.
- Reuse existing policy and handoff contracts where possible.
- Keep Copilot CLI as the first adapter.
- Do not add profile evolution yet.

### Phase 2: `init-project`

- Ship explicit project initialization.
- Save a local project profile and role cards.
- Keep the system fully usable without a profile.

### Phase 3: `evolve-project`

- Add explicit diff-based refresh.
- Require user confirmation before writes.
- Keep evolution local and bounded.

### Phase 4: broader adapter support

- Validate additional MCP clients one by one.
- Do not claim broad client compatibility before verifying each surface.

## Acceptance criteria

The first shippable cycle should satisfy all of the following:

1. Copilot CLI users can still install and use `ai-team` without losing the current mediator-first flow.
2. `init-project` is explicit, read-only by default, and uses lean-ctx-first profiling.
3. The system asks the user about project plans instead of inventing them.
4. Profiles live outside the repository and contain only bounded structured facts.
5. Agents can consume role cards without requiring large prompt expansion.
6. `evolve-project` is explicit, diff-based, and confirmation-gated.
7. No hidden automatic evolution or repo-side export is introduced.
8. MCP support is real for the validated adapter surface, not just implied by internal architecture.

## Open implementation direction

The design is intentionally ready for planning, but conservative about sequencing:

- first make the local MCP core and profile schema real;
- then wire explicit init/evolve flows;
- then progressively route agents through profile-aware context retrieval.

That order preserves the current product while creating a stronger foundation for cross-client use.
