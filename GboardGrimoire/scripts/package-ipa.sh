#!/usr/bin/env bash
set -euo pipefail

# Patches the ORIGINAL Gboard IPA with a previously built arm64/arm64e dylib.
# A valid iOS signing identity and matching provisioning profiles are required
# for installation. This script does not bypass iOS code signing.

usage() {
  echo "Usage: $0 Keyboard.ipa GboardGrimoire.dylib [codesign-identity]" >&2
  echo "Requires macOS: unzip, insert_dylib, codesign, ditto, tar." >&2
  exit 2
}
[[ $# -ge 2 && $# -le 3 ]] || usage
IPA="$1"; DYLIB="$2"; IDENTITY="${3:-}"
for f in "$IPA" "$DYLIB"; do [[ -f "$f" ]] || { echo "Missing file: $f" >&2; exit 1; }; done
for tool in unzip insert_dylib codesign ditto tar; do command -v "$tool" >/dev/null || { echo "Missing tool: $tool" >&2; exit 1; }; done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/gboard-grimoire.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
unzip -q "$IPA" -d "$WORK"

if [[ -d "$ROOT/Resources" ]]; then
  RESOURCE_ROOT="$ROOT/Resources"
elif [[ -f "$ROOT/GboardGrimoire-Resources.tar.gz" ]]; then
  mkdir -p "$WORK/resources"
  tar -xzf "$ROOT/GboardGrimoire-Resources.tar.gz" -C "$WORK/resources"
  RESOURCE_ROOT="$WORK/resources/Resources"
else
  echo "Missing Resources/ or GboardGrimoire-Resources.tar.gz next to this script." >&2
  exit 1
fi

APP="$WORK/Payload/Gboard.app"
APPEX="$APP/PlugIns/Gboard.appex"
EXEC="$APPEX/Gboard"
[[ -d "$APP" && -d "$APPEX" && -f "$EXEC" ]] || { echo "Unexpected Gboard bundle layout in IPA." >&2; exit 1; }

mkdir -p "$APPEX/Frameworks" "$APPEX/Resources/Icons8-Audit-Candidates"
cp "$DYLIB" "$APPEX/Frameworks/GboardGrimoire.dylib"
cp "$RESOURCE_ROOT/VolteRounded-Bold.ttf" "$APPEX/Resources/VolteRounded-Bold.ttf"
cp "$RESOURCE_ROOT"/Icons8-Audit-Candidates/*.png "$APPEX/Resources/Icons8-Audit-Candidates/"
cp "$RESOURCE_ROOT/icons-manifest.json" "$APPEX/Resources/icons-manifest.json"
cp "$RESOURCE_ROOT/THIRD_PARTY_NOTICES.md" "$APPEX/Resources/THIRD_PARTY_NOTICES.md"

# The Mach-O load command invalidates Apple's original signature.
insert_dylib --inplace --all-yes \
  '@executable_path/Frameworks/GboardGrimoire.dylib' "$EXEC"

if [[ -n "$IDENTITY" ]]; then
  # Convenience signing only. Distribution requires matching provisioning
  # profiles and correct entitlements for BOTH the app and keyboard extension.
  codesign --force --deep --sign "$IDENTITY" --timestamp=none "$APP"
else
  echo "No signing identity supplied; the output will be unsigned and not installable." >&2
fi

OUT="$(pwd)/Gboard-Grimoire-modified.ipa"
(cd "$WORK" && ditto -c -k --sequesterRsrc --keepParent Payload "$OUT")
echo "Created: $OUT"
[[ -n "$IDENTITY" ]] || echo "UNSIGNED: install only after signing with a valid iOS identity and matching profiles."
