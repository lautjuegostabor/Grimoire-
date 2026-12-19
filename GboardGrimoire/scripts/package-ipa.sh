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
for tool in unzip ditto install_name_tool otool lipo codesign; do command -v "$tool" >/dev/null || { echo "Missing macOS tool: $tool" >&2; exit 1; }; done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RESOURCE_ROOT="$ROOT/Resources"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/gboard-grimoire.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
if [[ ! -f "$RESOURCE_ROOT/VolteRounded-Bold.ttf" ]]; then
  [[ -n "$RESOURCE_ARCHIVE" && -f "$RESOURCE_ARCHIVE" ]] || {
    echo "Pass the Grimoire resource archive as argument 3." >&2
    exit 1
  }
  mkdir -p "$WORK/resource-unpack"
  tar -xzf "$RESOURCE_ARCHIVE" -C "$WORK/resource-unpack"
  RESOURCE_ROOT="$WORK/resource-unpack/Resources"
fi
[[ -f "$RESOURCE_ROOT/VolteRounded-Bold.ttf" ]] || {
  echo "The resource package does not contain VolteRounded-Bold.ttf." >&2; exit 1;
}

unzip -q "$IPA" -d "$WORK"
APP="$WORK/Payload/Gboard.app"
APPEX="$APP/PlugIns/Gboard.appex"
EXEC="$APPEX/Gboard"
[[ -d "$APP" && -d "$APPEX" && -f "$EXEC" ]] || {
  echo "Unexpected IPA layout; expected Payload/Gboard.app/PlugIns/Gboard.appex/Gboard" >&2
  exit 1
}

# The supplied IPA and injected library must contain a device-compatible slice.
# Fail before modifying the bundle rather than producing an IPA that dyld cannot load.
lipo -verify_arch arm64 "$EXEC" >/dev/null 2>&1 || {
  echo "The Gboard extension executable does not contain an arm64 slice." >&2
  exit 1
}
lipo -verify_arch arm64 "$DYLIB" >/dev/null 2>&1 || {
  echo "GboardGrimoire.dylib does not contain an arm64 slice." >&2
  exit 1
}

LOAD="@executable_path/Frameworks/GboardGrimoire.dylib"
# The dependency recorded in Gboard and the dylib's own install name must match.
if ! otool -D "$DYLIB" | grep -Fq "$LOAD"; then
  echo "The dylib install name does not match $LOAD." >&2
  otool -D "$DYLIB" >&2 || true
  exit 1
fi
if otool -L "$EXEC" | grep -Fq "$LOAD"; then
  echo "The input IPA already loads GboardGrimoire.dylib; refusing duplicate injection." >&2
  exit 1
fi

# Remove the original Mach-O signature before changing load commands. Deleting
# only the bundle's _CodeSignature folders leaves a stale LC_CODE_SIGNATURE
# command in the executable, which still points at the invalidated signature.
if otool -l "$EXEC" | grep -q 'cmd LC_CODE_SIGNATURE'; then
  codesign --remove-signature "$EXEC"
fi
if otool -l "$EXEC" | grep -q 'cmd LC_CODE_SIGNATURE'; then
  echo "The original Mach-O code signature could not be removed." >&2
  exit 1
fi

mkdir -p "$APPEX/Frameworks" "$APPEX/Resources"
cp "$DYLIB" "$APPEX/Frameworks/GboardGrimoire.dylib"
cp "$RESOURCE_ROOT/VolteRounded-Bold.ttf" "$APPEX/Resources/VolteRounded-Bold.ttf"
# The Icons8 files are unverified audit candidates and are not used by the
# runtime theme; do not ship them in the installed keyboard bundle.
if [[ -f "$RESOURCE_ROOT/THIRD_PARTY_NOTICES.md" ]]; then
  cp "$RESOURCE_ROOT/THIRD_PARTY_NOTICES.md" "$APPEX/Resources/THIRD_PARTY_NOTICES.md"
fi

install_name_tool -add_dylib "$LOAD" "$EXEC"
if ! otool -L "$EXEC" | grep -Fq "$LOAD"; then
  echo "The injected load command was not present after install_name_tool." >&2
  exit 1
fi
if otool -l "$EXEC" | grep -q 'cmd LC_CODE_SIGNATURE'; then
  echo "A stale Mach-O code-signature command remains after injection." >&2
  exit 1
fi
if [[ ! -f "$APPEX/Frameworks/GboardGrimoire.dylib" ]]; then
  echo "The injected dylib is missing from the extension Frameworks directory." >&2
  exit 1
fi

# Modifying the executable invalidates Google's app and extension signatures.
# Keep this package unsigned rather than presenting it as ready to install.
rm -rf "$APP/_CodeSignature" "$APPEX/_CodeSignature"
mkdir -p "$(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
(cd "$WORK" && ditto -c -k --sequesterRsrc --keepParent Payload "$OUT")
echo "Created unsigned IPA: $OUT"
echo "Not installable until app, extension and dylib are signed with matching profiles and entitlements."
