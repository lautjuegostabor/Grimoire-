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
"$MAKE_BIN" clean >&2
"$MAKE_BIN" >&2

artifact="$("$MAKE_BIN" -s --no-print-directory print-grimoire-product)"
if [[ ! -s "$artifact" ]]; then
  echo "Missing final build product: $artifact" >&2
  exit 1
fi
printf '%s\n' "$artifact"
