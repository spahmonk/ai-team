# Swarm Operational Hardening Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close the remaining operational Swarm gaps: cleanup safety, reachability smoke checks, integration verification, and monitoring workflow.

**Architecture:** Keep Swarm capability-scoped. Add small YAML configs for policy-driven behavior and one verification script for repository-level integration checks. Avoid adding a runtime swarm executor.

**Tech Stack:** Markdown skill docs, YAML configs, POSIX shell verification script, existing git/bash tooling.

---

## File Map

- Create: `.github/copilot/config/cleanup-policies.yaml`
- Create: `.github/copilot/config/reachability-smoke-tests.yaml`
- Create: `scripts/verify-swarm.sh`
- Modify: `skills/swarm/cleanup-runner.md`
- Modify: `skills/swarm/reachability-checker.md`
- Modify: `skills/orchestrate/SKILL.md`
- Modify: `docs/team/evolution-log.md`

---

### Task 1: Add cleanup policy config

**Files:**
- Create: `.github/copilot/config/cleanup-policies.yaml`
- Modify: `skills/swarm/cleanup-runner.md`

- [ ] **Step 1: Write policy-driven cleanup config**
- [ ] **Step 2: Update cleanup-runner skill to reference cleanup-policies.yaml**
- [ ] **Step 3: Remove the global “older than 7 days” rule from prose**
- [ ] **Step 4: Verify with `grep -n "cleanup-policies\\|age_limit_days" .github/copilot/config/cleanup-policies.yaml skills/swarm/cleanup-runner.md`**
- [ ] **Step 5: Commit**

### Task 2: Add reachability smoke-test config

**Files:**
- Create: `.github/copilot/config/reachability-smoke-tests.yaml`
- Modify: `skills/swarm/reachability-checker.md`

- [ ] **Step 1: Define smoke commands for git, bash, and config/tool surface checks**
- [ ] **Step 2: Update reachability-checker algorithm to distinguish PATH discovery from smoke execution**
- [ ] **Step 3: Verify with `grep -n "smoke" .github/copilot/config/reachability-smoke-tests.yaml skills/swarm/reachability-checker.md`**
- [ ] **Step 4: Commit**

### Task 3: Add integration verification script

**Files:**
- Create: `scripts/verify-swarm.sh`
- Modify: `skills/orchestrate/SKILL.md`

- [ ] **Step 1: Create executable script that verifies files, configs, and doc sections**
- [ ] **Step 2: Reference the script from Orchestrator swarm operations docs**
- [ ] **Step 3: Run `bash scripts/verify-swarm.sh` and confirm exit 0**
- [ ] **Step 4: Commit**

### Task 4: Add monitoring workflow

**Files:**
- Modify: `docs/team/evolution-log.md`

- [ ] **Step 1: Add “Swarm Monitoring Workflow” section**
- [ ] **Step 2: Document append triggers, weekly review, and repeat-threshold escalation**
- [ ] **Step 3: Verify with `grep -n "Swarm Monitoring Workflow" docs/team/evolution-log.md`**
- [ ] **Step 4: Commit**

### Task 5: Final verification

**Files:**
- Test only

- [ ] **Step 1: Run `bash scripts/verify-swarm.sh`**
- [ ] **Step 2: Run `git status --short` and confirm clean output**
- [ ] **Step 3: Review final diff/stat**
