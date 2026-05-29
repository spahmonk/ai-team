$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Fail($Message) {
  Write-Error $Message
  exit 1
}

if (-not (Test-Path "scripts/install.ps1" -PathType Leaf)) {
  Fail "missing installer: scripts/install.ps1"
}

if (-not (Select-String -Path "install.sh" -Pattern "skill init-project")) {
  Fail "install.sh must guide to skill init-project"
}

if (-not (Select-String -Path "scripts/install.ps1" -Pattern "skill init-project")) {
  Fail "scripts/install.ps1 must guide to skill init-project"
}

Write-Output "Init profile PowerShell verification passed."
