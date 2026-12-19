# GKBSoftKeyboardView — actualización de definiciones de tecla

Reconstrucción del método `setSoftKeyDefs:toViewWithId:`, IMP `0x10027f198`, encoding `v32@0:8@16@24`.

Flujo comprobado en ARM64:

1. Llama a `allSoftKeys`.
2. Busca `viewID` en el diccionario devuelto.
3. Si encuentra una vista individual, toma `firstObject` de `definitions` y envía `setSoftKeyDef:` a esa vista.
4. Si no encuentra una vista individual, llama a `allSoftKeyListHolders`, busca el mismo `viewID` y envía `setSoftKeyDefs:` al holder correspondiente.
5. Finalmente llama a `setNeedsLayout` sobre el teclado.

La reconstrucción deja intacta la ruta de actualización de definiciones de teclas y titulares de listas. No altera el hit-testing ni las acciones táctiles.
