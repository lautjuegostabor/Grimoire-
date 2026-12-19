# GKBSoftKeyboardView — reconstrucción de búsqueda táctil

Fuente: ARM64 del ejecutable original `Gboard.appex/Gboard` y metadatos Objective-C.

## `getTouchedViewForTouch:` — IMP `0x10027f2d4`

Secuencia reconstruida a partir del método y del invoke del bloque:

1. Llama a `layoutIfNeeded`.
2. Obtiene el punto del `UITouch` en coordenadas de la vista de teclado mediante `locationInView:`.
3. Ejecuta `hitTest:withEvent:` con evento nulo.
4. Si el resultado es `GKBSoftKeyView` o subclase, lo devuelve inmediatamente.
5. En caso contrario recorre descendientes mediante `gkb_recursivelyRunBlockForVisibleSubViews:`.
6. El bloque acepta únicamente candidatos `GKBSoftKeyView`, convierte `candidate.bounds` al sistema de coordenadas del teclado y llama a `distanceOfPoint:toRect:`.
7. El mejor valor inicial es **10.0**. Solo reemplaza el candidato cuando la distancia nueva es estrictamente menor que el valor guardado. En empate conserva el primer candidato visitado. Si no hay candidato por debajo de 10.0 devuelve nil.

No hay un chequeo adicional `candidate.hidden` dentro del bloque reconstruido; la visibilidad pertenece al método de recorrido llamado por Gboard.

## `nearbyKeysForTouch:` — IMP `0x10027f614`

Secuencia confirmada:

1. Llama a `layoutIfNeeded`, crea un `NSMutableSet`, obtiene el punto del touch en coordenadas del teclado y ejecuta el hit-test central.
2. Si el resultado central es `GKBSoftKeyView`, agrega esa vista al set.
3. Toma `hitView.bounds`, calcula un desplazamiento equivalente a **0.3 × bounds.height** y convierte ese rectángulo a coordenadas de la vista de teclado.
4. Llama a `addPoint:withinRect:toSet:` con cuatro puntos en este orden: `(x + offset, y)`, `(x - offset, y)`, `(x, y + offset)`, `(x, y - offset)`.
5. Devuelve el set.

El método no recorre `allSoftKeys`, ni filtra explícitamente teclas ocultas, ni usa `contentBounds` o `hostView` en esta rutina. El literal de la carga es float32 0.3, promovido a double por la operación.

## `distanceOfPoint:toRect:` — IMP `0x10027fec0`

- Obtiene `minX`, `maxX`, `minY` y `maxY`.
- Las comprobaciones de inclusión son inclusivas en los bordes.
- Si el punto está dentro del rectángulo devuelve 0.
- Si está fuera solo en X, devuelve la separación horizontal al borde más cercano.
- Si está fuera solo en Y, devuelve la separación vertical al borde más cercano.
- Si X e Y están fuera simultáneamente, devuelve el sentinel **2147483647.0** (bit pattern ARM64 `0x41dfffffffc00000`), no una distancia diagonal.

## `addPoint:withinRect:toSet:` — IMP `0x10027ffe4`

- Si `CGRectContainsPoint(rect, point)` es verdadero, retorna sin hacer hit-test.
- Si el punto está fuera, llama a `hitTest:withEvent:` con evento nulo.
- Solo agrega el resultado cuando es `GKBSoftKeyView` o subclase.

## Implicación para el rediseño

Estas rutinas forman parte del comportamiento de entrada táctil. La capa visual debe conservarlas intactas: no alterar el threshold 10.0, el orden de puntos vecinos, el sentinel de distancia ni la jerarquía de hit-testing.
