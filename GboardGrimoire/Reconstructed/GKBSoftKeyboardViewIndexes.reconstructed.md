# Índices internos de GKBSoftKeyboardView

Los métodos `allSoftKeys` (IMP `0x10027fb94`) y `allSoftKeyListHolders` (IMP `0x10027fd34`) usan diccionarios lazy almacenados en los ivars `_allSoftKeys` y `_allSoftkeyListHolders`.

- El primer índice recorre recursivamente las subviews y guarda las que son `GKBSoftKeyView` bajo su `restorationIdentifier`, siempre que no esté vacío.
- El segundo recorre las subviews, filtra las que cumplen el protocolo `GKBSoftkeyListHolder` y las indexa con su `restorationIdentifier`.
- Si el diccionario ya contiene elementos, el getter lo devuelve sin reconstruirlo.

El helper de recorrido `gkb_recursivelyRunBlockForAllSubViews:` se invoca desde ambos getters. La reconstrucción presupone que la jerarquía de vistas se mantiene estable una vez poblados los índices; esa política de invalidación debe verificarse antes de sustituir los getters originales.
