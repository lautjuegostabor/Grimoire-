# GKBSoftKeyboardView — métodos adicionales y revisión del inventario

El runtime registra 13 métodos en la clase base. Además de los índices/touch/layout ya documentados, quedan los siguientes comportamientos en el archivo `GKBSoftKeyboardViewAdditionalMethods.reconstructed.mm`:

- `initWithCoder:` (IMP `0x10027f128`): inicialización de coder, desactiva autoresizing-mask translation y establece `UIViewContentModeRedraw`.
- `layoutData` (IMP `0x10027f894`): fuerza layout; produce una entrada por tecla visible, con la definición como clave y el frame calculado en coordenadas del teclado.
- `delegate` / `setDelegate:` (IMPs `0x1002800d0` / `0x1002800f0`): acceso zeroing-weak.

`setSoftKeyDefs:toViewWithId:`, touch lookup, nearby keys, índice de teclas, índice de holders y `layoutSubviews` ya cuentan con archivos de referencia separados.

La clase conserva el comportamiento original en el IPA final. Los archivos adicionales son reconstrucciones de análisis y no forman parte del Makefile.
