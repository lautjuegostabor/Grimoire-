# GKBSelectorPopupView — auditoría de métodos ARM64

Runtime metadata: 21 métodos de instancia. Archivo de referencia: `GKBSelectorPopupView.reconstructed.mm`.

## Reconstruido con evidencia directa

- `initializeWithActionDef:softKeyView:touchPoint:` (IMP `0x1002a03f4`): retiene acción/ancla y punto inicial, lee `keyDatasArray`, calcula `numberOfRows = ceil(itemCount / maxItemsPerRow)`, `itemsPerRow = ceil(itemCount / numberOfRows)`, captura bounds/contentBounds del ancla y calcula estimatedSize como ancho del ancla por itemsPerRow y contentHeight por numberOfRows. Ejecuta `resolveLayout`, prepara feedback háptico y devuelve keyDatasArray[0] cuando existe.
- `didMoveToSuperview` (IMP `0x1002a069c`): llama a super; si tiene superview, llama a `populateContent` y selecciona el índice inicial `(numberOfRows - 1) * itemsPerRow + firstKeyViewColomn`.
- `loadSelectorItemView` (IMP `0x1002a0760`): crea y cachea UINib con `itemLayout` y `[NSBundle gkb_keyboardBundle]`, instancia con owner=self y devuelve el último objeto raíz; activa autoresizing mask translation, mask 0 e interacción deshabilitada.
- `layoutSubviews` (IMP `0x1002a0dfc`): llama a super; si hay items divide `estimatedSize.width` por `itemsPerRow`, toma `contentHeight` como alto de fila y distribuye subviews en orden row-major; cada celda recibe frame y `setNeedsDisplay`.
- `deselectCurrentItem` (IMP `0x1002a1384`): desmarca el elemento seleccionado y limpia `_selectedItem`.
- `reset` (IMP `0x1002a13c4`): deselect, fija `_itemCount = 0` y elimina todas las subviews.
- `acceptsTouchEvents` (IMP `0x1002a142c`): devuelve YES.
- `estimatedSize` (IMP `0x1002a1434`): devuelve el CGSize almacenado.
- `offset` (IMP `0x1002a1448`): devuelve `(offsetX, 0)`.
- `offsetX` (IMP `0x1002a1468`): calcula `-(firstKeyViewColomn * estimatedSize.width / itemsPerRow)`.
- `layoutSubviews` (IMP `0x1002a0dfc`): distribuye las subviews en una grilla row-major con celda de ancho `estimatedSize.width / itemsPerRow` y alto `contentHeight`.
- `deselectCurrentItem` (IMP `0x1002a1384`) y `reset` (IMP `0x1002a13c4`): quita highlight, limpia selección/contador y elimina subviews.
- `position` (IMP `0x1002a14a4`): devuelve 0.
- `nextViewIndex:` (IMP `0x1002a16a4`): convierte el índice a página/columna, aplica el mapeo de columna central y corrige los casos que cruzan el inicio/final de una fila/página.
- `contentHeight` (IMP `0x1002a1714`): getter de `_contentHeight`.
- `maxItemsPerRow` (IMP `0x1002a1724`): getter de `_maxItemsPerRow`.
- `itemLayout` / `setItemLayout:` (IMPs `0x1002a1734` / `0x1002a1744`): getter y almacenamiento nonatomic-copy.

## Pendientes

- `populateContent` (IMP `0x1002a08a4`): instancia la cantidad de celdas y mapea keyData, popupLabels e imágenes/icons hacia cada elemento. El flujo de arrays/estados tiene varias ramas; todavía no se publica un reemplazo completo.
- `handleTouch:` (IMP `0x1002a0ff0`): decide si el touch queda dentro del área activa, deselecciona al salir y convierte la posición a coordenadas del popup.
- `selectItemByIndex:` (IMP `0x1002a11e4`): resuelve item por índice, cambia highlight y devuelve keyData. Requiere terminar el análisis de ramas para selección y límites.
- `resolveLayout` (IMP `0x1002a14ac`): calcula el frame/origen del popup a partir del ancla convertida a la window, el espacio horizontal visible y el número de elementos por fila. El código contiene ramas de borde y cálculo de firstKeyViewColomn que siguen pendientes de mapear por completo.
- `.cxx_destruct` es generado por ARC/runtime; no se añade como método fuente manual.

La implementación original del popup permanece dentro de Gboard; esta reconstrucción de referencia no sustituye handlers ni debe inyectarse como reemplazo hasta compilar y probarse.
