#!/usr/bin/env python3
"""One-time migration and fail-closed staging of Grimoire's reference artwork.

The reference IPA is an import source only, never an input to a normal release.
Do not commit the reference IPA, credentials, or unlicensed redistributable art.
"""
import argparse
import hashlib
import json
import pathlib
import plistlib
import re
import shutil
import struct
import subprocess
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
PACK = ROOT / "Resources" / "Approved"
IPA_SHA256 = "67649f4ca883d63c2fe40f9f9681b1a8acfa8ea3b0e2daa5a597552033791a1a"
INVENTORY_SHA256 = "8bc77f6d9f948fa93d36c4dd13378f5e8f1859adf5c99febbf04d187cc6ab045"
LAUNCHER_SHA256 = "0202980da9d7fdc80fbfa23fc49780552e80e2e35209453cc5153d515dcaa502"
LEGACY_CATALOG_SHA256 = "f8b9aa563c7565e16d4a65201c5aeff314d5099b4581551bf038b322d282a2e2"
APP = "Payload/Grimoire.app/"
CTRL = APP + "PlugIns/GrimoireControlsExtension.appex/"
WID = APP + "PlugIns/GrimoireWidgetsExtension.appex/"
NOTIFICATIONS = tuple("GrimoireNotificationIcon" + s + ".png" for s in ("", "@2x", "@3x"))
LEGACY_PLIST = {
    "CFBundleIdentifier": "com.grimoire.app.widgets.legacy-artwork",
    "CFBundleName": "GrimoireLegacyArtwork",
    "CFBundlePackageType": "BNDL",
    "CFBundleVersion": "1",
}
HOST_RE = re.compile(r"(ui-.*|preview-.*|brand-frieren)\.png|header-.*\.jpg|ui-icons-audit\.json|GrimoireIconOriginal\.png")
WIDGET_RE = re.compile(r".*\.(png|ttf)|HelloIconManifest\.json|Assets\.car")
def sha(data):
    return hashlib.sha256(data).hexdigest()

def require(condition, message):
    if not condition:
        raise ValueError(message)

def inventory(entries):
    return {k: sha(v) for k, v in sorted(entries.items())}

def inventory_digest(entries):
    return sha(json.dumps(inventory(entries), sort_keys=True, separators=(",", ":")).encode())

def validate(entries):
    require(len(entries) == 233, "Reference artwork inventory is incomplete")
    require(inventory_digest(entries) == INVENTORY_SHA256, "Artwork differs from the pinned reference. Review intentional changes and update the inventory pin.")
    require(sha(entries["Host/GrimoireIconOriginal.png"]) == LAUNCHER_SHA256, "Wrong Grimoire icon")
    require(sha(entries["Widgets/LegacyArtwork.bundle/Assets.car"]) == LEGACY_CATALOG_SHA256, "Wrong legacy widget catalog")

def read_pack(pack):
    archive = pack.parent / "Grimoire-Approved-Artwork.zip"
    if not pack.exists() and archive.is_file():
        with zipfile.ZipFile(archive) as z:
            names = z.namelist()
            require(len(names) == len(set(names)), "Duplicate artwork entries")
            require(all(not pathlib.PurePosixPath(n).is_absolute() and ".." not in pathlib.PurePosixPath(n).parts and "\\" not in n and not n.endswith("/") for n in names), "Unsafe artwork entry")
            entries = {n: z.read(n) for n in names}
        validate(entries)
        return entries
    require(pack.is_dir(), "Missing Resources/Approved or Grimoire-Approved-Artwork.zip. Import approved resources first.")
    files = [p for p in pack.rglob("*") if p.is_file()]
    require(not any(p.is_symlink() for p in pack.rglob("*")), "Symlinks are not permitted in artwork")
    entries = {p.relative_to(pack).as_posix(): p.read_bytes() for p in files}
    validate(entries)
    return entries

def migrate(ipa, pack):
    require(sha(ipa.read_bytes()) == IPA_SHA256, "Not the pinned reference IPA")
    require(not pack.exists(), "Refusing to overwrite existing reference artwork")
    entries = {}
    with zipfile.ZipFile(ipa) as z:
        require(len(z.namelist()) == len(set(z.namelist())), "Duplicate ZIP members")
        for name in z.namelist():
            for prefix, target, pattern in ((APP, "Host/", HOST_RE), (WID, "Widgets/", WIDGET_RE)):
                if not name.startswith(prefix):
                    continue
                filename = name[len(prefix):]
                if "/" in filename or not pattern.fullmatch(filename) or filename in NOTIFICATIONS:
                    continue
                if target == "Widgets/" and filename == "Assets.car":
                    filename = "LegacyArtwork.bundle/Assets.car"
                entries[target + filename] = z.read(name)
        for filename in NOTIFICATIONS:
            data = z.read(CTRL + filename)
            require(data == z.read(WID + filename), "Extension notification artwork diverges")
            entries["Notifications/" + filename] = data
    validate(entries)
    pack.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=pack.parent) as tmp:
        stage = pathlib.Path(tmp) / "artwork"
        for name, data in entries.items():
            path = stage / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        stage.rename(pack)
    print("Imported", len(entries), "reference resources without modification.")

def notification_artwork(entries):
    """Generate extension notification icons solely from the approved launcher.
    The historical PNGs are retained in the pinned archive as reference only.
    Their dimensions are retained; their artwork is not reused.
    """
    with tempfile.TemporaryDirectory() as tmp:
        source = pathlib.Path(tmp) / "launcher.png"
        source.write_bytes(entries["Host/GrimoireIconOriginal.png"])
        for name in NOTIFICATIONS:
            old = entries["Notifications/" + name]
            require(old[:8] == bytes.fromhex("89504e470d0a1a0a") and old[12:16] == b"IHDR", "Invalid reference notification PNG")
            width, height = struct.unpack(">II", old[16:24])
            require(0 < width <= 1024 and 0 < height <= 1024, "Unexpected notification icon size")
            target = pathlib.Path(tmp) / name.replace("GrimoireNotificationIcon", "GrimoireNotificationIconV2")
            subprocess.run(["sips", "-z", str(height), str(width), str(source), "--out", str(target)], check=True, stdout=subprocess.DEVNULL)
            data = target.read_bytes()
            require(data[:8] == old[:8] and struct.unpack(">II", data[16:24]) == (width, height), "Generated notification icon has unexpected dimensions")
            yield target.name, data

def destinations(entries, root):
    app = root / "App"
    widget = root / "Modules/HomeWidgets/Widget"
    controls = root / "Widget"
    for key, data in entries.items():
        family, name = key.split("/", 1)
        if family == "Host":
            yield app / name, data
        elif family == "Widgets":
            yield widget / name, data
        elif family == "Notifications":
            continue
    for name, data in notification_artwork(entries):
        yield controls / name, data
        yield widget / name, data
    icon = app / "DesignAssets.xcassets" / "AppIcon.appiconset"
    info = {"author": "xcode", "version": 1}
    yield icon.parent / "Contents.json", json.dumps({"info": info}).encode()
    yield icon / "icon.png", entries["Host/GrimoireIconOriginal.png"]
    yield icon / "Contents.json", json.dumps({"info": info, "images": [{"filename": "icon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}]}).encode()
    brand = icon.parent / "BrandMark.imageset"
    yield brand / "mark.png", entries["Host/brand-frieren.png"]
    yield brand / "Contents.json", json.dumps({"info": info, "images": [{"filename": "mark.png", "idiom": "universal"}]}).encode()
    yield widget / "LegacyArtwork.bundle" / "Info.plist", plistlib.dumps(LEGACY_PLIST)

def stage(pack, root):
    entries = read_pack(pack)
    for path, data in destinations(entries, root):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    require(not (root / "App/Assets.car").exists(), "Stale host catalog in source tree")
    require(not (root / "Modules/HomeWidgets/Widget/Assets.car").exists(), "Stale top-level widget catalog in source tree")
    print("Reference artwork staged; no remote downloads or image fallbacks.")

def verify_bundle(pack, app):
    entries = read_pack(pack)
    widget = app / "PlugIns/GrimoireWidgetsExtension.appex"
    controls = app / "PlugIns/GrimoireControlsExtension.appex"
    expected = {}
    for key, data in entries.items():
        family, name = key.split("/", 1)
        if family == "Host":
            expected[app / name] = data
        elif family == "Widgets":
            expected[widget / name] = data
        elif family == "Notifications":
            continue
    for name, data in notification_artwork(entries):
        expected[widget / name] = expected[controls / name] = data
    for path, data in expected.items():
        require(path.is_file() and sha(path.read_bytes()) == sha(data), "Missing or changed artwork: " + str(path))
    host = plistlib.loads((app / "Info.plist").read_bytes())
    require(host["CFBundleIcons"]["CFBundlePrimaryIcon"]["CFBundleIconName"] == "AppIcon", "Wrong host icon reference")
    for extension in (widget, controls):
        metadata = plistlib.loads((extension / "Info.plist").read_bytes())
        require(metadata["CFBundleIcons"]["CFBundlePrimaryIcon"]["CFBundleIconFiles"] == ["GrimoireNotificationIconV2"], "Wrong extension icon reference")
    require((widget / "LegacyArtwork.bundle/Info.plist").is_file(), "Missing legacy artwork bundle metadata")
    # Calendar/Year uses the same independent PNG identities as Hello.
    # The pinned legacy catalogue remains unchanged in LegacyArtwork.bundle.
    for theme in ("White", "Grimoire"):
        for name in ("Star", "Back"):
            filename=f"CalendarYear{theme}{name}.png"
            src=ROOT/"Modules/HomeWidgets/Widget"/filename
            dst=widget/filename
            require(src.is_file() and dst.is_file() and sha(src.read_bytes())==sha(dst.read_bytes()), "Missing or altered Calendar/Year artwork: "+filename)
    require(not (widget/"Assets.car").exists(), "Unexpected root widget catalogue")
    print("Artwork verified in all three bundles; nothing was rewritten.")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pack", type=pathlib.Path, default=PACK)
    parser.add_argument("--root", type=pathlib.Path, default=ROOT)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("migrate").add_argument("ipa", type=pathlib.Path)
    sub.add_parser("stage")
    sub.add_parser("verify").add_argument("app", type=pathlib.Path)
    args = parser.parse_args()
    if args.command == "migrate":
        migrate(args.ipa, args.pack)
    elif args.command == "stage":
        stage(args.pack, args.root)
    else:
        verify_bundle(args.pack, args.app)
if __name__ == "__main__":
    main()
