#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="1.14"
BUILD_NUMBER="66"

echo "=== Grimoire $VERSION ($BUILD_NUMBER) ==="
grep -Fq "MARKETING_VERSION: '$VERSION'" project.yml
grep -Fq "CURRENT_PROJECT_VERSION: '$BUILD_NUMBER'" project.yml
test "$(grep -c "CFBundleShortVersionString: '$VERSION'" project.yml)" -eq 3
test "$(grep -c "CFBundleVersion: '$BUILD_NUMBER'" project.yml)" -eq 3

# Keep both CI providers on Xcode 27 or newer. Codemagic pins 27.2 in
# codemagic.yaml; GitHub Actions selects the newest installed 27.x toolchain.
DEVELOPER="$(printenv DEVELOPER_DIR 2>/dev/null || true)"
if [ -z "$DEVELOPER" ] || [ ! -x "$DEVELOPER/usr/bin/xcodebuild" ]; then
  DEVELOPER="$(python3 - <<'PY'
import glob, os, re, subprocess
candidates = []
for app in glob.glob("/Applications/Xcode*.app"):
    developer = app + "/Contents/Developer"
    env = dict(os.environ, DEVELOPER_DIR=developer)
    result = subprocess.run(
        ["xcodebuild", "-version"], env=env, text=True,
        capture_output=True, check=False
    )
    match = re.search(r"Xcode (\d+(?:\.\d+)*)", result.stdout)
    if match and int(match.group(1).split(".")[0]) >= 27:
        version = tuple(int(part) for part in match.group(1).split("."))
        candidates.append((version, developer))
if not candidates:
    raise SystemExit("Xcode 27 or newer is required.")
print(max(candidates)[1])
PY
)"
fi
export DEVELOPER_DIR="$DEVELOPER"
xcodebuild -version
XCODE_VERSION="$(xcodebuild -version | awk '/^Xcode / {print $2; exit}')"
XCODE_MAJOR="$(printf '%s' "$XCODE_VERSION" | cut -d. -f1)"
if [ "$XCODE_MAJOR" -lt 27 ]; then
  echo "Xcode 27 or newer is required, found $XCODE_VERSION" >&2
  exit 1
fi

# Install the same asset-generation tools used by the GitHub build.
command -v brew >/dev/null 2>&1 || { echo "Homebrew is required"; exit 1; }
command -v xcodegen >/dev/null 2>&1 || brew install xcodegen
command -v swiftdraw >/dev/null 2>&1 || brew install swiftdraw
if command -v inkscape >/dev/null 2>&1; then
  export GRIMOIRE_INKSCAPE="$(command -v inkscape)"
elif [ -x /Applications/Inkscape.app/Contents/MacOS/inkscape ]; then
  export GRIMOIRE_INKSCAPE=/Applications/Inkscape.app/Contents/MacOS/inkscape
else
  brew install --cask inkscape
  export GRIMOIRE_INKSCAPE=/Applications/Inkscape.app/Contents/MacOS/inkscape
fi
test -x "$GRIMOIRE_INKSCAPE"

# Recreate generated resources from the pinned, verified sources.
python3 Tools/approved_artwork.py stage
python3 Tools/verify_integration.py
python3 Tools/recovery_gate.py
bash Tools/test_widgets.sh

RUNNER_TEMP="$(printenv RUNNER_TEMP 2>/dev/null || printf '/tmp')"
python3 -m venv "$RUNNER_TEMP/grimoire-symbol-tools"
"$RUNNER_TEMP/grimoire-symbol-tools/bin/python" -m pip install --disable-pip-version-check fonttools
"$RUNNER_TEMP/grimoire-symbol-tools/bin/python" Tools/symbols.py

for image in header-home.jpg header-controls.jpg header-signature.jpg preview-pastel.png preview-negro.png preview-colorido-small.png preview-favorites-green.png preview-colorido-small-green.png; do
  test -s "App/$image"
  sips -g pixelWidth -g pixelHeight "App/$image"
done

# Ensure the pinned Rust library can be built for the iOS device target.
if ! command -v rustup >/dev/null 2>&1; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain stable
fi
export PATH="$HOME/.cargo/bin:$PATH"
rustup default stable
rustup target add aarch64-apple-ios --toolchain stable
bash Tools/build_signing.sh
python3 Tools/stage_calendar_year_assets.py

# Build a temporary compiler interface from verified iOS 27 WidgetKit exports.
rm -rf native-abi
mkdir -p native-abi
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
export SDK
python3 - <<'PY'
import os, pathlib, shutil, re
root = pathlib.Path("native-abi").resolve()
original = pathlib.Path(os.environ["SDK"]) / "System/Library/Frameworks/WidgetKit.framework"
frameworks = root / "frameworks"
framework = frameworks / "WidgetKit.framework"
shutil.copytree(original, framework, symlinks=False)
modules = root / "modules" / "WidgetKit.swiftmodule"
modules.mkdir(parents=True)
src = original / "Modules/WidgetKit.swiftmodule/arm64e-apple-ios.swiftinterface"
if not src.exists():
    src = original / "Modules/WidgetKit.swiftmodule/arm64-apple-ios.swiftinterface"
source = src.read_text()
assert "-module-name WidgetKit" in source
has_native = "disablesControlStateCaching" in source
declaration = chr(10).join([
    "", "@available(iOS 18.0, *)",
    "extension SwiftUI.ControlWidgetConfiguration {",
    "  @_Concurrency.MainActor @preconcurrency public func disablesControlStateCaching() -> some SwiftUI.ControlWidgetConfiguration",
    "}", ""
])
for name in ["arm64e-apple-ios.swiftinterface", "arm64-apple-ios.swiftinterface"]:
    (modules / name).write_text(source if has_native else source + declaration)
    (framework / "Modules/WidgetKit.swiftmodule" / name).write_text(source if has_native else source + declaration)
for path in (framework / "Modules/WidgetKit.swiftmodule").glob("*.swiftmodule"):
    if path.is_file():
        path.unlink()
symbol = "_$s7SwiftUI26ControlWidgetConfigurationP0D3KitE08disablesC12StateCachingQryF"
descriptor = symbol + "QOMQ"
stub = framework / "WidgetKit.tbd"
text = stub.read_text()
assert "/System/Library/Frameworks/WidgetKit.framework/WidgetKit" in text
if symbol not in text:
    text, count = re.subn(r"(symbols:\s*\[)", lambda match: match.group(1) + " '" + symbol + "', '" + descriptor + "', ", text, count=1)
    assert count == 1
assert symbol in text and descriptor in text
stub.write_text(text)
(root / "declaration.txt").write_text(declaration + chr(10) + symbol + chr(10) + descriptor + chr(10))
print("Temporary WidgetKit interface:", framework)
PY

cat > native-abi/probe.swift <<'EOF'
import SwiftUI
import WidgetKit
@MainActor public func probe<C: ControlWidgetConfiguration>(_ configuration: C) -> some ControlWidgetConfiguration {
    configuration.disablesControlStateCaching()
}
EOF

xcrun --sdk iphoneos swiftc -frontend -compile-module-from-interface \
  native-abi/modules/WidgetKit.swiftmodule/arm64-apple-ios.swiftinterface \
  -module-name WidgetKit -target arm64-apple-ios27.0 -sdk "$SDK" \
  -module-cache-path "$PWD/native-abi/ios-module-cache" \
  -o native-abi/modules/WidgetKit.swiftmodule/arm64-apple-ios.swiftmodule \
  2>&1 | tee native-abi/module.log

xcrun --sdk iphoneos swiftc -emit-library -module-name LabNativeProbe \
  -target arm64-apple-ios27.0 -sdk "$SDK" -I "$PWD/native-abi/modules" \
  -F "$PWD/native-abi/frameworks" -module-cache-path "$PWD/native-abi/ios-module-cache" \
  native-abi/probe.swift -o native-abi/probe.dylib \
  2>&1 | tee native-abi/probe.log

nm -u native-abi/probe.dylib | tee native-abi/probe-symbols.txt
grep -F '_$s7SwiftUI26ControlWidgetConfigurationP0D3KitE08disablesC12StateCachingQryF' native-abi/probe-symbols.txt
grep -F '_$s7SwiftUI26ControlWidgetConfigurationP0D3KitE08disablesC12StateCachingQryFQOMQ' native-abi/probe-symbols.txt
otool -L native-abi/probe.dylib | tee native-abi/probe-loads.txt
grep -F '/System/Library/Frameworks/WidgetKit.framework/WidgetKit' native-abi/probe-loads.txt

# Generate the Xcode project and compile an unsigned device IPA.
rm -rf build build-result.xcresult Grimoire.xcodeproj Payload "Grimoire-v$VERSION.ipa"
xcodegen generate
set -o pipefail
xcodebuild -project Grimoire.xcodeproj -scheme Grimoire -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  ARCHS=arm64 CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  SWIFT_ENABLE_EXPLICIT_MODULES=NO \
  "OTHER_SWIFT_FLAGS=-I $PWD/native-abi/modules -F $PWD/native-abi/frameworks" \
  "FRAMEWORK_SEARCH_PATHS=$PWD/native-abi/frameworks" \
  -resultBundlePath build-result.xcresult build 2>&1 | tee build.log

# Verify the installed app, extensions, metadata, artwork, and output version.
app=build/Build/Products/Release-iphoneos/Grimoire.app
ext="$app/PlugIns/GrimoireControlsExtension.appex"
widgets="$app/PlugIns/GrimoireWidgetsExtension.appex"
test -s "$app/Grimoire"
test -s "$app/Assets.car"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName' "$app/Info.plist" | grep -Fx AppIcon
/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$app/Info.plist" | grep -Fx Grimoire
test -s "$widgets/GrimoireWidgetsExtension"
test -s "$widgets/Metadata.appintents/extract.actionsdata"
python3 Modules/HomeWidgets/Tools/check_shortcut_metadata.py "$app" "$widgets" "$ext"
python3 Tools/verify_integration.py --bundle "$app"
test -s "$app/ui-icons-audit.json"
test -s "$widgets/CalendarYearHeader.otf"
test -s "$widgets/CalendarYearCalendar.png"
test -s "$widgets/CalendarYearBack.png"
python3 Tools/approved_artwork.py verify "$app"
test -s "$ext/GrimoireControlsExtension"
nm -u "$ext/GrimoireControlsExtension" > build/native-cache-symbols.txt
grep -F '_$s7SwiftUI26ControlWidgetConfigurationP0D3KitE08disablesC12StateCachingQryF' build/native-cache-symbols.txt
grep -F '_$s7SwiftUI26ControlWidgetConfigurationP0D3KitE08disablesC12StateCachingQryFQOMQ' build/native-cache-symbols.txt
otool -L "$ext/GrimoireControlsExtension" | grep -F '/System/Library/Frameworks/WidgetKit.framework/WidgetKit'
test -z "$(find "$app" -name WidgetKit.framework -o -name probe.dylib)"
for plist in "$app/Info.plist" "$ext/Info.plist" "$widgets/Info.plist"; do
  /usr/libexec/PlistBuddy -c 'Set :MinimumOSVersion 27.2.1' "$plist"
done
test -s "$ext/Assets.car"
xcrun assetutil --info "$ext/Assets.car" > build/control-assets.json
python3 Tools/sye_symbols.py --verify-assets build/control-assets.json
python3 Tools/muted_symbols.py --verify-assets build/control-assets.json
python3 - <<'PY'
import json
catalog = json.load(open("controls.json"))
expected_controls = {
    symbol["asset"]
    for control in catalog
    for symbol in [control.get("on"), control.get("off"), control.get("charging")]
    if symbol
}
assets = {entry.get("Name") for entry in json.load(open("build/control-assets.json"))}
assert len(expected_controls) == 55
theme = json.load(open("theme-assets.json"))
overrides = {symbol["asset"] for symbol in list(theme["overrides"].values()) + theme["additional"]}
expected = expected_controls | {name + "_xl" for name in expected_controls if not name.startswith("cc_glummy_")} | overrides | {name + "_xl" for name in overrides}
assert len(expected) == 147 and expected <= assets, expected - assets
PY
/usr/libexec/PlistBuddy -c 'Print :NSExtension:NSExtensionPointIdentifier' "$ext/Info.plist" | grep -Fx com.apple.widgetkit-extension
for plist in "$app/Info.plist" "$ext/Info.plist" "$widgets/Info.plist"; do
  /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist" | grep -Fx "$VERSION"
  /usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist" | grep -Fx "$BUILD_NUMBER"
done
/usr/libexec/PlistBuddy -c 'Print :BGTaskSchedulerPermittedIdentifiers:0' "$app/Info.plist" | grep -Fx com.grimoire.app.signing
test -s Signing/Native/libgrimoire_signing.a
/usr/libexec/PlistBuddy -c 'Print :NSBonjourServices:0' "$app/Info.plist" | grep -Fx _remotepairing-pairable-host._tcp
python3 - <<'PY'
import json, xml.etree.ElementTree as ET
catalog = json.load(open("controls.json"))
datos = next(item for item in catalog if item["id"] == "datos")
on, off = (ET.parse(datos[key]["file"]).getroot() for key in ("on", "off"))
assert [path.attrib["d"] for path in on.findall("{*}path")] == [path.attrib["d"] for path in off.findall("{*}path")]
assert [path.attrib["fill"] for path in off.findall("{*}path")] == ["#666666", "#FFFFFF"]
assert next(item for item in catalog if item["id"] == "rotacion")["name"] == "Bloquear rotación"
wifi = next(item for item in catalog if item["id"] == "wifi")
assert wifi["on"]["colors"] == ["#202020", "#A6A6A6", "#A6A6A6"]
assert [path.attrib["fill"] for path in ET.parse(wifi["on"]["file"]).getroot().findall("{*}path")] == wifi["on"]["colors"]
PY

nm -g "$app/Grimoire" > build/native-symbols.txt
for symbol in grimoire_signing_setup_pair grimoire_signing_setup_verify grimoire_signing_setup_auth grimoire_signing_setup_code grimoire_signing_refresh grimoire_diagnose_states; do
  grep -q "_$symbol$" build/native-symbols.txt
done
test -s "$app/Metadata.appintents/extract.actionsdata"
test -s "$ext/Metadata.appintents/extract.actionsdata"
mkdir -p Payload
cp -R "$app" Payload/
zip -qry "Grimoire-v$VERSION.ipa" Payload
unzip -t "Grimoire-v$VERSION.ipa"
shasum -a 256 "Grimoire-v$VERSION.ipa"

echo "=== SUCCESS: Grimoire $VERSION ($BUILD_NUMBER) ==="
