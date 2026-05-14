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
  "handoff": {
    "status": "ok|needs_escalation",
    "capability": "docs-sync-checker",
    "summary": "Docs drift detected: 2 tools in MCP but missing in README",
    "artifacts": [
      {
        "type": "diff",
        "path": "README.md",
        "ref": "lines 42-48"
      }
    ],
    "findings": [
      {
        "severity": "important",
        "message": "Tool 'fill' listed in MCP but missing from README",
        "evidence": "README.md has semantic_search, multi_read, overview but not fill"
      }
    ],
    "next_action": {
      "route": "coder",
      "reason": "Docs need update to match tool-list"
    }
  }
}
```

## Algorithm

1. Read README, help output, setup_mcp.rs, and MCP tools/list
2. Extract tool/command names from each surface
3. Detect missing or extra tools in any surface
4. If drift found, add findings with severity=important, route to coder
5. Return handoff with status ok/needs_escalation
