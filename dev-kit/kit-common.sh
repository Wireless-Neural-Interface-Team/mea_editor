# shellcheck shell=bash
# Shared helpers for the dev-kit scripts. Sourced; do not run directly.
#
# Layout rule: the dev-kit folder is never modified. Each plugin is its own
# folder NEXT TO dev-kit/ (same parent folder):
#
#   Documents/
#   ├── dev-kit/      # this kit — read only
#   └── my_plugin/    # your plugin — plugin.toml, main.py, .venv/, publish/
#
# Requires KIT_ROOT to be set by the caller.

kit_layout_hint() {
  echo "Run the script from your plugin folder (cd ../my_plugin && ../dev-kit/<script>.sh)" >&2
  echo "or pass the plugin folder: ./dev-kit/<script>.sh ./my_plugin" >&2
  echo "Create a plugin with: ../dev-kit/new-plugin.sh my_plugin" >&2
}

# resolve_plugin_root [PLUGIN_DIR] -> sets PLUGIN_ROOT (default: current folder).
resolve_plugin_root() {
  local plugin="${1:-$PWD}"
  if [[ ! -d "$plugin" ]]; then
    echo "Plugin folder not found: $plugin" >&2
    exit 1
  fi
  local root kit
  root="$(cd "$plugin" && pwd -P)"
  kit="$(cd "$KIT_ROOT" && pwd -P)"
  case "$root/" in
    "$kit/"*)
      echo "The dev-kit folder must not be modified: develop the plugin in a folder next to it, not inside it." >&2
      echo "  dev-kit: $kit" >&2
      echo "  plugin:  $root" >&2
      kit_layout_hint
      exit 1
      ;;
  esac
  if [[ "$(dirname "$root")" != "$(dirname "$kit")" ]]; then
    echo "The plugin folder must sit next to the dev-kit folder (same parent folder)." >&2
    echo "  dev-kit: $kit" >&2
    echo "  plugin:  $root" >&2
    kit_layout_hint
    exit 1
  fi
  if [[ ! -f "$root/plugin.toml" ]]; then
    echo "No plugin.toml in $root." >&2
    kit_layout_hint
    exit 1
  fi
  PLUGIN_ROOT="$root"
}

# plugin_toml_value KEY -> first `KEY = "value"` of $PLUGIN_ROOT/plugin.toml.
plugin_toml_value() {
  # POSIX classes only: BSD sed/grep (macOS) do not support \s.
  sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" \
    "$PLUGIN_ROOT/plugin.toml" | head -n 1
}

# has_requirements FILE -> true when FILE has at least one non-comment line.
has_requirements() {
  [[ -f "$1" ]] && grep -qvE '^[[:space:]]*(#|$)' "$1"
}
