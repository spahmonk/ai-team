$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Fail($Message) {
  Write-Error $Message
  exit 1
}

function Check-File($Path) {
  if (-not (Test-Path $Path -PathType Leaf)) {
    Fail "missing file: $Path"
  }
}

function Check-Contains($Path, $Pattern) {
  $content = Get-Content -Raw -Path $Path
  if (-not $content.Contains($Pattern)) {
    Fail "missing pattern '$Pattern' in $Path"
  }
}

Check-File "skills/mediator/SKILL.md"
Check-File "skills/mediator.md"
Check-File "agents/mediator.yaml"
Check-File ".github/copilot/agents/mediator.yaml"
Check-File ".github/copilot/config/handoff-envelope.yaml"
Check-File ".github/copilot/config/risk-rules.yaml"
Check-File ".github/copilot/config/network-allowlist.yaml"
Check-File ".github/copilot/config/model-selection.yaml"
Check-File "docs/team/lean-ctx-hive-v2.1.md"

Check-Contains "agents/mediator.yaml" "entry_point: true"
Check-Contains ".github/copilot/agents/mediator.yaml" "entry_point: true"

if ((Get-Content -Raw "agents/orchestrator.yaml").Contains("entry_point: true")) {
  Fail "orchestrator still marked as entry point in agents/orchestrator.yaml"
}
if ((Get-Content -Raw ".github/copilot/agents/orchestrator.yaml").Contains("entry_point: true")) {
  Fail "orchestrator still marked as entry point in .github/copilot/agents/orchestrator.yaml"
}

Check-Contains "skills/mediator/SKILL.md" "lean-ctx-first"
Check-Contains "skills/mediator/SKILL.md" "lean-ctx-ctx_read"
Check-Contains "skills/mediator/SKILL.md" "lean-ctx-ctx_compress"
Check-Contains "skills/orchestrate/SKILL.md" "Deterministic Policy Gate"
Check-Contains "README.md" "Mediator"
Check-Contains "README.md" "skill mediator"
Check-Contains "docs/team/TEAM.md" "Mediator"
Check-Contains "docs/team/lean-ctx-hive-v2.1.md" "semantic compression"

Write-Output "Lean-ctx hive verification passed."
