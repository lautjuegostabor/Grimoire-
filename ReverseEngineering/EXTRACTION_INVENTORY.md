# Inventario de extracción

## Fuentes
- `Keyboard.ipa` — Gboard para iOS.
- `Grimoire-v1.1.12.ipa`.
- `Grafito-UIKit-26fc0a5.ipa`.

## Volumen extraído localmente
- `gboard_re/`: 817 archivos, 200,392,045 bytes. Incluye ejecutables y bundles, recursos, plist, tabla de símbolos, símbolos C++ demangleados, metadatos Objective-C, strings, desensamblado ARM64 y reconstrucción parcial.
- `ipa_work/`: 2,328 archivos, 116,017,183 bytes. Árboles extraídos de Gboard, Grimoire y Grafito, incluyendo extensiones, frameworks, fuentes, imágenes, assets compilados y plist.
- Total: 3,145 archivos, 316,409,228 bytes sin comprimir.

## Hallazgos Gboard
Clases UI localizadas: `GKBSoftKeyView`, `GKBSpaceSoftKeyView`, `GKBSoftKeyboardView`, `GKBKeyboardViewHelper`, `GKBKeyboardViewLayoutHelper`, `GKBKeyboardLayoutManager`, `GKBSoftKeyboardFragmentView`.

Métodos localizados: `parseKeyMappings`, `createOneSoftKeyView`, `initializeWithKeyboardViewDef`.

Se observó `cryptid=0` en los binarios principales inspeccionados; esto no garantiza instalación ni ejecución tras modificaciones.

## Recursos Grimoire
Se extrajo `ui-icons-audit.json`: 44 variantes, correspondientes a 22 iconos en pares black/white, atribuidos por el propio audit a Icons8. El audit lista identificadores y etiquetas, pero no acredita que todos sean Plumpy.

La fuente Volte Rounded Bold fue localizada en los recursos extraídos previamente.

## Límites
Los datos son extracción y análisis estático; no recuperan el código fuente original. Los `Assets.car` son catálogos compilados. No se ha recompilado, firmado, instalado ni probado un IPA modificado.

## Paquete íntegro local
Se generó `clearcontrol-grimoire-teclado-extracted.zip` (116 MB comprimido) en el entorno de trabajo. No se incorporó como blob Git en este commit por superar el límite práctico de transferencia de un único archivo binario a través de la integración. Por eso este commit no debe interpretarse como publicación de los 3,145 archivos extraídos.
