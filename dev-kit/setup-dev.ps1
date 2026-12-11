# Isolated dev environment for ONE plugin (no system Python required).
#
# The dev-kit folder is never modified: uv, Python and the virtual environment
# are created in the plugin folder, which sits next to dev-kit/.
#
# Usage (from the plugin folder):
#   cd my_plugin
#   ..\dev-kit\setup-dev.ps1
# Or: .\dev-kit\setup-dev.ps1 -Plugin .\my_plugin
#
# Creates in the plugin folder: tools/ (uv), .python/, .uv-cache/, .venv/.
# The SDK stays in dev-kit/neurorehab_plugin/: .venv points to it (a .pth file),
# nothing is copied or built inside dev-kit/.

param(
    [string]$Plugin = "",
    [string]$PythonVersion = "3.11.7"
)

$ErrorActionPreference = "Stop"
$KitRoot = $PSScriptRoot
. (Join-Path $KitRoot "kit-common.ps1")
$PluginRoot = Resolve-PluginRoot -Plugin $Plugin -KitRoot $KitRoot

$SdkPath = Join-Path $KitRoot "neurorehab_plugin"
if (-not (Test-Path (Join-Path $SdkPath "__init__.py"))) {
    throw "SDK not found: $SdkPath (the dev-kit folder is incomplete: download it again)."
}

function Get-UvExecutable {
    $toolsDir = Join-Path $PluginRoot "tools"
    $uvExe = Join-Path $toolsDir "uv.exe"
    if (Test-Path $uvExe) {
        return $uvExe
    }

    New-Item -ItemType Directory -Force -Path $toolsDir | Out-Null
    $zipPath = Join-Path $toolsDir "uv.zip"
    $uvVersion = "0.6.14"
    $uvUrl = "https://github.com/astral-sh/uv/releases/download/$uvVersion/uv-x86_64-pc-windows-msvc.zip"

    Write-Host "Downloading uv ($uvVersion)..."
    Invoke-WebRequest -Uri $uvUrl -OutFile $zipPath -UseBasicParsing
    Expand-Archive -Path $zipPath -DestinationPath $toolsDir -Force
    Remove-Item $zipPath -Force

    if (-not (Test-Path $uvExe)) {
        throw "uv.exe not found after extraction in $toolsDir"
    }
    return $uvExe
}

$uv = Get-UvExecutable
$venvDir = Join-Path $PluginRoot ".venv"
$venvPython = Join-Path $venvDir "Scripts\python.exe"

$env:UV_PYTHON_INSTALL_DIR = Join-Path $PluginRoot ".python"
$env:UV_CACHE_DIR = Join-Path $PluginRoot ".uv-cache"

Write-Host "Plugin folder: $PluginRoot"
Write-Host "Installing Python $PythonVersion in .python/ ..."
# uv writes progress to stderr; exit code is the authority.
$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
try {
    & $uv python install $PythonVersion
    if ($LASTEXITCODE -ne 0) {
        throw "uv python install failed with exit $LASTEXITCODE"
    }

    if (-not (Test-Path $venvPython)) {
        Write-Host "Creating .venv/ with this Python..."
        & $uv venv $venvDir --python $PythonVersion
        if ($LASTEXITCODE -ne 0) {
            throw "uv venv failed with exit $LASTEXITCODE"
        }
    } else {
        Write-Host ".venv/ already exists."
    }

    # Make the SDK importable without installing it into dev-kit/, and send
    # bytecode caches to <plugin>/.pycache so nothing is written in dev-kit/.
    # Single quotes only: Windows PowerShell strips double quotes from native args.
    $linkCode = @'
import pathlib, sys, sysconfig
kit, plugin = sys.argv[1], sys.argv[2]
cache = str(pathlib.Path(plugin) / '.pycache')
pth = pathlib.Path(sysconfig.get_paths()['purelib']) / 'neurorehab_dev_kit.pth'
pth.write_text(
    kit + '\n'
    + f'import sys; sys.pycache_prefix = sys.pycache_prefix or {cache!r}\n',
    encoding='utf-8',
)
'@
    & $venvPython -c $linkCode $KitRoot $PluginRoot
    if ($LASTEXITCODE -ne 0) {
        throw "Could not link the SDK into .venv/"
    }
    Write-Host "SDK linked from $SdkPath"

    foreach ($name in @("requirements.txt", "requirements-dev.txt")) {
        $path = Join-Path $PluginRoot $name
        if (Test-HasRequirements $path) {
            Write-Host "Installing $name in .venv/ ..."
            & $uv pip install --python $venvPython -r $path
            if ($LASTEXITCODE -ne 0) {
                throw "uv pip install -r $name failed with exit $LASTEXITCODE"
            }
        }
    }
} finally {
    $ErrorActionPreference = $prevEap
}

Write-Host ""
Write-Host "Ready."
Write-Host "  Python: $venvPython"
Write-Host "  Activate: .\.venv\Scripts\Activate.ps1   (from the plugin folder)"
Write-Host "  Worker smoke test: ..\dev-kit\smoke-worker.ps1"
Write-Host "  Publish: ..\dev-kit\prepare-publish.ps1"
Write-Host "  Guide: ..\dev-kit\GUIDE.md"
