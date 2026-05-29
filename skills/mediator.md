---
name: mediator
description: "Compatibility bridge for the canonical mediator skill."
---

<!--
Compatibility bridge: keep `skill: skills/mediator.md` working with the current
repository conventions. Canonical source: `skills/mediator/SKILL.md`.
-->

# Mediator

Canonical skill source: `skills/mediator/SKILL.md`.

Use the same behavior and contract defined there, including profile-aware routing:
- suggest `init-project` when project profile is missing;
- suggest `evolve-project` when profile appears stale;
- hand off bootstrap/refresh work to `evolutionist`.
