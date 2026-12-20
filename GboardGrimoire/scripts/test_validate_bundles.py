import io
import plistlib
import unittest
import zipfile

from validate_bundles import validate


class BundleTests(unittest.TestCase):
    host = "Payload/Gboard.app"
    keyboard = host + "/PlugIns/Gboard.appex"

    def setUp(self):
        self.app = {"CFBundleIdentifier": "example.host", "CFBundleExecutable": "Host"}
        self.ext = {
            "CFBundleIdentifier": "example.host.keys",
            "CFBundleExecutable": "Keys",
            "NSExtension": {"NSExtensionPointIdentifier": "com.apple.keyboard-service"},
        }

    def archive(self, additions=None, omit=(), fmt=plistlib.FMT_BINARY):
        files = {
            self.host + "/Info.plist": plistlib.dumps(self.app, fmt=fmt),
            self.keyboard + "/Info.plist": plistlib.dumps(self.ext, fmt=fmt),
            self.host + "/Host": b"host", self.keyboard + "/Keys": b"keyboard",
        }
        files.update(additions or {})
        result = io.BytesIO()
        with zipfile.ZipFile(result, "w") as archive:
            for path, content in files.items():
                if path not in omit:
                    archive.writestr(path, content)
        result.seek(0)
        return result

    def test_binary_and_xml(self):
        for fmt in (plistlib.FMT_BINARY, plistlib.FMT_XML):
            with self.subTest(fmt=fmt):
                validate(self.archive(fmt=fmt))

    def test_missing_identifier(self):
        del self.ext["CFBundleIdentifier"]
        with self.assertRaisesRegex(ValueError, r"Gboard.appex/Info.plist:.*CFBundleIdentifier"):
            validate(self.archive())

    def test_invalid_identifiers(self):
        for value in ("", 7, "wrong.keys", "example.host", "example..host", "$(PRODUCT_BUNDLE_IDENTIFIER)"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                self.ext["CFBundleIdentifier"] = value
                validate(self.archive())

    def test_unreadable_manifest(self):
        with self.assertRaisesRegex(ValueError, "unreadable"):
            validate(self.archive({self.keyboard + "/Info.plist": b"broken"}))

    def test_missing_keyboard_executable(self):
        with self.assertRaisesRegex(ValueError, "Keys: expected one file"):
            validate(self.archive(omit=[self.keyboard + "/Keys"]))

    def test_executable_must_be_local(self):
        self.ext["CFBundleExecutable"] = "../Host"
        with self.assertRaisesRegex(ValueError, "CFBundleExecutable"):
            validate(self.archive())

    def test_keyboard_extension_point(self):
        self.ext["NSExtension"]["NSExtensionPointIdentifier"] = "example.other"
        with self.assertRaisesRegex(ValueError, "keyboard-service"):
            validate(self.archive())

    def test_second_extension_is_checked(self):
        extra = self.host + "/PlugIns/Share.appex"
        with self.assertRaisesRegex(ValueError, r"Share.appex/Info.plist"):
            validate(self.archive({extra + "/Share": b"share"}))

    def test_second_host_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "one host app"):
            validate(self.archive({"Payload/Extra.app/Extra": b"extra"}))
