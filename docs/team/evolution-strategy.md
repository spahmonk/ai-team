# AI Team Evolution Strategy

This document explains how AI Team learns from agent activity without turning raw logs into automatic product changes.

## Why evolution exists

Evolution exists so the team can improve from real usage instead of depending only on guesses.

The goal is simple:

- reduce repeated mistakes
- preserve useful patterns
- keep the system understandable
- let maintainers decide what becomes durable

## Two evolution loops

There are two separate loops:

1. **Client-side evolution**
   - helps the local installation get better at its own work
   - uses recent activity to improve guidance, summaries, and local behavior

2. **Repository-side evolution**
   - helps the upstream project improve shared docs, skills, and conventions
   - uses curated exports, not raw logs

These loops are related, but they are not the same system.

## Client-side evolution

Client-side evolution is about the local install learning from what happened recently.

A single local event stream can help the client installation by showing:

- what the agent tried
- what failed
- what worked repeatedly
- which guidance was confusing

This is where short-lived raw logs are most useful. They support immediate debugging, local summaries, and temporary analysis.

## Repository-side evolution

Repository-side evolution is about improving the shared project.

The same event stream can help the repository only through curated export. That export should be reviewed, edited, and made explicit before it becomes part of the repo.

Important boundaries:

- raw logs are not the same thing as long-lived learnings
- the repository should not ingest private or noisy event history directly
- repo-side evolution remains human-controlled in this phase

## Log lifecycle and retention

Retention should be read in plain language:

- **raw local logs -> short-lived**
- **local summarized learnings -> longer-lived**
- **curated exports -> explicit maintainer-facing artifacts**

That means:

- keep raw logs only as long as they are needed for local troubleshooting or near-term analysis
- keep summarized learnings longer when they are useful across sessions
- keep curated exports as deliberate documents that maintainers can inspect and edit

## Log location principles

Logs should not live inside user project repositories.

They should live in plugin-local or home-local install space, so the project tree stays clean and the logs stay tied to the install that produced them.

This document does not lock the design to a specific runtime path yet. The exact storage path will be decided when the implementation exists.

## Privacy and safety boundaries

The default rule is conservative:

- do not treat logs as public by default
- do not export raw event streams automatically
- do not use logs to bypass normal review or consent
- do not store secrets, tokens, or sensitive project data in long-lived learnings
- do not assume every local event should become shared knowledge

If something is meant to leave the local client, it should be curated first.

## What is manual today

Today, evolution is manual.

Maintainers decide:

- what to review
- what to summarize
- what to export
- what to keep
- what to discard

That review step is the control point for this phase.

## What may become automated later

Later, some low-risk steps may be automated, but only after they are well understood.

Possible future automation could include:

- generating local summaries from recent logs
- flagging repeated issues for maintainer review
- preparing draft curated exports for human approval

Automatic telemetry or automatic export is out of scope for this cycle.
