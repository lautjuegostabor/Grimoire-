import os
import plistlib
import shutil
import sys
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

def prepare(source, target):
    with ZipFile(source) as src:
        infos = [n for n in src.namelist() if n.startswith("Payload/") and n.count("/") == 2 and n.endswith(".app/Info.plist")]
        if len(infos) != 1:
            raise ValueError("Falta el paquete principal")
        info = plistlib.loads(src.read(infos[0]))
        if (info.get("CFBundleIdentifier"), info.get("CFBundleShortVersionString"), info.get("CFBundleVersion")) != ("com.google.keyboard", "2.3.19", "2.3.19.444584732"):
            raise ValueError("La compilación recibida difiere de la solicitada")
        prefix = infos[0].removesuffix("Info.plist")
        plugins = [n for n in src.namelist() if n.startswith(prefix + "PlugIns/") and n.endswith(".appex/Info.plist")]
        if not any(plistlib.loads(src.read(n)).get("CFBundleIdentifier") == "com.google.keyboard.KeyboardExtension" for n in plugins):
            raise ValueError("Falta la extensión de teclado")
        with ZipFile("para-analisis.ipa", "w", ZIP_DEFLATED, compresslevel=1) as out:
            for member in src.infolist():
                parts = Path(member.filename).parts
                if not member.filename.startswith(prefix) or member.is_dir() or set(parts) & {"SC_Info","_MASReceipt","iTunesMetadata.plist","embedded.mobileprovision",".."} or member.filename.endswith("/StoreKit/receipt"):
                    continue
                with src.open(member) as inp, out.open(member.filename,"w") as dest:
                    shutil.copyfileobj(inp,dest)
    os.replace("para-analisis.ipa", target)

if __name__ == "__main__":
    prepare(*sys.argv[1:])
