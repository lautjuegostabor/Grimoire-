# Gboard Grimoire UI — ingeniería inversa y rediseño inicial

Este trabajo modifica la extensión original de Gboard. No crea un teclado alternativo ni reemplaza su lógica de entrada.

## Base funcional

`Keyboard.ipa` es la única base funcional. El ejecutable de la extensión es `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard`.

La extracción completa del IPA fue verificada ruta por ruta y tamaño por tamaño. Ver [KEYBOARD_IPA_EXTRACTION.md](KEYBOARD_IPA_EXTRACTION.md).

## Ingeniería inversa publicada

La carpeta [Reconstructed](Reconstructed/) contiene reconstrucciones en Objective-C/Objective-C++ a partir del binario ARM64 y de los metadatos Objective-C. Cada archivo identifica los IMP y límites de evidencia.

- [GKBSoftKeyboardFragmentView.reconstructed.mm](Reconstructed/GKBSoftKeyboardFragmentView.reconstructed.mm): inicialización, recorrido de líneas y teclas, creación de vistas, resolución de tamaños y redondeo de rectángulos.
- [GKBSoftKeyView.reconstructed.mm](Reconstructed/GKBSoftKeyView.reconstructed.mm): búsqueda del `keyCode` mediante `actionsArray`, sin depender del texto localizado.
- [GKBSoftKeyboardView.reconstructed.mm](Reconstructed/GKBSoftKeyboardView.reconstructed.mm): actualización de definiciones de tecla por identificador.
- [GKBSoftKeyboardViewIndexes.reconstructed.mm](Reconstructed/GKBSoftKeyboardViewIndexes.reconstructed.mm): índices de vistas de tecla y de titulares de listas.
- [GKBSoftKeyboardViewLayout.reconstructed.mm](Reconstructed/GKBSoftKeyboardViewLayout.reconstructed.mm): callback del delegado después del layout.
- [RECONSTRUCTION_STATUS.md](Reconstructed/RECONSTRUCTION_STATUS.md): estado de reconstrucción método por método.

La geometría interna completa de `GKBSoftKeyboardFragmentView.layoutSubviews` y otros métodos de touch/layout sigue en análisis; no se sustituye con una fórmula inventada. El contenido reconstruido no es el fuente original de Google y no debe confundirse con una app ya compilada.

## Recursos visuales

Los recursos para el rediseño se toman exclusivamente de `Grimoire-v1.1.12.ipa`:

- `VolteRounded-Bold.ttf`, localizado y comparado byte por byte con el recurso extraído de Grimoire.
- 44 PNG auditados como candidatos de Icons8; la pertenencia de cada uno a la familia Plumpy debe confirmarse antes de incorporarlos.

Los recursos binarios están extraídos localmente, pero todavía no están incorporados a este directorio de GitHub.

## Capa de modificación visual

- `Injected.m`: primer módulo Objective-C de estilizado de vistas originales.
- `Makefile`: configuración de compilación Theos.

## Estado de compilación e integración

Todavía no se compiló ni validó el código en un dispositivo. Falta cerrar los métodos de geometría y touch, integrar recursos de Grimoire, enganchar la biblioteca al proceso de `Gboard.appex`, firmar el paquete y probar escritura, borrado, Shift, espacio, Return, predicción y cambio de idioma. No se afirma que exista ya un IPA modificado instalable.
