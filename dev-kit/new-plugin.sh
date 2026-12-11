#!/usr/bin/env bash
# Create a new plugin folder NEXT TO this dev-kit folder, from templates/starter/.
# The dev-kit folder itself is never modified.
#
# Usage (from anywhere):
#   ./dev-kit/new-plugin.sh my_plugin
#   -> creates ../my_plugin/ (plugin.toml with id = "my_plugin", main.py, ...)

set -euo pipefail
KIT_ROOT="$(cd "$(dirname "$0")" && pwd -P)"
TEMPLATE="$KIT_ROOT/templates/starter"
PLUGIN_ID="${1:-}"

if [[ ! "$PLUGIN_ID" =~ ^[a-z][a-z0-9_]{0,63}$ ]]; then
  echo "Usage: $0 <plugin_id>" >&2
  echo "Invalid plugin id: '$PLUGIN_ID'. Start with a letter, then lowercase letters, digits and underscores (max 64)." >&2
  exit 1
fi
if [[ ! -f "$TEMPLATE/plugin.toml" ]]; then
  echo "Starter template not found: $TEMPLATE (the dev-kit folder is incomplete: download it again)." >&2
  exit 1
fi

TARGET="$(dirname "$KIT_ROOT")/$PLUGIN_ID"
if [[ -e "$TARGET" ]]; then
  echo "Folder already exists: $TARGET (choose another plugin id, or keep working in that folder)." >&2
  exit 1
fi

mkdir -p "$TARGET"
cp -R "$TEMPLATE/." "$TARGET/"

# Replace the first `id = "..."` line (portable: no sed -i, no \s).
awk -v id="$PLUGIN_ID" '
  !done && /^id[[:space:]]*=[[:space:]]*"[^"]*"/ { print "id = \"" id "\""; done = 1; next }
  { print }
' "$TARGET/plugin.toml" > "$TARGET/plugin.toml.tmp"
mv "$TARGET/plugin.toml.tmp" "$TARGET/plugin.toml"

KIT_NAME="$(basename "$KIT_ROOT")"
echo "New plugin folder: $TARGET"
echo "Next steps:"
echo "  1. cd \"$TARGET\""
echo "  2. ../$KIT_NAME/setup-dev.sh"
echo "  3. edit plugin.toml + main.py (only in this folder; never edit $KIT_NAME/)"
echo "  4. ../$KIT_NAME/smoke-worker.sh"
echo "  5. ../$KIT_NAME/prepare-publish.sh  then Plugins > Import plugin to database… > publish/"
