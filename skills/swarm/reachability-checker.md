# Reachability Checker — Swarm Worker

Verifies that claimed commands and tools are actually executable end-to-end.

## Input

```json
{
  "commands": ["cargo", "npm", "git"],
  "tools": ["semantic_search", "multi_read", "fill"],
  "project_root": "/home/monk/Workshop/ai-team"
}
```

## Output (Handoff Envelope)

```json
{
  "handoff": {
    "status": "ok|blocked",
    "capability": "reachability-checker",
    "summary": "Tool 'semantic_search' not found in executable path",
    "artifacts": [],
    "findings": [
      {
        "severity": "critical",
        "message": "Command 'cargo' not in PATH or not executable",
        "evidence": "which cargo returned exit code 1"
      }
    ],
    "next_action": {
      "route": "runner",
      "reason": "Environment setup needed; dependencies missing"
    }
  }
}
```

## Algorithm

1. For each command: try `which <cmd>` or equivalent
2. For each tool: check MCP tools/list or CLI help
3. If command not found, add finding with severity=critical, status=blocked
4. If tool not found, add finding with severity=critical
5. Return handoff with status ok/blocked
