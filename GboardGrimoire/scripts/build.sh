#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
command -v make >/dev/null || { echo "make is required" >&2; exit 1; }
[[ -n "${THEOS:-}" && -f "$THEOS/makefiles/common.mk" ]] || { echo "Set THEOS to a valid Theos installation" >&2; exit 1; }
cd "$ROOT"
make clean
make
ARTIFACT="$ROOT/.theos/obj/iphone/arm64/GboardGrimoire.dylib"
if [[ ! -f "$ARTIFACT" ]]; then
  ARTIFACT="$(find "$ROOT/.theos" -type f -name 'GboardGrimoire.dylib' -print -quit 2>/dev/null || true)"
fi
[[ -n "$ARTIFACT" && -f "$ARTIFACT" ]] || { echo "Theos did not produce GboardGrimoire.dylib." >&2; exit 1; }
printf '%s\n' "$ARTIFACT"
