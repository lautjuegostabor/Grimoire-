#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 Keyboard.ipa GboardGrimoire.dylib [GboardGrimoire-Resources.tar.gz] [output.ipa]" >&2
  echo "macOS only. Produces an unsigned IPA; signing/provisioning is a separate step." >&2
  exit 2
}
[[ $# -ge 2 && $# -le 4 ]] || usage
IPA="$1"
DYLIB="$2"
RESOURCE_ARCHIVE="${3:-}"
OUT="${4:-$(pwd)/Gboard-Grimoire-ready-to-sign.ipa}"
for file in "$IPA" "$DYLIB"; do [[ -f "$file" ]] || { echo "Missing input: $file" >&2; exit 1; }; done
for tool in unzip ditto install_name_tool otool; do command -v "$tool" >/dev/null || { echo "Missing macOS tool: $tool" >&2; exit 1; }; done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RESOURCE_ROOT="$ROOT/Resources"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/gboard-grimoire.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
if [[ ! -f "$RESOURCE_ROOT/VolteRounded-Bold.ttf" || ! -f "$RESOURCE_ROOT/icons-manifest.json" ]]; then
  if [[ -z "$RESOURCE_ARCHIVE" ]]; then
    RESOURCE_ARCHIVE="$ROOT/Resources/GrimoireResources.tar.gz"
  fi
  [[ -f "$RESOURCE_ARCHIVE" ]] || {
    echo "Missing audited Grimoire resource archive: $RESOURCE_ARCHIVE" >&2
    exit 1
  }
  mkdir -p "$WORK/resource-unpack"
  tar -xzf "$RESOURCE_ARCHIVE" -C "$WORK/resource-unpack"
  RESOURCE_ROOT="$WORK/resource-unpack/Resources"
fi
[[ -f "$RESOURCE_ROOT/VolteRounded-Bold.ttf" && -f "$RESOURCE_ROOT/icons-manifest.json" ]] || {
  echo "The resource package is incomplete." >&2; exit 1;
}

unzip -q "$IPA" -d "$WORK"
APP="$WORK/Payload/Gboard.app"
APPEX="$APP/PlugIns/Gboard.appex"
EXEC="$APPEX/Gboard"
[[ -d "$APP" && -d "$APPEX" && -f "$EXEC" ]] || {
  echo "Unexpected IPA layout; expected Payload/Gboard.app/PlugIns/Gboard.appex/Gboard" >&2
  exit 1
}

LOAD="@executable_path/Frameworks/GboardGrimoire.dylib"
if otool -L "$EXEC" | grep -Fq "$LOAD"; then
  echo "The input IPA already loads GboardGrimoire.dylib; refusing duplicate injection." >&2
  exit 1
fi
mkdir -p "$APPEX/Frameworks" "$APPEX/Resources/Icons8-Audit-Candidates"
cp "$DYLIB" "$APPEX/Frameworks/GboardGrimoire.dylib"
cp "$RESOURCE_ROOT/VolteRounded-Bold.ttf" "$APPEX/Resources/VolteRounded-Bold.ttf"
cp "$RESOURCE_ROOT"/Icons8-Audit-Candidates/*.png "$APPEX/Resources/Icons8-Audit-Candidates/"
cp "$RESOURCE_ROOT/icons-manifest.json" "$APPEX/Resources/icons-manifest.json"
cp "$RESOURCE_ROOT/THIRD_PARTY_NOTICES.md" "$APPEX/Resources/THIRD_PARTY_NOTICES.md"

install_name_tool -add_dylib "$LOAD" "$EXEC"

# Modifying the executable invalidates Google's code signature. Keep this
# package unsigned rather than presenting it as a ready-to-install IPA.
rm -rf "$APP/_CodeSignature" "$APPEX/_CodeSignature"
mkdir -p "$(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
(cd "$WORK" && ditto -c -k --sequesterRsrc --keepParent Payload "$OUT")
echo "Created unsigned IPA: $OUT"
echo "Not installable until app, extension and dylib are signed with matching profiles and entitlements."
