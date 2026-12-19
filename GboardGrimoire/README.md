# Gboard Grimoire — modificación visual de la extensión original

Este proyecto modifica la presentación de las vistas de tecla de **Gboard**. No crea otro teclado, no sustituye el controlador de entrada ni reimplementa las acciones de escritura. El único IPA base permitido es `Keyboard.ipa`.

## Diseño aplicado
- Fondo gris carbón (`#292C37`).
- Teclas oscuras (`#373A47`) con borde y sombra.
- Shift violeta (`#8D83F4`).
- Retroceso coral (`#F16F79`).
- Tipografía Volte Rounded Bold, con fallback a la fuente original si el recurso no se encuentra.
- Espacio y retorno conservan su geometría y acciones originales.

## Fuentes y recursos
- `Keyboard.ipa`: única base de Gboard.
- `Grimoire-v1.1.12.ipa`: fuente exclusiva de `VolteRounded-Bold.ttf` y los 44 PNG de `Resources/Icons8-Audit-Candidates/`.
- `Resources/GrimoireResources.tar.gz`: paquete versionado con la fuente, los 44 PNG, manifiesto y avisos de terceros; su SHA-256 es `4f45e2be32da728adc6e2c046736860ad0a6361defa945e295cf89a918e90f9d`.
- `Grafito-UIKit-26fc0a5.ipa`: **excluido por completo**. No se incorpora código, recurso ni dependencia de Grafito.
- Los 44 PNG aparecen en el inventario `ui-icons-audit.json` como Icons8. El inventario no certifica la familia Plumpy ni los derechos de redistribución; se conservan como candidatos auditados y no se etiquetan como Plumpy.
- La fuente tiene family/style `Volte Rounded Bold` y PostScript name `VolteRounded-Bold`; coincide byte por byte con el archivo de Grimoire.
- Revisar `Resources/THIRD_PARTY_NOTICES.md` antes de redistribuir.

## Implementación
`Injected.m` aplica hooks posteriores a las implementaciones originales:
- `GKBSoftKeyView`: `setSoftKeyDef:`, `setIsHighlighted:`, `layoutSublayersOfLayer:`.
- `GKBSoftKeyboardView` y `GKBSoftKeyboardFragmentView`: `layoutSubviews`.

Los hooks conservan las vistas, el hit-testing, los eventos táctiles, los códigos de acción y el cálculo de frames de Gboard. La instalación de métodos se hace por clase para evitar intercambiar directamente métodos heredados de `NSObject`/ `UIView`. Shift y retroceso se detectan mediante el texto de accesibilidad de Gboard; no se asignan códigos numéricos supuestos. Las reconstrucciones en `Reconstructed/` son análisis derivados del ARM64, no fuente original recuperado ni unidades listas para compilar.

## Compilación
Requiere macOS, Xcode Command Line Tools, SDK iOS y Theos:
```sh
export THEOS=/ruta/a/theos
./scripts/build.sh
```
El entorno en que se preparó este trabajo no dispone de Xcode, SDK iOS ni Theos. Por eso no se afirma que el dylib esté compilado o probado.

## Preparar un IPA para firma
En macOS, con el IPA original y el dylib compilado:
```sh
./scripts/package-ipa.sh /ruta/Keyboard.ipa /ruta/GboardGrimoire.dylib ./Gboard-Grimoire-ready-to-sign.ipa
```
El paquete binario versionado `Resources/GrimoireResources.tar.gz` se extrae automáticamente cuando no existe una carpeta de recursos ya preparada. También puede indicarse otro archivo compatible como tercer argumento del script. El paquete se originó únicamente en `Grimoire-v1.1.12.ipa`; el inventario no acredita por sí solo derechos de redistribución. El script modifica el Mach-O original de `Gboard.appex/Gboard` añadiendo `LC_LOAD_DYLIB` con `install_name_tool`, y copia el dylib y los recursos dentro de la extensión. La salida es **sin firma**: al modificar el Mach-O, la firma de Google deja de ser válida. El empaquetador no finge ni elimina certificados para declarar instalable el archivo.

Para instalarlo hacen falta firmas válidas para la app, la extensión y la biblioteca, perfiles que coincidan con bundle IDs y entitlements, y una prueba en un iPhone. El bundle ID original de la extensión es `com.google.keyboard.KeyboardExtension`; no debe suponerse que un perfil personal pueda firmarlo. No se incluyen certificados, perfiles privados ni credenciales.

## Verificación de extracción
Todos los archivos regulares de los dos ZIP fuente se compararon contra sus extracciones por tamaño y SHA-256:

| Fuente | Entradas | Coincidencias | Diferencias |
|---|---:|---:|---:|
| `Keyboard.ipa` | 2.051 | 2.051 | 0 |
| `Grimoire-v1.1.12.ipa` | 266 | 266 | 0 |

Los recursos incluidos proceden de Grimoire. Grafito queda excluido.

## Estado real
- [x] Análisis ARM64 y metadatos Objective-C.
- [x] Módulo visual Objective-C y Makefile Theos.
- [x] Fuente Volte Rounded e inventario auditado de 44 PNG procedentes de Grimoire (familia Plumpy y licencia pendientes de confirmar).
- [x] Empaquetador para macOS con extracción automática del paquete de recursos.
- [x] Cotejo integral de los archivos de Gboard y Grimoire.
- [ ] Compilar con Theos/Xcode.
- [ ] Firmar con perfiles/certificados válidos.
- [ ] Instalar y probar en iPhone: escritura, Shift, retroceso, espacio, retorno, predicción, dictado, idiomas, teclado numérico y cambio de teclado.

No se presenta como final ni instalable un IPA que no haya pasado estas últimas comprobaciones.
