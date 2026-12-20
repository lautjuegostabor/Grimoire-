"""Check the app and its embedded extension metadata inside a keyboard archive."""
import plistlib
import re
import stat
import sys
import zipfile
from collections import Counter


def validate(path):
    with zipfile.ZipFile(path) as archive:
        entries = Counter(archive.namelist())
        app = "Payload/Gboard.app"
        plugins = app + "/PlugIns/"
        extensions = set()
        apps = set()
        for name in entries:
            parts = name.split("/")
            if len(parts) >= 2 and parts[0] == "Payload" and parts[1].endswith(".app"):
                apps.add("/".join(parts[:2]))
            if name.startswith(plugins):
                child = name[len(plugins):].split("/", 1)[0]
                if child.endswith(".appex"):
                    extensions.add(plugins + child)
        if apps != {app}:
            raise ValueError(f"Expected one host app at {app}, found {sorted(apps)}")
        keyboard = plugins + "Gboard.appex"
        if keyboard not in extensions:
            raise ValueError(f"Missing keyboard extension: {keyboard}")

        def regular_file(name):
            if entries[name] != 1:
                raise ValueError(f"{name}: expected one file, found {entries[name]}")
            info = archive.getinfo(name)
            kind = stat.S_IFMT(info.external_attr >> 16)
            if info.is_dir() or kind not in (0, stat.S_IFREG) or not info.file_size:
                raise ValueError(f"{name}: expected a nonempty regular file")

        identifiers = set()
        for bundle in [app, *sorted(extensions)]:
            manifest = bundle + "/Info.plist"
            regular_file(manifest)
            try:
                data = plistlib.loads(archive.read(manifest))
            except Exception as exc:
                raise ValueError(f"{manifest}: unreadable property list") from exc
            if not isinstance(data, dict):
                raise ValueError(f"{manifest}: expected a property list dictionary")
            identifier = data.get("CFBundleIdentifier")
            if not isinstance(identifier, str) or not re.fullmatch(
                r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*", identifier
            ):
                raise ValueError(f"{manifest}: missing or invalid CFBundleIdentifier")
            if identifier in identifiers:
                raise ValueError(f"{manifest}: duplicate CFBundleIdentifier {identifier}")
            identifiers.add(identifier)
            executable = data.get("CFBundleExecutable")
            if (not isinstance(executable, str) or executable in ("", ".", "..")
                    or "/" in executable or "\x00" in executable):
                raise ValueError(f"{manifest}: invalid CFBundleExecutable")
            regular_file(bundle + "/" + executable)
            if bundle == app:
                host_id = identifier
                continue
            if not identifier.startswith(host_id + "."):
                raise ValueError(f"{manifest}: {identifier} must start with {host_id}.")
            extension = data.get("NSExtension")
            point = extension.get("NSExtensionPointIdentifier") if isinstance(extension, dict) else None
            if not isinstance(point, str) or not point.strip():
                raise ValueError(f"{manifest}: missing NSExtensionPointIdentifier")
            if bundle == keyboard and point != "com.apple.keyboard-service":
                raise ValueError(f"{manifest}: expected com.apple.keyboard-service, found {point}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: validate_bundles.py archive.ipa")
    try:
        validate(sys.argv[1])
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        sys.exit(str(error))
