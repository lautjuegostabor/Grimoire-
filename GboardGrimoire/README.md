# Gboard Grimoire UI — reconstrucción e implementación inicial

Este directorio trabaja sobre la extensión original de Gboard. No crea otro teclado ni reemplaza su lógica de entrada.

## Base funcional

`Keyboard.ipa` es la única base funcional del teclado. La extensión a modificar es `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard`.

La extracción completa del IPA está verificada localmente. Consultar [KEYBOARD_IPA_EXTRACTION.md](KEYBOARD_IPA_EXTRACTION.md).

## Ingeniería inversa

La carpeta [Reconstructed](Reconstructed/) contiene una reconstrucción de métodos de `GKBSoftKeyboardFragmentView` a partir del ARM64 y de los metadatos Objective-C:

- [GKBSoftKeyboardFragmentView.reconstructed.mm](Reconstructed/GKBSoftKeyboardFragmentView.reconstructed.mm): implementación reconstruida de inicialización, recorrido de filas y teclas, creación de vistas, resolución de tamaño y redondeo de CGRect.
- [RECONSTRUCTION_STATUS.md](Reconstructed/RECONSTRUCTION_STATUS.md): evidencia por método, IMPs y partes aún no cerradas.

La geometría completa de `layoutSubviews` sigue en análisis. Ese método conserva el cálculo original hasta terminar la reconstrucción; no se ha sustituido por una fórmula inventada.

## Recursos visuales

Los recursos previstos se toman de `Grimoire-v1.1.12.ipa`:

- `VolteRounded-Bold.ttf` fue localizado en `GrimoireWidgetsExtension.appex` y verificado byte por byte contra la extracción local.
- Hay 44 PNG auditados como candidatos de Icons8. No se asegura todavía que todos pertenezcan a la familia Plumpy.

Los archivos binarios de fuente e iconos están extraídos localmente, pero aún no están incorporados en este directorio de GitHub.

## Código de modificación visual

- `Injected.m`: hooks de Objective-C para aplicar la capa visual después de la construcción y el layout original de las teclas.
- `Makefile`: objetivo de compilación Theos.

## Estado real

Hay código de modificación y una reconstrucción parcial basada en el binario. Todavía no se ha compilado, enlazado al ejecutable de la extensión, firmado ni probado en un iPhone. Tampoco se afirma que el código fuente original de Google haya sido recuperado.

El próximo tramo técnico es terminar las ramas de geometría de `layoutSubviews`, revisar los selectores de `GKBSoftKeyView` para distinguir teclas especiales sin depender de textos localizados, e incorporar los recursos de Grimoire al bundle. La lógica original de escritura y acciones de teclas debe permanecer intacta.
