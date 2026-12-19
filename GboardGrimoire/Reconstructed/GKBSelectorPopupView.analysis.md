# GKBSelectorPopupView — auditoría de métodos ARM64

Runtime metadata: 21 métodos de instancia. Archivo parcial: `GKBSelectorPopupView.reconstructed.mm`.

## Reconstruido con evidencia directa

- `acceptsTouchEvents` (IMP `0x1002a142c`): devuelve YES.
- `estimatedSize` (IMP `0x1002a1434`): devuelve el CGSize almacenado.
- `offset` (IMP `0x1002a1448`): devuelve `(offsetX, 0)`.
- `offsetX` (IMP `0x1002a1468`): calcula `-(firstKeyViewColomn * anchorBounds.origin.x / itemsPerRow)`.
- `nextViewIndex:` (IMP `0x1002a16a4`): convierte el índice a página/columna, aplica el mapeo de columna central y corrige los casos que cruzan el inicio/final de una fila/página.
- `position` (IMP `0x1002a14a4`): devuelve 0.
- `contentHeight` (IMP `0x1002a1714`): getter de `_contentHeight`.
- `maxItemsPerRow` (IMP `0x1002a1724`): getter de `_maxItemsPerRow`.
- `itemLayout` / `setItemLayout:` (IMPs `0x1002a1734` / `0x1002a1744`): getter y almacenamiento copy nonatomic.

## Pendientes

- `initializeWithActionDef:softKeyView:touchPoint:` (IMP `0x1002a03f4`): captura acción, tecla ancla y punto inicial, carga layout y calcula métricas.
- `didMoveToSuperview` (IMP `0x1002a069c`): incorporación del contenido a la jerarquía.
- `loadSelectorItemView` (IMP `0x1002a0760`) y `populateContent` (IMP `0x1002a08a4`): carga del nib y creación/actualización de celdas.
- `layoutSubviews` (IMP `0x1002a0dfc`): calcula el frame y la paginación alrededor de la tecla ancla.
- `handleTouch:` (IMP `0x1002a0ff0`), `selectItemByIndex:` (IMP `0x1002a11e4`), `deselectCurrentItem` (IMP `0x1002a1384`) y `reset` (IMP `0x1002a13c4`): interacción/selección todavía sin una reimplementación completa.
- `resolveLayout` (IMP `0x1002a14ac`): cálculo de layout alrededor del ancla, ancho visible y desplazamiento. Continúa pendiente de reconstrucción completa.

La implementación del popup original permanece dentro de Gboard; la capa de tema no sustituye sus handlers ni la geometría.
