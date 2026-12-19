"""Record observable call sites and dependencies within the keyboard implementation."""
import json
import pathlib
import re
import subprocess
import sys
import tempfile

root, output = map(pathlib.Path, sys.argv[1:])
def select_cache(root):
    candidates = sorted(p for p in root.rglob("dyld_shared_cache_arm64e*")
                        if p.is_file() and "." not in p.name)
    for p in candidates:
        with p.open("rb") as stream:
            if stream.read(16).startswith(b"dyld_v1"):
                return p
    raise FileNotFoundError("No primary arm64e dyld cache in " + str(root))


cache = select_cache(root)
listing = subprocess.check_output(["ipsw", "dyld", "info", "--dylibs", str(cache)], text=True)
(output / "images.txt").write_text(listing)
images = sorted(set(re.findall(r"/(?:System|usr)/[^\s,\x1b]+", listing)))
related = re.compile(r"keyboard|textinput|typing|autocorrect|lexicon|linguistic|UIKitCore", re.I)
language = re.compile(r"/TextInput_([^/.]+)\.")
focus = re.compile(r"keyboard|keyplane|touch|candidate|correct|predict|haptic|feedback|trackpad|delete|insertText|lexicon|autoshift|spatial|keyHit", re.I)
method = re.compile(r"^[+-]\[.+\]:$")
branch = re.compile(r"\b(?:bl|blr|b)\s+(.+)")
status = {}
total = 0
for image in (i for i in images if related.search(i)):
    lang = language.search(image)
    if lang and not lang[1].lower().startswith(("en","es")):
        continue
    name = pathlib.Path(image).name
    with tempfile.TemporaryDirectory() as tmp:
        proc = subprocess.run(["ipsw","dyld","extract",str(cache),image,"-o",tmp], capture_output=True, text=True)
        binary = next((p for p in pathlib.Path(tmp).rglob(name) if p.is_file()), None)
        if not binary or proc.returncode:
            status[image] = {"error": proc.stderr[-400:]}
            continue
        deps = subprocess.check_output(["otool","-L",str(binary)], text=True).splitlines()[1:]
        calls = {}
        active = None
        with subprocess.Popen(["otool","-tvV",str(binary)], stdout=subprocess.PIPE, text=True, errors="replace") as dis:
            for line in dis.stdout:
                s = line.strip()
                if s.endswith(":") and not s.startswith("0"):
                    active = s[:-1] if method.match(s) and focus.search(s) else None
                    if active:
                        calls.setdefault(active,set())
                elif active:
                    site = branch.search(s)
                    if site:
                        calls[active].add(site[1].strip())
        (output / (name + "-methods.json")).write_text(json.dumps({k:sorted(v) for k,v in calls.items()}, indent=2))
        status[image] = {"dependencies":deps, "methods":len(calls), "disassembly_exit":dis.returncode}
        total += len(calls)
        (output / "coverage.json").write_text(json.dumps(status,indent=2))
(output / "coverage.json").write_text(json.dumps(status,indent=2))
if not total:
    sys.exit("No named keyboard methods resolved; inspect inventory and coverage.")
