# GKBMenuKeyboardView — inventario de métodos ARM64

Clase del menú de idiomas/ajustes. Runtime metadata: 31 métodos de instancia y 2 métodos de clase.

## Reconstruido y publicado

- `allViews` (IMP `0x100273548`): devuelve nueve outlets en el orden settings, one-hand, languages 1–6 y next-keyboard.
- `languageViews` (IMP `0x100273748`): devuelve los seis outlets de idioma en orden.
- `hideUnusedViews` (IMP `0x1002733e8`): recorre `allViews` y oculta cada elemento cuyo `softKeyDef` es nil.
- `resetMenuItem:` (IMP `0x1002738c8`): recorre las subviews directas del argumento; a cada `GKBMenuItemSoftKeyView` le envía `reset`.
- `configureAsFirstColumn:height:`, `configureAsFirstColumn:`, `configureAsSecondColumn:height:`, `configureAsSelectedLanguageInFirstColumn:`, `configureAsSelectedLanguageInSecondColumn:`, `configureFirstSecondColumn:` y `configureLastSecondColumn:` (IMPs `0x100273a84`–`0x10027450c`): recorren subviews directas, filtran `GKBMenuItemSoftKeyView` y delegan a los selectores correspondientes del elemento. Los wrappers están reconstruidos; la geometría detallada permanece dentro de `GKBMenuItemSoftKeyView`.
- `rowCountForLanguageCount:shouldShowOneHandMode:` (IMP `0x100273388`): devuelve el número de filas según la cantidad de idiomas y el modo de una mano.
- `isTwoColumnLayout:shouldShowOneHandMode:` (IMP `0x1002733c0`): selecciona dos columnas para 3 o más idiomas con una mano, o más de 3 idiomas sin el modo de una mano.

## Métodos aún no reconstruidos

- `configureForLanguageCount:shouldShowOneHandMode:width:height:` (IMP `0x1002722ac`): configuración principal de filas/columnas, tamaños y elementos activos.
- `configureForLanguageCount:shouldShowOneHandMode:width:height:` (IMP `0x1002722ac`): construye la selección visible de vistas y sus constraints en función del número de idiomas, modo una mano, ancho y alto. Su reconstrucción completa sigue pendiente.

Queda pendiente `configureForLanguageCount:shouldShowOneHandMode:width:height:` (IMP `0x1002722ac`) y la geometría específica implementada por cada `GKBMenuItemSoftKeyView`. Los outlets restantes tienen getters/setters de almacenamiento para settings, modo una mano, seis idiomas y el teclado siguiente. La capa visual puede cambiar color, tipografía y fondo, pero no reescribe los algoritmos de disposición ni de selección.

## Método adicional reconstruido

- `hideUnusedViews` (IMP `0x1002733e8`): itera `allViews` y establece `hidden = (softKeyDef == nil)`. La implementación de referencia está en `GKBMenuKeyboardView.reconstructed.mm`.
