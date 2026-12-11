# Create a new plugin folder NEXT TO this dev-kit folder, from templates/starter/.
# The dev-kit folder itself is never modified.
#
# Usage (from anywhere):
#   .\dev-kit\new-plugin.ps1 -PluginId my_plugin
#   -> creates ..\my_plugin\ (plugin.toml with id = "my_plugin", main.py, ...)

param(
    [Parameter(Mandatory = $true)][string]$PluginId
)

$ErrorActionPreference = "Stop"
$KitRoot = (Resolve-Path -LiteralPath $PSScriptRoot).Path
$Template = Join-Path $KitRoot "templates\starter"

if ($PluginId -cnotmatch '^[a-z][a-z0-9_]{0,63}$') {
    throw "Invalid plugin id: $PluginId. Start with a letter, then lowercase letters, digits and underscores (max 64)."
}
if (-not (Test-Path (Join-Path $Template "plugin.toml"))) {
    throw "Starter template not found: $Template (the dev-kit folder is incomplete: download it again)."
}

$Parent = Split-Path -Parent $KitRoot
$Target = Join-Path $Parent $PluginId
if (Test-Path -LiteralPath $Target) {
    throw "Folder already exists: $Target (choose another plugin id, or keep working in that folder)."
}

New-Item -ItemType Directory -Path $Target | Out-Null
Get-ChildItem -LiteralPath $Template -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $Target $_.Name) -Recurse -Force
}

$tomlPath = Join-Path $Target "plugin.toml"
$toml = [System.IO.File]::ReadAllText($tomlPath)
$regex = New-Object System.Text.RegularExpressions.Regex('(?m)^id\s*=\s*"[^"]*"')
$toml = $regex.Replace($toml, "id = `"$PluginId`"", 1)
[System.IO.File]::WriteAllText($tomlPath, $toml, (New-Object System.Text.UTF8Encoding($false)))

$kitName = Split-Path -Leaf $KitRoot
Write-Host "New plugin folder: $Target"
Write-Host "Next steps:"
Write-Host "  1. cd `"$Target`""
Write-Host "  2. ..\$kitName\setup-dev.ps1"
Write-Host "  3. edit plugin.toml + main.py (only in this folder; never edit $kitName\)"
Write-Host "  4. ..\$kitName\smoke-worker.ps1"
Write-Host "  5. ..\$kitName\prepare-publish.ps1  then Plugins > Import plugin to database... > publish\"
