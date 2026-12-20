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

- `Grafito-UIKit-26fc0a5.ipa`: **excluido por completo**. No se incorpora código, recurso ni dependencia de Grafito.
- Los 44 PNG aparecen en el inventario `ui-icons-audit.json` como Icons8. El inventario no certifica la familia Plumpy ni los derechos de redistribución; se conservan como candidatos auditados y no se etiquetan como Plumpy.
- La fuente tiene family/style `Volte Rounded Bold` y PostScript name `VolteRounded-Bold`; coincide byte por byte con el archivo de Grimoire.
- Revisar `Resources/THIRD_PARTY_NOTICES.md` antes de redistribuir.

El helper de distribución de Gboard (`GKBKeyboardViewLayoutHelper`) gestiona el modo de una mano y orientación; sus setters y transiciones ahora disparan un repintado posterior de header/body/promo/keyboard holder. Sus constraints y geometría originales no se reemplazan.\n\n## Implementación
`Injected.m` aplica hooks posteriores a las implementaciones originales:
- `GKBSoftKeyView`: `setSoftKeyDef:`, `setIsHighlighted:`, `layoutSublayersOfLayer:`.
- `GKBSoftKeyboardView` y `GKBSoftKeyboardFragmentView`: `layoutSubviews`.

Los hooks llaman primero a las implementaciones originales y después aplican estilos. Para las teclas, el relieve y el fondo se aplican al contenido cargado dentro de `hostView.subviews.firstObject`, no solamente al wrapper lógico. La preservación del hit-testing, eventos y acciones está planteada en el diseño, pero sigue pendiente validarla en dispositivo; no hay prueba funcional todavía. La instalación de métodos se hace por clase para evitar intercambiar directamente métodos heredados de `NSObject`/ `UIView`. Shift y retroceso se detectan por el identificador de la tecla. Si está vacío o falta, se consulta el texto accesible. Las reconstrucciones en `Reconstructed/` son análisis derivados del ARM64, no fuente original recuperado ni unidades listas para compilar.

## Compilación
Requiere macOS, Xcode Command Line Tools, SDK iOS y Theos:
```sh
export THEOS=/ruta/a/theos
./scripts/build.sh
```
El entorno en que se preparó este trabajo no dispone de Xcode, SDK iOS ni Theos. Por eso no se afirma que el dylib esté compilado o probado.

## Preparar un IPA para firma
El script requiere una implementación de `install_name_tool` que admita `-add_dylib`. La utilidad estándar de Apple no ofrece esa opción. El script comprueba la capacidad antes de modificar archivos. Con una herramienta compatible, el archivo de entrada y la biblioteca compilada, la invocación es
```sh
./scripts/package-ipa.sh /ruta/Keyboard.ipa /ruta/GboardGrimoire.dylib /ruta/GboardGrimoire-Resources.tar.gz ./Gboard-Grimoire-ready-to-sign.ipa
```
El script valida los manifiestos de la app y sus extensiones al leer el archivo y antes de publicar la salida. Un error identifica el componente y la clave afectados. Estas pruebas cubren los metadatos del paquete. La firma y el funcionamiento del teclado requieren verificación aparte.

El paquete de recursos se genera a partir de `Grimoire-v1.1.12.ipa` y se pasa como tercer argumento del script (`GboardGrimoire-Resources.tar.gz`). Los recursos binarios no están versionados en esta rama; el manifiesto y los avisos de terceros describen su procedencia. El inventario no acredita por sí solo derechos de redistribución. El script modifica el Mach-O original de `Gboard.appex/Gboard` añadiendo `LC_LOAD_DYLIB` con `install_name_tool`, y copia el dylib y los recursos dentro de la extensión. La salida es **sin firma**: al modificar el Mach-O, la firma de Google deja de ser válida. El empaquetador no finge ni elimina certificados para declarar instalable el archivo.

Para instalarlo hacen falta firmas válidas para la app, la extensión y la biblioteca, perfiles que coincidan con bundle IDs y entitlements, y una prueba en un iPhone. El bundle ID original de la extensión es `com.google.keyboard.KeyboardExtension`; no debe suponerse que un perfil personal pueda firmarlo. No se incluyen certificados, perfiles privados ni credenciales.

## Verificación de extracción
Todos los archivos regulares de los dos ZIP fuente se compararon contra sus extracciones por tamaño y SHA-256:

| Fuente | Entradas | Coincidencias | Diferencias |
|---|---:|---:|---:|
| `Keyboard.ipa` | 2.051 | 2.051 | 0 |
| `Grimoire-v1.1.12.ipa` | 266 | 266 | 0 |

Los recursos incluidos proceden de Grimoire. Grafito queda excluido.

## Estado real

La revisión técnica de cobertura y pendientes está en [FINAL_AUDIT.md](FINAL_AUDIT.md) y [Reconstructed/RECONSTRUCTION_STATUS.md](Reconstructed/RECONSTRUCTION_STATUS.md).
- [x] Análisis ARM64 y metadatos Objective-C.
- [x] Módulo visual Objective-C y Makefile Theos.
- [x] Fuente Volte Rounded e inventario de 44 PNG candidatos de Icons8 procedentes de Grimoire.
- [ ] Confirmar que los PNG sean de la familia Plumpy y su licencia de redistribución.
- [ ] Mapear e integrar los iconos seleccionados en las teclas que correspondan; hoy el hook solo recolorea imágenes template ya existentes.
- [x] Empaquetador para macOS que acepta el paquete de recursos como tercer argumento.
- [x] Cotejo integral de los archivos de Gboard y Grimoire.
- [ ] Compilar con Theos/Xcode.
- [ ] Firmar con perfiles/certificados válidos.
- [ ] Instalar y probar en iPhone: escritura, Shift, retroceso, espacio, retorno, predicción, dictado, idiomas, teclado numérico y cambio de teclado.

No se presenta como final ni instalable un IPA que no haya pasado estas últimas comprobaciones.
