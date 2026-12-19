# GKBSoftKeyboardView — notificación de layout

Método `layoutSubviews`, IMP `0x10027f828`, confirmado por ARM64:

1. Ejecuta `[super layoutSubviews]`.
2. Recupera el delegado mediante el ivar débil `_delegate`.
3. Envía `softKeyboardViewLayoutDidChange:` al delegado, pasando `self`.
4. Libera la referencia temporal del delegado.

No calcula los frames de las teclas. Es una notificación hacia el controlador/propietario del teclado después del layout.
