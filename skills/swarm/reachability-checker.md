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
  "result_type": "reachability_check",
  "commands_checked": ["cargo", "npm", "git"],
  "available_commands": ["cargo", "npm", "git"],
  "unavailable_commands": [],
  "tools_checked": ["semantic_search", "multi_read"],
  "available_tools": ["semantic_search", "multi_read"],
  "unavailable_tools": [],
  "summary": "All 3 commands and 2 tools are available and executable",
  "next_action": {
    "route": "orchestrator",
    "reason": "Environment ready"
  }
}
```

## Algorithm

1. For each command: try `which <cmd>` or equivalent
2. For each tool: check MCP tools/list or CLI help
3. If command not found, add finding with severity=critical, status=blocked
4. If tool not found, add finding with severity=critical
5. Return handoff with status ok/blocked
