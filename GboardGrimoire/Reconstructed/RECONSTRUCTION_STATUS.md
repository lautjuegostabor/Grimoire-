# Estado de reconstrucción de Gboard

Fuente analizada: ARM64 del ejecutable original `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard` y metadatos Objective-C del IPA `Keyboard.ipa`.

## Métodos reconstruidos y publicados

| Clase | Método | Estado / evidencia |
|---|---|---|
| `GKBSoftKeyboardFragmentView` | `initWithStyleDefination:fragmentDefination:styles:` | Reconstruido. Super init, almacena style definition, keyboard definition y styles; llama a `createKeys`. IMP `0x10027e3b8`. |
| `GKBSoftKeyboardFragmentView` | `createKeys` | Reconstruido. Itera `linesArray` y `keysArray`; busca estilo mediante `styleName`; obtiene `viewClass` y llama a `createOneSoftKeyView`. IMP `0x10027ec34`. |
| `GKBSoftKeyboardFragmentView` | `createOneSoftKeyView:style:className:` | Rama `stubType == 0` reconstruida: instancia vista de la clase, la oculta, asigna `keyPos` como restoration identifier/theme tag, desactiva autoresizing y agrega la subview. `stubType` se lee desde el estilo. IMP `0x10027eed8`. |
| `GKBSoftKeyboardFragmentView` | `resolveSize:basedOn:` | Fórmula exacta: `value > 1.0 ? value : value * basis`. IMP `0x10027f024`. |
| `GKBSoftKeyboardFragmentView` | `roundedRect:` | Redondea cada borde (`minX/minY/maxX/maxY`) por separado. IMP `0x10027f038`. |
| `GKBSoftKeyView` | `keyCodeForPressAction` | Reconstruido: recorre `actionsArray`, toma acción `2`, obtiene primer elemento de `keyDatasArray`, verifica `hasKeyCode` y devuelve `keyCode`; valor por defecto 0. IMP `0x10027b760`. |
| `GKBSoftKeyboardView` | `setSoftKeyDefs:toViewWithId:` | Reconstruido: actualiza una tecla individual o un holder mediante índices correspondientes y solicita layout. IMP `0x10027f198`. |
| `GKBSoftKeyboardView` | `getTouchedViewForTouch:` | Flujo reconstruido: layout, punto en coordenadas del teclado, hit-test directo y búsqueda recursiva entre subviews visibles si el hit no es una tecla. La selección usa `distanceOfPoint:toRect:`. Falta cerrar el umbral y desempate del bloque. IMP `0x10027f2d4`. |
| `GKBSoftKeyboardView` | `nearbyKeysForTouch:` | Flujo reconstruido: hit-test central, enumera `allSoftKeys`, descarta ocultas, convierte `contentBounds`/geometría y prueba cuatro puntos vecinos para formar un `NSMutableSet`. Falta recuperar el literal exacto del desplazamiento. IMP `0x10027f614`. |
| `GKBSoftKeyboardView` | `allSoftKeys` | Reconstruido: índice lazy de `GKBSoftKeyView` por `restorationIdentifier`. IMP `0x10027fb94`. |
| `GKBSoftKeyboardView` | `allSoftKeyListHolders` | Reconstruido: índice lazy de vistas que cumplen el protocolo `GKBSoftkeyListHolder`, por `restorationIdentifier`. IMP `0x10027fd34`. |
| `GKBSoftKeyboardView` | `distanceOfPoint:toRect:` | Límites del rectángulo y separación de punto/borde reconstruidos a nivel de flujo; pendiente la combinación precisa cuando ambas coordenadas quedan fuera. IMP `0x10027fec0`. |
| `GKBSoftKeyboardView` | `addPoint:withinRect:toSet:` | Reconstruido: comprueba `CGRectContainsPoint`; ejecuta hit-test cuando el punto queda fuera y agrega la vista solo si es `GKBSoftKeyView`. IMP `0x10027ffe4`. |
| `GKBSoftKeyboardView` | `layoutSubviews` | Reconstruido: llama a super y notifica `softKeyboardViewLayoutDidChange:` al delegado. IMP `0x10027f828`. |

## Métodos y comportamientos todavía no cerrados

- `GKBSoftKeyboardFragmentView.layoutSubviews` (IMP `0x10027e4b0`): se confirmó que recorre líneas y teclas, resuelve estilos, usa `stubType`, `keyPos`, `heightValue`, `leftValue`, `rightValue` y padding; falta traducir toda la secuencia de cálculos geométricos y ramas condicionales a una implementación validada.
- En `getTouchedViewForTouch:`, falta resolver el umbral y criterio exacto de desempate del bloque de búsqueda recursiva.
- En `nearbyKeysForTouch:`, falta fijar el valor del literal de desplazamiento y completar la lectura de las ramas geométricas.
- En `distanceOfPoint:toRect:`, falta cerrar la combinación exacta de los gaps cuando X e Y quedan fuera del rectángulo.
- Mapeo de valores `keyCode` a Shift/Delete/Return: debe comprobarse en las definiciones reales de teclado. No se inventaron números.
- Clases de definiciones, holders y estilos: falta ampliar la reconstrucción de sus propiedades y métodos, incluidos setters de padding y valores de posición.

## Precauciones

Los archivos `.reconstructed.mm` son reconstrucciones analíticas basadas en el binario, no código original recuperado ni reemplazos probados. Los archivos `.analysis.md` describen flujos verificados, no código compilable. Nada de esto se ha compilado, enlazado, firmado o instalado. Los hooks de `Injected.m` siguen siendo experimentales y deben validarse en todas las variantes de teclado.
