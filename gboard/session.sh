#!/bin/bash
set -euo pipefail
fallo() { echo; echo "La operación se detuvo. Podés leer el error de arriba y recargar para reintentar."; read -r -t 600 || true; }
trap fallo ERR
umask 077
area=$1
scriptdir=$(dirname "$0")
if [ -f "$area/Gboard-2.3.19.ipa" ]; then exit 0; fi
job=$(mktemp -d "$area/job.XXXXXXXX")
trap 'rm -rf -- "$job"' EXIT
cd "$job"
echo 'Ingresá la cuenta secundaria. Si pide passphrase, elegí una clave temporal y repetila cuando la solicite.'
ipatool auth login
ipatool download --bundle-identifier com.google.keyboard --app-id 1091700242 --external-version-id 848619483 --platform iphone --purchase -o original.ipa
python3 "$scriptdir/prepare.py" original.ipa "$area/Gboard-2.3.19.ipa"
echo 'Listo. Tocá Descargar IPA.'
