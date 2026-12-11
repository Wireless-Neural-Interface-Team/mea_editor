#!/usr/bin/env bash
# Isolated dev environment for ONE plugin (no system Python required).
#
# The dev-kit folder is never modified: uv, Python and the virtual environment
# are created in the plugin folder, which sits next to dev-kit/.
#
# Usage (from the plugin folder):
#   cd my_plugin
#   ../dev-kit/setup-dev.sh
# Or: ./dev-kit/setup-dev.sh ./my_plugin
#
# Creates in the plugin folder: tools/ (uv), .python/, .uv-cache/, .venv/.
# The SDK stays in dev-kit/neurorehab_plugin/: .venv points to it (a .pth file),
# nothing is copied or built inside dev-kit/.

set -euo pipefail
KIT_ROOT="$(cd "$(dirname "$0")" && pwd -P)"
# shellcheck source=kit-common.sh
source "$KIT_ROOT/kit-common.sh"
resolve_plugin_root "${1:-}"

# Override with NR_PYTHON_VERSION, not PYTHON_VERSION: the official Python
# Docker images and some CI runners export PYTHON_VERSION for their own Python.
PYTHON_VERSION="${NR_PYTHON_VERSION:-3.11.7}"
SDK_PATH="$KIT_ROOT/neurorehab_plugin"

if [[ ! -f "$SDK_PATH/__init__.py" ]]; then
  echo "SDK not found: $SDK_PATH (the dev-kit folder is incomplete: download it again)." >&2
  exit 1
fi

TOOLS_DIR="$PLUGIN_ROOT/tools"
UV_BIN="$TOOLS_DIR/uv"
UV_VERSION="0.6.14"

if [[ ! -x "$UV_BIN" ]]; then
  mkdir -p "$TOOLS_DIR"
  ARCH="$(uname -m)"
  OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
  case "$ARCH-$OS" in
    x86_64-linux|amd64-linux)
      UV_URL="https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-x86_64-unknown-linux-gnu.tar.gz"
      ;;
    arm64-darwin|aarch64-darwin)
      UV_URL="https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-aarch64-apple-darwin.tar.gz"
      ;;
    x86_64-darwin)
      UV_URL="https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-x86_64-apple-darwin.tar.gz"
      ;;
    *)
      echo "Unsupported platform: $ARCH $OS" >&2
      exit 1
      ;;
  esac
  echo "Downloading uv ($UV_VERSION)..."
  curl -fsSL "$UV_URL" -o "$TOOLS_DIR/uv.tar.gz"
  # The release tarball wraps the binaries in uv-<target>/; extract them
  # straight into tools/ (BSD and GNU tar both support --strip-components).
  tar -xzf "$TOOLS_DIR/uv.tar.gz" -C "$TOOLS_DIR" --strip-components=1
  rm -f "$TOOLS_DIR/uv.tar.gz"
  if [[ ! -f "$UV_BIN" ]]; then
    echo "uv binary not found after extracting $UV_URL" >&2
    exit 1
  fi
  chmod +x "$UV_BIN"
fi

export UV_PYTHON_INSTALL_DIR="$PLUGIN_ROOT/.python"
export UV_CACHE_DIR="$PLUGIN_ROOT/.uv-cache"
VENV_DIR="$PLUGIN_ROOT/.venv"
VENV_PYTHON="$VENV_DIR/bin/python"

echo "Plugin folder: $PLUGIN_ROOT"
echo "Installing Python $PYTHON_VERSION in .python/ ..."
"$UV_BIN" python install "$PYTHON_VERSION"

if [[ ! -x "$VENV_PYTHON" ]]; then
  echo "Creating .venv/ with this Python..."
  "$UV_BIN" venv "$VENV_DIR" --python "$PYTHON_VERSION"
else
  echo ".venv/ already exists."
fi

# Make the SDK importable without installing it into dev-kit/, and send
# bytecode caches to <plugin>/.pycache so nothing is written in dev-kit/.
"$VENV_PYTHON" - "$KIT_ROOT" "$PLUGIN_ROOT" <<'PY'
import pathlib, sys, sysconfig
kit, plugin = sys.argv[1], sys.argv[2]
cache = str(pathlib.Path(plugin) / ".pycache")
pth = pathlib.Path(sysconfig.get_paths()["purelib"]) / "neurorehab_dev_kit.pth"
pth.write_text(
    kit + "\n"
    + f"import sys; sys.pycache_prefix = sys.pycache_prefix or {cache!r}\n",
    encoding="utf-8",
)
PY
echo "SDK linked from $SDK_PATH"

for name in requirements.txt requirements-dev.txt; do
  if has_requirements "$PLUGIN_ROOT/$name"; then
    echo "Installing $name in .venv/ ..."
    "$UV_BIN" pip install --python "$VENV_PYTHON" -r "$PLUGIN_ROOT/$name"
  fi
done

echo ""
echo "Ready."
echo "  Python: $VENV_PYTHON"
echo "  Activate: source .venv/bin/activate   (from the plugin folder)"
echo "  Worker smoke test: ../dev-kit/smoke-worker.sh"
echo "  Publish: ../dev-kit/prepare-publish.sh"
echo "  Guide: ../dev-kit/GUIDE.md"
