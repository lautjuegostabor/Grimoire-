# GKBBasicPopupView — contrato de popup reconstruido

Métodos analizados del ejecutable original:

- `initializeWithActionDef:softKeyView:touchPoint:` (IMP `0x100291bb0`): guarda la vista ancla, obtiene `keyDatasArray[0]`, muestra `popupLabelsArray[0]`, mide el ancho usando `contentBounds` cuando existe (si no, `bounds`) y combina ese ancho con `contentHeight` para conservar `estimatedSize`. El argumento `touchPoint` no participa en esta rutina.
- `handleTouch:` (IMP `0x100291dac`): devuelve el `keyData` almacenado.
- `reset` (IMP `0x100291dbc`): limpia vista ancla, key data y constraint de altura; vacía el texto de la etiqueta.
- `acceptsTouchEvents` (IMP `0x100291e30`): devuelve NO.
- `estimatedSize` (IMP `0x100291e38`): devuelve el CGSize almacenado.
- `offset` (IMP `0x100291e4c`): vector cero.
- `position` (IMP `0x100291e58`): devuelve cero.
- `popupLabel`, `setPopupLabel:` y `contentHeight`: acceso directo a ivars.

El código fuente de referencia está en `GKBBasicPopupView.reconstructed.mm`. `GKBPopupBubbleWrapper`, `GKBSlidePopupView` y `GKBSelectorPopupView` mantienen geometría/forma propias; no se deben convertir en una burbuja UIKit genérica.
