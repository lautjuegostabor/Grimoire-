# GKBSoftKeyView — semántica de acciones

El método `keyCodeForPressAction` fue reconstruido desde el IMP `0x10027b760`; runtime metadata confirma retorno `int` (`i16@0:8`).

La secuencia observada es: leer `softKeyDef.actionsArray`, recorrer acciones, aceptar aquellas cuyo selector `action` devuelve `2`, tomar `keyDatasArray.firstObject`, verificar `hasKeyCode` y devolver `keyCode`. Si no existe acción/dato aplicable, devuelve `0`.

Esto permite clasificar teclas mediante la acción interna y no mediante textos traducidos. Los números concretos para Shift, Delete y Return todavía deben obtenerse de las definiciones de teclado; no se asignan códigos por suposición.

La reconstrucción cubre este método. No sustituye los métodos originales de creación, reinicialización, actualización, resaltado ni hit-testing de Gboard.
