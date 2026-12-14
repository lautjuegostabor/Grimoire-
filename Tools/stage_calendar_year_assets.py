#!/usr/bin/env python3
"""Stage exact Calendar/Year assets. Fail closed on missing vector or font."""
import hashlib
import json
from pathlib import Path
import urllib.request
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parent.parent
source = root / "Resources/CalendarYear"
widget = root / "Modules/HomeWidgets/Widget"
star = source / "Star.svg"
if not star.is_file():
    raise SystemExit("Calendar/Year requires authorized original Plumpy Star.svg; no substitute shipped.")
svg = star.read_bytes()
assert 100 < len(svg) < 100000 and b"<!DOCTYPE" not in svg.upper(), "Invalid SVG"
doc = ET.fromstring(svg)
assert doc.tag.rsplit("}", 1)[-1] == "svg" and any(n.tag.rsplit("}", 1)[-1] == "path" for n in doc.iter()), "Expected original SVG path"
for element in doc.iter():
    assert element.tag.rsplit("}", 1)[-1] not in ("script", "foreignObject", "image")
    for key, value in element.attrib.items():
        assert not key.rsplit("}", 1)[-1].lower().startswith("on")
        assert not (key.rsplit("}", 1)[-1] == "href" and not value.startswith("#"))
font_url = "https://raw.githubusercontent.com/npwitk/Macintosh-Skeletal-Filled/b05579cb9ca055e8b895de22f873f932f78ce9e1/fonts/MacintoshSkeletalFilled.otf"
with urllib.request.urlopen(font_url, timeout=45) as response:
    font = response.read(8_000_001)
assert len(font) < 8_000_001 and font[:4] == b"OTTO", "Invalid heading font"
assert hashlib.sha1(b"blob " + str(len(font)).encode() + b"\0" + font).hexdigest() == "41da9907a70a9b8e2635b4a6041dc324943db736", "Heading font identity mismatch"
(widget / "CalendarYearHeader.otf").write_bytes(font)
catalog = widget / "CalendarYearAssets.xcassets"
imageset = catalog / "CalendarYearStar.imageset"
imageset.mkdir(parents=True, exist_ok=True)
info = {"author": "xcode", "version": 1}
(catalog / "Contents.json").write_text(json.dumps({"info": info}))
(imageset / "Contents.json").write_text(json.dumps({"info": info, "images": [{"filename": "Star.svg", "idiom": "universal"}], "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"}}))
(imageset / "Star.svg").write_bytes(svg)
print("Calendar/Year original vector and pinned heading font staged.")
