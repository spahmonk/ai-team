#!/usr/bin/env bash
set -e

PLUGIN_NAME="ai-team"
MARKETPLACE="github-direct"
REPO="spahmonk/ai-team"
VERSION="1.0.0"
INSTALL_DIR="$HOME/.copilot/installed-plugins/$MARKETPLACE/$PLUGIN_NAME"
SETTINGS="$HOME/.copilot/settings.json"

echo "⚙️  Installing $PLUGIN_NAME plugin..."

# ── 1. Download ──────────────────────────────────────────────────────────────
if command -v gh &>/dev/null && gh auth status &>/dev/null 2>&1; then
  tmpdir=$(mktemp -d)
  gh repo clone "$REPO" "$tmpdir/repo" -- --depth=1 --quiet
  mkdir -p "$INSTALL_DIR"
  cp -r "$tmpdir/repo/." "$INSTALL_DIR/"
  rm -rf "$tmpdir"
elif command -v git &>/dev/null; then
  tmpdir=$(mktemp -d)
  git clone --depth=1 --quiet "https://github.com/$REPO.git" "$tmpdir/repo"
  mkdir -p "$INSTALL_DIR"
  cp -r "$tmpdir/repo/." "$INSTALL_DIR/"
  rm -rf "$tmpdir"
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
echo "✅  ai-team plugin installed!"
echo "   Restart Copilot CLI, then run:  skill orchestrate"
