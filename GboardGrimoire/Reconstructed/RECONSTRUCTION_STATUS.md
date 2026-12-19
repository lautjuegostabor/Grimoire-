# Estado de reconstrucción de Gboard

Fuente analizada: ARM64 del ejecutable original `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard` y metadatos Objective-C del IPA `Keyboard.ipa`.

## Métodos reconstruidos y publicados

| Clase | Método | Estado / evidencia |
|---|---|---|
| `GKBSoftKeyboardFragmentView` | `initWithStyleDefination:fragmentDefination:styles:` | Reconstruido: inicializa UIView, guarda las tres definiciones y llama a `createKeys`. IMP `0x10027e3b8`. |
| `GKBSoftKeyboardFragmentView` | `createKeys` | Reconstruido: itera `linesArray` y `keysArray`, resuelve estilo por `styleName` y crea las vistas que correspondan. IMP `0x10027ec34`. |
| `GKBSoftKeyboardFragmentView` | `createOneSoftKeyView:style:className:` | Reconstruida la rama `stubType == 0`: instancia la clase indicada, establece identificador/themeTag, desactiva autoresizing y añade la subvista. IMP `0x10027eed8`. |
| `GKBSoftKeyboardFragmentView` | `resolveSize:basedOn:` | Fórmula confirmada: `value > 1.0 ? value : value * basis`. IMP `0x10027f024`. |
| `GKBSoftKeyboardFragmentView` | `roundedRect:` | Redondea los cuatro bordes del rectángulo y reconstruye tamaño desde los bordes redondeados. IMP `0x10027f038`. |
| `GKBSoftKeyView` | `keyCodeForPressAction` | Reconstruido: recorre acciones, busca la acción de press y devuelve el keyCode disponible; valor predeterminado 0. IMP `0x10027b760`. |
| `GKBSoftKeyboardView` | `setSoftKeyDefs:toViewWithId:` | Reconstruido: actualiza definición de tecla individual o holder y solicita layout. IMP `0x10027f198`. |
| `GKBSoftKeyboardView` | `getTouchedViewForTouch:` | Reconstruido: hit-test directo; fallback por descendientes visibles; threshold 10.0; solo reemplaza candidato con distancia estrictamente menor. IMP `0x10027f2d4`. |
| `GKBSoftKeyboardView` | `nearbyKeysForTouch:` | Reconstruido: añade hit directo y prueba offsets X+, X−, Y+, Y− con `0.3 * hitView.bounds.height`. IMP `0x10027f614`. |
| `GKBSoftKeyboardView` | `distanceOfPoint:toRect:` | Reconstruido: separación horizontal o vertical si solo un eje queda fuera; sentinel `2147483647.0` si ambos quedan fuera. Bordes inclusivos. IMP `0x10027fec0`. |
| `GKBSoftKeyboardView` | `addPoint:withinRect:toSet:` | Reconstruido: evita hit-test cuando el punto cae dentro del rectángulo; si queda fuera, agrega solo hits de tipo `GKBSoftKeyView`. IMP `0x10027ffe4`. |
| `GKBSoftKeyboardView` | `allSoftKeys` / `allSoftKeyListHolders` | Reconstruidos los índices lazy por `restorationIdentifier`. IMPs `0x10027fb94` y `0x10027fd34`. |
| `GKBSoftKeyboardView` | `layoutSubviews` | Reconstruido: llama a super y notifica `softKeyboardViewLayoutDidChange:` al delegado. IMP `0x10027f828`. |
| `GKBSoftKeyboardViewWithFixedLayout` | `layoutSubviews` | Reconstruido: aplica keyboardPadding, calcula el área disponible, resuelve left/top/width/height por fragmento, usa `CGRectIntegral` y solo cambia frames cuando difieren. IMP `0x100280308`. |
| `GKBSoftKeyboardViewWithFixedLayout` | `setLayoutName:` / `setNeedsLayout` | Reconstruidos: guarda el nombre y limpia subviews; propaga `setNeedsLayout` a las subviews. IMPs `0x100280154` y `0x100280758`. |
| `GKBSoftKeyboardViewWithFixedLayout` | `createKeyboard` / carga de estilos y fragmentos | Reconstruidos: arma índice de estilos, carga definiciones y crea las vistas de fragmento. IMPs `0x1002807d0`, `0x100280b58`, `0x100280cac`, `0x100280dac`. |
| `GKBSoftKeyboardViewWithFixedLayout` | `resolveSize:` y metadata lookup | Reconstruidos: resolución absoluto/relativo y lookup/cache de archivos de definición. IMPs `0x100280d98`, `0x100280f50`, `0x100281020`, `0x1002810f0`. |

## Pendientes reales

- `GKBSoftKeyboardFragmentView.layoutSubviews` (IMP `0x10027e4b0`): el recorrido por filas/teclas y las ramas principales están identificados, pero falta cerrar con certeza todas las ramas de `stubType`, el cálculo de paddings derivados de `hostViewPadding` y el frame final de cada tecla. No se publicó una fórmula inventada como reemplazo.
- Mapeo de `keyCode`/acciones a roles visuales concretos (Shift, Delete, Return): todavía debe verificarse con definiciones reales del teclado; no se asignaron números supuestos.
- Ampliar la descripción de los tipos de definición/estilo y holders protobuf, en especial los campos de padding y posición.

## Estado de integración

Los archivos `.reconstructed.mm` son reconstrucciones analíticas basadas en el binario, no código original recuperado. No se han compilado, enlazado, firmado ni probado en iPhone. El `Makefile` actual incluye únicamente `Injected.m`; por lo tanto, que el dylib se compile no validaría automáticamente estos archivos de reconstrucción. El workflow de Gboard permanece manual (`workflow_dispatch` únicamente).

El proyecto usa `Keyboard.ipa` como base. `Grimoire-v1.1.12.ipa` es solo fuente de recursos. `Grafito-UIKit-26fc0a5.ipa` queda excluido de esta rama.
