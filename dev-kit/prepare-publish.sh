#!/usr/bin/env bash
# Creates <plugin folder>/publish/ with only the files to install in NeuroRehab.
# Reads the plugin folder (next to dev-kit/); never writes into dev-kit/.
#
# Usage (from the plugin folder):  ../dev-kit/prepare-publish.sh
# Or:                              ./dev-kit/prepare-publish.sh ./my_plugin

set -euo pipefail
KIT_ROOT="$(cd "$(dirname "$0")" && pwd -P)"
# shellcheck source=kit-common.sh
source "$KIT_ROOT/kit-common.sh"
resolve_plugin_root "${1:-}"
ROOT="$PLUGIN_ROOT"
PUBLISH_DIR="$ROOT/publish"

rm -rf "$PUBLISH_DIR"
mkdir -p "$PUBLISH_DIR"

if [[ ! -f "$ROOT/plugin.toml" ]]; then
  echo "Missing file: plugin.toml" >&2
  exit 1
fi
cp "$ROOT/plugin.toml" "$PUBLISH_DIR/"

# Optional but recommended runtime requirements (auto plugin venv on client)
if [[ -f "$ROOT/requirements.txt" ]]; then
  cp "$ROOT/requirements.txt" "$PUBLISH_DIR/"
fi

ENTRY="main.py"
if [[ -f "$ROOT/plugin.toml" ]]; then
  # POSIX classes only: BSD sed/grep (macOS) do not support \s.
  MATCHED="$(grep -E '^[[:space:]]*entry[[:space:]]*=' "$ROOT/plugin.toml" | head -n1 | sed -E 's/.*=[[:space:]]*"([^"]+)".*/\1/')"
  if [[ -n "$MATCHED" ]]; then
    ENTRY="$MATCHED"
  fi
fi

if [[ ! -f "$ROOT/$ENTRY" ]]; then
  echo "Entry file not found: $ENTRY" >&2
  exit 1
fi
cp "$ROOT/$ENTRY" "$PUBLISH_DIR/"

for py in "$ROOT"/*.py; do
  [[ -f "$py" ]] || continue
  base="$(basename "$py")"
  [[ "$base" == "$ENTRY" ]] && continue
  cp "$py" "$PUBLISH_DIR/"
done

# Root Python packages (directories with __init__.py). Skip venv/SDK/examples.
copy_publish_tree() {
  local src="$1"
  local dest="$2"
  mkdir -p "$dest"
  local entry
  for entry in "$src"/* "$src"/.[!.]* "$src"/..?*; do
    [[ -e "$entry" ]] || continue
    local name
    name="$(basename "$entry")"
    [[ "$name" == "__pycache__" || "$name" == ".venv" ]] && continue
    if [[ -d "$entry" ]]; then
      copy_publish_tree "$entry" "$dest/$name"
    else
      cp "$entry" "$dest/$name"
    fi
  done
}

for dir in "$ROOT"/*/; do
  [[ -d "$dir" ]] || continue
  base="$(basename "$dir")"
  case "$base" in
    .venv|.python|.uv-cache|tools|__pycache__|examples|neurorehab_plugin|publish|scripts|.git|.pytest_cache|.mypy_cache|.ruff_cache)
      continue
      ;;
  esac
  [[ -f "$dir/__init__.py" ]] || continue
  copy_publish_tree "$dir" "$PUBLISH_DIR/$base"
done

if ! grep -qE 'selection_mode[[:space:]]*=' "$PUBLISH_DIR/plugin.toml"; then
  echo "WARNING: published plugin.toml has no selection_mode (default one_or_more)." >&2
  echo "Add selection_mode = \"optional\" if the button should stay visible without selection." >&2
elif grep -qE '^[[:space:]]*#[[:space:]]*selection_mode[[:space:]]*=' "$PUBLISH_DIR/plugin.toml"; then
  echo "WARNING: selection_mode is commented out in source plugin.toml." >&2
  echo "Uncomment the line before publishing." >&2
fi

echo ""
echo "Verify publish/plugin.toml (selection_mode = optional for GUI without selection)."
echo "Confirm all user-visible text is in English (name, description, UI strings)."
if [[ -d "$PUBLISH_DIR/neurorehab_plugin" ]]; then
  echo "ERROR: publish/ must not contain neurorehab_plugin/ — SDK is dev-only." >&2
  exit 1
fi
echo "Ready for NeuroRehab: $PUBLISH_DIR"
echo "Plugins > Import plugin to database… > publish/ folder (or zip of publish/)."
echo "Then check To install and click Apply changes on this workstation."
