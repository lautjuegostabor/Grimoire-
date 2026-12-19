#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
command -v make >/dev/null || { echo "make is required" >&2; exit 1; }
[[ -n "${THEOS:-}" && -f "$THEOS/makefiles/common.mk" ]] || { echo "Set THEOS to a valid Theos installation" >&2; exit 1; }
cd "$ROOT"
make clean
make
ARTIFACT="$(find "$ROOT/.theos" "$ROOT/packages" -type f -name 'GboardGrimoire.dylib' -print 2>/dev/null | head -1 || true)"
[[ -n "$ARTIFACT" ]] || { echo "Build completed but GboardGrimoire.dylib was not found." >&2; exit 1; }
echo "$ARTIFACT"
