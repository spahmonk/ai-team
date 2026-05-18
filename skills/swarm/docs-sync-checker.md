# Docs Sync Checker — Swarm Worker

Detects drift between README, help text, setup_mcp, and MCP tool-list.

## Input

```json
{
  "project_root": "/home/monk/Workshop/ai-team",
  "check_surfaces": ["README", "help", "setup_mcp", "mcp_tools"]
}
```

## Output (Handoff Envelope)

```json
{
  "result_type": "docs_drift_check",
  "surfaces": [
    {
      "name": "README",
      "tools_found": ["semantic_search", "multi_read", "fill"]
    },
    {
      "name": "setup_mcp",
      "tools_found": ["semantic_search", "multi_read"]
    },
    {
      "name": "MCP_tools",
      "tools_found": ["semantic_search", "multi_read", "fill", "overview"]
    },
    {
      "name": "help_output",
      "tools_found": ["semantic_search", "multi_read", "fill"]
    }
  ],
  "gaps": [
    {
      "surface1": "MCP_tools",
      "surface2": "setup_mcp",
      "missing_tools": ["fill", "overview"],
      "severity": "important"
    }
  ],
  "summary": "Docs drift detected: 2 tools in MCP but missing in README",
  "next_action": {
    "route": "coder",
    "reason": "Docs need update to match tool-list"
  }
}
```

## Algorithm

1. Read README, help output, setup_mcp.rs, and MCP tools/list
2. Extract tool/command names from each surface
3. Detect missing or extra tools in any surface
4. If drift found, add findings with severity=important, route to coder
5. Return handoff with status ok/needs_escalation
