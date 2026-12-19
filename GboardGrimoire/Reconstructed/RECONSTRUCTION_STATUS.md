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
| `GKBSoftKeyboardView` | `getTouchedViewForTouch:` | Reconstruido a nivel de flujo y bloque: hit-test directo; fallback por descendientes visibles; umbral inicial 10.0; reemplazo solo con distancia estrictamente menor (empates conservan primer candidato). IMP `0x10027f2d4`. |
| `GKBSoftKeyboardView` | `nearbyKeysForTouch:` | Reconstruido: hit-test central; agrega la tecla directa; calcula offset `0.3 * hitView.bounds.height`; prueba X+, X−, Y+, Y− y devuelve un set. No enumera `allSoftKeys` ni filtra hidden en esta rutina. IMP `0x10027f614`. |
| `GKBSoftKeyboardView` | `allSoftKeys` | Reconstruido: índice lazy de `GKBSoftKeyView` por `restorationIdentifier`. IMP `0x10027fb94`. |
| `GKBSoftKeyboardView` | `allSoftKeyListHolders` | Reconstruido: índice lazy de vistas que cumplen el protocolo `GKBSoftkeyListHolder`, por `restorationIdentifier`. IMP `0x10027fd34`. |
| `GKBSoftKeyboardView` | `distanceOfPoint:toRect:` | Reconstruido: gaps por eje cuando solo uno queda fuera; sentinel `2147483647.0` cuando X e Y quedan fuera; bordes inclusivos. IMP `0x10027fec0`. |
| `GKBSoftKeyboardView` | `addPoint:withinRect:toSet:` | Reconstruido: comprueba `CGRectContainsPoint`; ejecuta hit-test cuando el punto queda fuera y agrega la vista solo si es `GKBSoftKeyView`. IMP `0x10027ffe4`. |
| `GKBSoftKeyboardView` | `layoutSubviews` | Reconstruido: llama a super y notifica `softKeyboardViewLayoutDidChange:` al delegado. IMP `0x10027f828`. |

| `GKBSoftKeyboardViewWithFixedLayout` | `layoutSubviews` | Reconstruido a partir del IMP `0x100280308`: aplica keyboardPadding, calcula área disponible, resuelve frame de cada fragmento con left/top/width/height, aplica `CGRectIntegral` y evita setFrame si no cambió. |\n\n## Métodos y comportamientos todavía no cerrados

- `GKBSoftKeyboardFragmentView.layoutSubviews` (IMP `0x10027e4b0`): sigue parcialmente reconstruido. Se confirmó el recorrido y los getters geométricos/paddings, pero todavía falta cerrar todas las ramas relacionadas con `stubType`, paddings heredados y la geometría por tecla.
- En `getTouchedViewForTouch:`, falta resolver el umbral y criterio exacto de desempate del bloque de búsqueda recursiva.
- En `nearbyKeysForTouch:`, falta fijar el valor del literal de desplazamiento y completar la lectura de las ramas geométricas.
- En `distanceOfPoint:toRect:`, falta cerrar la combinación exacta de los gaps cuando X e Y quedan fuera del rectángulo.
- Mapeo de valores `keyCode` a Shift/Delete/Return: debe comprobarse en las definiciones reales de teclado. No se inventaron números.
- Clases de definiciones, holders y estilos: falta ampliar la reconstrucción de sus propiedades y métodos, incluidos setters de padding y valores de posición.

## Precauciones

Los archivos `.reconstructed.mm` son reconstrucciones analíticas basadas en el binario, no código original recuperado ni reemplazos probados. Los archivos `.analysis.md` describen flujos verificados, no código compilable. Nada de esto se ha compilado, enlazado, firmado o instalado. Los hooks de `Injected.m` siguen siendo experimentales y deben validarse en todas las variantes de teclado.
