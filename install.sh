#!/usr/bin/env bash
set -euo pipefail

PLUGIN_NAME="ai-team"
MARKETPLACE="github-direct"
REPO="spahmonk/ai-team"
VERSION="1.0.0"
INSTALL_DIR="$HOME/.copilot/installed-plugins/$MARKETPLACE/$PLUGIN_NAME"
SETTINGS="$HOME/.copilot/settings.json"
STAGING_BASE="$HOME/.copilot/installer-staging/$PLUGIN_NAME"

echo "⚙️  Installing $PLUGIN_NAME plugin..."

# ── 1. Download ──────────────────────────────────────────────────────────────
if command -v gh &>/dev/null && gh auth status &>/dev/null 2>&1; then
  rm -rf "$STAGING_BASE"
  mkdir -p "$STAGING_BASE"
  gh repo clone "$REPO" "$STAGING_BASE/repo" -- --depth=1 --quiet
  mkdir -p "$INSTALL_DIR"
  cp -r "$STAGING_BASE/repo/." "$INSTALL_DIR/"
  rm -rf "$STAGING_BASE"
elif command -v git &>/dev/null; then
  rm -rf "$STAGING_BASE"
  mkdir -p "$STAGING_BASE"
  git clone --depth=1 --quiet "https://github.com/$REPO.git" "$STAGING_BASE/repo"
  mkdir -p "$INSTALL_DIR"
  cp -r "$STAGING_BASE/repo/." "$INSTALL_DIR/"
  rm -rf "$STAGING_BASE"
else
  mkdir -p "$INSTALL_DIR"
  curl -sL "https://github.com/$REPO/archive/refs/heads/master.tar.gz" \
    | tar -xz --strip-components=1 -C "$INSTALL_DIR"
fi

echo "   Downloaded to $INSTALL_DIR"

# ── 2. Register in Copilot CLI settings ──────────────────────────────────────
if [[ ! -f "$SETTINGS" ]]; then
  echo '{}' > "$SETTINGS"
fi

python3 - <<EOF
import json, datetime, sys

path = "$SETTINGS"
try:
    with open(path) as f:
        s = json.load(f)
except (json.JSONDecodeError, FileNotFoundError):
    s = {}

# Remove stale entry
s.setdefault("installed_plugins", [])
s["installed_plugins"] = [
    p for p in s["installed_plugins"]
    if not (p.get("name") == "$PLUGIN_NAME" and p.get("marketplace") == "$MARKETPLACE")
]

# Add fresh entry
s["installed_plugins"].append({
    "name": "$PLUGIN_NAME",
    "marketplace": "$MARKETPLACE",
    "version": "$VERSION",
    "installed_at": datetime.datetime.utcnow().isoformat() + "Z",
    "enabled": True,
    "cache_path": "$INSTALL_DIR"
})

# Enable
s.setdefault("enabledPlugins", {})
s["enabledPlugins"]["${PLUGIN_NAME}@${MARKETPLACE}"] = True

with open(path, "w") as f:
    json.dump(s, f, indent=4)

print("   Registered in settings.json")
EOF

echo ""
echo "Python/runtime prerequisites:"
if command -v python3 &>/dev/null; then
  python3 - <<'EOF'
import sys
print(f"   ✅ python3 detected: {sys.version.split()[0]}")
if sys.version_info < (3, 10):
    print("   ⚠️  Python 3.10+ is recommended for ai-team runtime features.")
EOF
  PYTHONPATH="$INSTALL_DIR${PYTHONPATH:+:$PYTHONPATH}" python3 -m runtime.ai_team_core.cli --help >/dev/null 2>&1 \
    && echo "   ✅ runtime module import check passed (runtime.ai_team_core.cli)." \
    || echo "   ⚠️  Could not import runtime.ai_team_core.cli. Reinstall plugin and verify Python path."
else
  echo "   ⚠️  python3 not found."
  echo "      Install Python 3.10+ and ensure 'python3' is available in PATH."
fi

echo ""
echo "✅  ai-team plugin installed!"
echo "   Restart Copilot CLI, then run:"
echo "     skill init-project"
