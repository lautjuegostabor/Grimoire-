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
for tool in unzip ditto install_name_tool otool lipo python3; do command -v "$tool" >/dev/null || { echo "Missing macOS tool: $tool" >&2; exit 1; }; done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$ROOT/scripts/validate_bundles.py" "$IPA"
TOOL_USAGE="$(install_name_tool 2>&1 || true)"
if [[ "$TOOL_USAGE" != *-add_dylib* ]]; then
  echo "This packaging script requires -add_dylib, which this install_name_tool does not advertise." >&2
  exit 1
fi
RESOURCE_ROOT="$ROOT/Resources"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/gboard-grimoire.XXXXXX")"
STAGING=""
cleanup() {
  rm -rf "$WORK"
  if [[ -n "$STAGING" ]]; then rm -rf "$STAGING"; fi
}
trap cleanup EXIT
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

# Preserve the original executable's embedded signature blob. BariStore (and
# other IPA re-signers) reads its entitlements from LC_CODE_SIGNATURE before
# replacing that signature. install_name_tool drops this load command when it
# adds LC_LOAD_DYLIB, even though the SuperBlob bytes remain in the file.
ORIGINAL_EXEC="$WORK/Gboard-extension-original"
cp "$EXEC" "$ORIGINAL_EXEC"

mkdir -p "$APPEX/Frameworks" "$APPEX/Resources"
cp "$DYLIB" "$APPEX/Frameworks/GboardGrimoire.dylib"
cp "$RESOURCE_ROOT/VolteRounded-Bold.ttf" "$APPEX/Resources/VolteRounded-Bold.ttf"
# The Icons8 files are unverified audit candidates and are not used by the
# runtime theme; do not ship them in the installed keyboard bundle.
if [[ -f "$RESOURCE_ROOT/THIRD_PARTY_NOTICES.md" ]]; then
  cp "$RESOURCE_ROOT/THIRD_PARTY_NOTICES.md" "$APPEX/Resources/THIRD_PARTY_NOTICES.md"
fi

install_name_tool -add_dylib "$LOAD" "$EXEC"
python3 - "$ORIGINAL_EXEC" "$EXEC" <<'PY'
from pathlib import Path
import struct
import sys

original_path, modified_path = map(Path, sys.argv[1:3])
original = original_path.read_bytes()
modified = bytearray(modified_path.read_bytes())

def commands(data):
    if data[:4] == b"\xcf\xfa\xed\xfe":
        endian = "<"
    elif data[:4] == b"\xfe\xed\xfa\xcf":
        endian = ">"
    else:
        raise ValueError("Expected a thin 64-bit arm64 Mach-O executable.")
    ncmds, sizeofcmds = struct.unpack_from(endian + "II", data, 16)
    cursor = 32
    signature = None
    sections = []
    for _ in range(ncmds):
        cmd, size = struct.unpack_from(endian + "II", data, cursor)
        if size < 8 or cursor + size > 32 + sizeofcmds:
            raise ValueError("Malformed Mach-O load command.")
        if cmd == 0x1D:
            if size < 16:
                raise ValueError("Malformed LC_CODE_SIGNATURE.")
            dataoff, datasize = struct.unpack_from(endian + "II", data, cursor + 8)
            signature = (cursor, bytes(data[cursor:cursor + size]), dataoff, datasize)
        if cmd == 0x19:
            nsects = struct.unpack_from(endian + "I", data, cursor + 64)[0]
            for index in range(nsects):
                section = cursor + 72 + index * 80
                section_offset = struct.unpack_from(endian + "I", data, section + 48)[0]
                if section_offset:
                    sections.append(section_offset)
        cursor += size
    return endian, ncmds, sizeofcmds, cursor, signature, sections

oe, _, _, _, old_signature, old_sections = commands(original)
me, ncmds, sizeofcmds, end, new_signature, new_sections = commands(modified)
if old_signature is None:
    raise SystemExit("Original Gboard executable has no embedded signature/entitlements to preserve.")
if new_signature is not None:
    raise SystemExit("The modified executable already has LC_CODE_SIGNATURE; refusing duplicate insertion.")
_, command, dataoff, datasize = old_signature
if not datasize or dataoff + datasize > len(modified):
    raise SystemExit("Original embedded signature range is invalid.")
if original[dataoff:dataoff + datasize] != modified[dataoff:dataoff + datasize]:
    raise SystemExit("install_name_tool changed embedded signature bytes; cannot safely preserve entitlements.")
new_end = end + len(command)
first_section = min(new_sections or old_sections or [len(modified)])
if new_end > first_section or any(modified[end:new_end]):
    raise SystemExit("No safe empty Mach-O header padding remains for LC_CODE_SIGNATURE.")
struct.pack_into(me + "II", modified, 16, ncmds + 1, sizeofcmds + len(command))
modified[end:new_end] = command
modified_path.write_bytes(modified)
_, _, _, _, restored, _ = commands(modified)
if restored is None or modified[restored[2]:restored[2] + restored[3]] != original[dataoff:dataoff + datasize]:
    raise SystemExit("Restored LC_CODE_SIGNATURE did not validate.")
print("Preserved original embedded entitlements for BariStore re-signing.")
PY
if ! otool -L "$EXEC" | grep -Fq "$LOAD"; then
  echo "The injected load command was not present after install_name_tool." >&2
  exit 1
fi
if ! otool -l "$EXEC" | grep -q 'cmd LC_CODE_SIGNATURE'; then
  echo "The original LC_CODE_SIGNATURE was not preserved for IPA re-signing." >&2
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
STAGING="$(mktemp -d "$(dirname "$OUT")/.grimoire-output.XXXXXX")"
(cd "$WORK" && ditto -c -k --norsrc --noextattr --keepParent Payload "$STAGING/output.ipa")
python3 "$ROOT/scripts/validate_bundles.py" "$STAGING/output.ipa"
mv -f "$STAGING/output.ipa" "$OUT"
echo "Created unsigned IPA: $OUT"
echo "Not installable until app, extension and dylib are signed with matching profiles and entitlements."
