#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if command -v gmake >/dev/null 2>&1; then
  MAKE_BIN=gmake
elif command -v make >/dev/null 2>&1; then
  MAKE_BIN=make
else
  echo "GNU make (gmake) or make is required" >&2
  exit 1
fi
[[ -n "${THEOS:-}" && -f "$THEOS/makefiles/common.mk" ]] || { echo "Set THEOS to a valid Theos installation" >&2; exit 1; }
cd "$ROOT"
"$MAKE_BIN" clean
"$MAKE_BIN"
ARTIFACT="$ROOT/.theos/obj/iphone/arm64/GboardGrimoire.dylib"
if [[ ! -f "$ARTIFACT" ]]; then
  ARTIFACT="$(find "$ROOT/.theos" -type f -name 'GboardGrimoire.dylib' -print -quit 2>/dev/null || true)"
fi
[[ -n "$ARTIFACT" && -f "$ARTIFACT" ]] || { echo "Theos did not produce GboardGrimoire.dylib." >&2; exit 1; }
printf '%s\n' "$ARTIFACT"
