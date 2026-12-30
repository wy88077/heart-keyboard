$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Copy-Item (Join-Path $root "docs\engine.js") (Join-Path $root "ios\Resources\engine.js") -Force
Write-Host "已把 docs/engine.js 同步到 ios/Resources/engine.js"
