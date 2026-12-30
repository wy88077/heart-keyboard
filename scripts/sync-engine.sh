#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cp "$ROOT/docs/engine.js" "$ROOT/ios/Resources/engine.js"
echo "已把 docs/engine.js 同步到 ios/Resources/engine.js"
