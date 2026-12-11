# Smoke test: load the plugin entry in an isolated worker subprocess.
# Same runtime model as the NeuroRehab desktop client (venv worker).
#
# Usage (from the plugin folder, next to dev-kit/):
#   ..\dev-kit\setup-dev.ps1          # first time
#   ..\dev-kit\smoke-worker.ps1
#   ..\dev-kit\smoke-worker.ps1 -Entry main.py -PluginId my_plugin
# Or: .\dev-kit\smoke-worker.ps1 -Plugin .\my_plugin

param(
    [string]$Plugin = "",
    [string]$Entry = "",
    [string]$PluginId = ""
)

$ErrorActionPreference = "Stop"
$KitRoot = $PSScriptRoot
. (Join-Path $KitRoot "kit-common.ps1")
$Root = Resolve-PluginRoot -Plugin $Plugin -KitRoot $KitRoot
$VenvPython = Join-Path $Root ".venv\Scripts\python.exe"

if (-not (Test-Path $VenvPython)) {
    throw "Missing .venv/ in $Root. Run ..\dev-kit\setup-dev.ps1 first."
}

if (-not $PluginId) {
    $PluginId = Get-PluginTomlValue $Root "id"
}
if (-not $Entry) {
    $Entry = Get-PluginTomlValue $Root "entry"
}
if (-not $PluginId -or -not $Entry) {
    throw "Could not resolve plugin id/entry from plugin.toml."
}

$entryPath = Join-Path $Root $Entry
if (-not (Test-Path $entryPath)) {
    throw "Entry file not found: $Entry"
}

$pathSep = [System.IO.Path]::PathSeparator
$env:NR_SDK_ROOT = $KitRoot
$env:NR_PLUGIN_ROOT = $Root
$env:NR_PLUGINS_ROOT = $Root
$env:NR_PLUGIN_PYTHON = $VenvPython
$env:PYTHONPATH = "$Root$pathSep$KitRoot"
$env:PYTHONUNBUFFERED = "1"
# Bytecode caches go to the plugin folder: nothing is written in dev-kit/.
$env:PYTHONPYCACHEPREFIX = Join-Path $Root ".pycache"

$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$pyside = & $VenvPython -c "import PySide6; import os; print(os.path.dirname(PySide6.__file__))" 2>$null
$pysideOk = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = $prevEap
if ($pysideOk -and $pyside) {
    $env:NR_HOST_PYSIDE_PATH = ($pyside | Out-String).Trim()
    $env:PYTHONPATH = "$Root$pathSep$KitRoot$pathSep$($env:NR_HOST_PYSIDE_PATH)"
}

$pyCode = @"
import json, os, subprocess, sys
from pathlib import Path

root = Path(r'$Root')
venv_py = Path(r'$VenvPython')
entry = root / r'$Entry'
env = dict(os.environ)
proc = subprocess.Popen(
    [str(venv_py), '-m', 'neurorehab_plugin.worker_main'],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    text=True,
    cwd=str(root),
    env=env,
)
ready = json.loads(proc.stdout.readline())
if ready.get('event') != 'ready':
    raise SystemExit(f'Worker failed to start: {ready}')
proc.stdin.write(json.dumps({
    'id': 1,
    'op': 'configure',
    'plugin_id': r'$PluginId',
    'entry_path': str(entry),
}) + '\n')
proc.stdin.flush()
resp = json.loads(proc.stdout.readline())
if not resp.get('ok'):
    sys.stderr.write((resp.get('traceback') or resp.get('error') or 'configure failed') + '\n')
    raise SystemExit(1)
proc.stdin.write(json.dumps({'id': 0, 'op': 'shutdown'}) + '\n')
proc.stdin.flush()
proc.wait(timeout=10)
err = proc.stderr.read().strip()
if err:
    print(err, file=sys.stderr)
print('OK')
"@

$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& $VenvPython -c $pyCode
$smokeCode = $LASTEXITCODE
$ErrorActionPreference = $prevEap
if ($smokeCode -ne 0) {
    throw "Worker smoke test failed for $PluginId ($Entry)."
}

Write-Host "Worker smoke test OK: $PluginId -> $Entry"
