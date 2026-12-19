# GKBSoftKeyboardView — reconstrucción de búsqueda táctil

Fuente: métodos ARM64 del ejecutable original `Gboard.appex/Gboard`, cruzados con metadatos Objective-C.

## `getTouchedViewForTouch:` — IMP `0x10027f2d4`

Secuencia confirmada:
1. Conserva el objeto `UITouch` y llama a `layoutIfNeeded` en la vista de teclado.
2. Obtiene el punto con `locationInView:` usando la propia vista de teclado como coordenadas.
3. Ejecuta `hitTest:withEvent:` con evento nulo.
4. Si el resultado es `GKBSoftKeyView` (o subclase), lo devuelve directamente.
5. Si el hit inicial no es una tecla, recorre subviews visibles de la vista de teclado mediante `gkb_recursivelyRunBlockForVisibleSubViews:`. El bloque retiene el estado de búsqueda y devuelve una tecla candidata. La rutina usa `distanceOfPoint:toRect:` y mantiene un candidato según el estado capturado.

La rama fallback atiende puntos que no caen exactamente dentro de una tecla pero están próximos a una. El desempate y el límite máximo de proximidad requieren terminar de decodificar la función invoke del bloque; no se fija aquí un valor numérico no validado.

## `nearbyKeysForTouch:` — IMP `0x10027f614`

Secuencia observada:
1. Llama a `layoutIfNeeded`.
2. Crea un `NSMutableSet` para acumular teclas sin duplicados.
3. Convierte el punto del `UITouch` a coordenadas de la vista y hace un `hitTest:withEvent:` central. Si el resultado es `GKBSoftKeyView`, lo agrega al set.
4. Enumera los valores de `allSoftKeys`.
5. Para cada vista de tecla obtiene `softKeyDef` y descarta vistas ocultas.
6. Recupera geometría de la tecla (`bounds`, `contentBounds`, `hostView`) y convierte rectángulos al espacio del teclado mediante `convertRect:toView:`.
7. Deriva cuatro puntos desplazados alrededor del punto táctil y llama cuatro veces a `addPoint:withinRect:toSet:` para hallar teclas vecinas mediante hit-testing. El desplazamiento se carga desde un literal de punto flotante; su valor exacto no se codifica como constante fuente sin comprobar los datos del segmento.
8. Devuelve el set de `GKBSoftKeyView` halladas.

## `addPoint:withinRect:toSet:` — IMP `0x10027ffe4`

- Evalúa `CGRectContainsPoint(rect, point)`.
- Cuando el punto no está dentro del rectángulo, ejecuta `hitTest:withEvent:` en la vista de teclado con evento nulo.
- Si el resultado es `GKBSoftKeyView`, lo agrega al `NSMutableSet`.

La rama confirma que se evita el hit-testing para ese punto cuando cae dentro del rectángulo pasado.

## `distanceOfPoint:toRect:` — IMP `0x10027fec0`

- Obtiene `minX`, `maxX`, `minY` y `maxY` del `CGRect` mediante funciones `CGRectGet*`.
- Compara las coordenadas del punto con los límites del rectángulo.
- Si el punto está dentro, devuelve cero.
- Fuera del rectángulo calcula separación respecto del borde en el eje que queda fuera. La combinación exacta cuando ambas coordenadas están fuera debe mantenerse como pendiente hasta etiquetar todas las ramas.

## Impacto para el rediseño

Estos métodos pertenecen al comportamiento de entrada y tolerancia táctil. El módulo visual no debe reemplazarlos ni alterar sus puntos, rectángulos, thresholds, jerarquía de subviews o valor de retorno. Por eso `Injected.m` modifica solo colores, tipografía y capas después de llamar a las implementaciones originales.
