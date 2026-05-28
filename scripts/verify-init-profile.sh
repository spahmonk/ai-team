#!/usr/bin/env bash
set -euo pipefail

python3 -m runtime.ai_team_core.cli --help | grep -q "init-project"
python3 -m runtime.ai_team_core.cli --help | grep -q "evolve-project"
python3 -m runtime.ai_team_core.cli --help | grep -q "serve-mcp"
