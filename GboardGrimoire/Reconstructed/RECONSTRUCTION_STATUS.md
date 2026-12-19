# Estado de reconstrucción de Gboard

Fuente analizada: ARM64 del ejecutable original `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard` y metadatos Objective-C del IPA `Keyboard.ipa`.

## Métodos reconstruidos y publicados

| Clase | Método | Estado / evidencia |
|---|---|---|
| `GKBSoftKeyboardFragmentView` | `initWithStyleDefination:fragmentDefination:styles:` | Reconstruido. Super init, almacena style definition, keyboard definition y styles; llama a `createKeys`. IMP `0x10027e3b8`. |
| `GKBSoftKeyboardFragmentView` | `createKeys` | Reconstruido. Itera `linesArray` y `keysArray`; busca estilo mediante `styleName`; obtiene `viewClass` y llama a `createOneSoftKeyView`. IMP `0x10027ec34`. |
| `GKBSoftKeyboardFragmentView` | `createOneSoftKeyView:style:className:` | Rama `stubType == 0` reconstruida: instancia vista de la clase, la oculta, asigna `keyPos` como restoration identifier/theme tag, desactiva autoresizing y agrega la subview. `stubType` se lee desde el estilo. IMP `0x10027eed8`. |
| `GKBSoftKeyboardFragmentView` | `resolveSize:basedOn:` | Fórmula exacta: `value > 1.0 ? value : value * basis`. IMP `0x10027f024`. |
| `GKBSoftKeyboardFragmentView` | `roundedRect:` | Redondea cada borde (minX/minY/maxX/maxY) por separado. IMP `0x10027f038`. |
| `GKBSoftKeyView` | `keyCodeForPressAction` | Reconstruido: recorre `actionsArray`, toma acción `2`, obtiene primer elemento de `keyDatasArray`, verifica `hasKeyCode` y devuelve `keyCode`; valor por defecto 0. IMP `0x10027b760`. |
| `GKBSoftKeyboardView` | `setSoftKeyDefs:toViewWithId:` | Reconstruido: actualiza una tecla individual o un holder mediante los índices correspondientes y solicita layout. IMP `0x10027f198`. |
| `GKBSoftKeyboardView` | `allSoftKeys` | Reconstruido: índice lazy de `GKBSoftKeyView` por `restorationIdentifier`. IMP `0x10027fb94`. |
| `GKBSoftKeyboardView` | `allSoftKeyListHolders` | Reconstruido: índice lazy de vistas que cumplen el protocolo `GKBSoftkeyListHolder`, por `restorationIdentifier`. IMP `0x10027fd34`. |
| `GKBSoftKeyboardView` | `layoutSubviews` | Reconstruido: super y callback al delegado `softKeyboardViewLayoutDidChange:`. IMP `0x10027f828`. |

## Métodos y comportamientos todavía no cerrados

- `GKBSoftKeyboardFragmentView.layoutSubviews` (IMP `0x10027e4b0`): se confirmó que recorre las líneas y teclas, resuelve estilos, usa `stubType`, `keyPos`, `heightValue`, `leftValue`, `rightValue` y padding; todavía falta traducir la secuencia completa de cálculos de geometría y ramas condicionales a una implementación validada.
- `GKBSoftKeyboardView.getTouchedViewForTouch:` y `nearbyKeysForTouch:`: se inspeccionaron los primeros bloques. Requieren terminar el mapeo del criterio de proximidad y la búsqueda en subviews antes de reemplazar algo.
- Mapeo de valores de `keyCode` a acciones concretas Shift/Delete/Return: todavía debe comprobarse en las definiciones de teclado. No se inventaron números.
- Clases de definiciones, holders y estilos: falta ampliar la reconstrucción de sus propiedades y métodos, incluidos los setters de padding y valores de posición.

## Precauciones

Los archivos `.reconstructed.mm` son reconstrucciones analíticas basadas en el binario, no código original recuperado ni un reemplazo probado para las clases originales. No se han compilado, enlazado, firmado ni instalado. Los hooks visuales de `Injected.m` siguen siendo experimentales y no deben considerarse terminados hasta verificarlos contra todas las variantes de teclado.
