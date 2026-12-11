# Shared helpers for the dev-kit scripts. Dot-sourced; do not run directly.
#
# Layout rule: the dev-kit folder is never modified. Each plugin is its own
# folder NEXT TO dev-kit/ (same parent folder):
#
#   Documents/
#   ├── dev-kit/      # this kit — read only
#   └── my_plugin/    # your plugin — plugin.toml, main.py, .venv/, publish/

function Test-SameFolder([string]$A, [string]$B) {
    return [string]::Equals($A, $B, [System.StringComparison]::OrdinalIgnoreCase)
}

function Resolve-PluginRoot {
    param(
        [string]$Plugin,
        [Parameter(Mandatory = $true)][string]$KitRoot
    )
    if (-not $Plugin) {
        $Plugin = (Get-Location).Path
    }
    if (-not (Test-Path -LiteralPath $Plugin -PathType Container)) {
        throw "Plugin folder not found: $Plugin"
    }
    $root = (Resolve-Path -LiteralPath $Plugin).Path.TrimEnd('\', '/')
    $kit = (Resolve-Path -LiteralPath $KitRoot).Path.TrimEnd('\', '/')
    $hint = "Run the script from your plugin folder (cd ..\my_plugin ; ..\dev-kit\<script>.ps1) " +
        "or pass -Plugin ..\my_plugin. Create a plugin with ..\dev-kit\new-plugin.ps1 -PluginId my_plugin."
    $sep = [System.IO.Path]::DirectorySeparatorChar
    if ((Test-SameFolder $root $kit) -or
        $root.StartsWith($kit + $sep, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "The dev-kit folder must not be modified: develop the plugin in a folder next to it, not inside it.`n  dev-kit: $kit`n  plugin:  $root`n$hint"
    }
    if (-not (Test-SameFolder (Split-Path -Parent $root) (Split-Path -Parent $kit))) {
        throw "The plugin folder must sit next to the dev-kit folder (same parent folder).`n  dev-kit: $kit`n  plugin:  $root`n$hint"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $root "plugin.toml") -PathType Leaf)) {
        throw "No plugin.toml in $root.`n$hint"
    }
    return $root
}

function Get-PluginTomlValue([string]$PluginRoot, [string]$Key) {
    $toml = Get-Content -LiteralPath (Join-Path $PluginRoot "plugin.toml") -Raw
    if ($toml -match "(?m)^\s*$Key\s*=\s*`"([^`"]+)`"") {
        return $Matches[1]
    }
    return ""
}

function Test-HasRequirements([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $false
    }
    $lines = Get-Content -LiteralPath $Path | Where-Object {
        $line = $_.Trim()
        $line -and -not $line.StartsWith("#")
    }
    return [bool]$lines
}
