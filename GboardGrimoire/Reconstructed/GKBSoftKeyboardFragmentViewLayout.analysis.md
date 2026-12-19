# GKBSoftKeyboardFragmentView.layoutSubviews — reconstrucción ARM64

Método: IMP `0x10027e4b0` del ejecutable `Gboard.appex/Gboard`.

## Secuencia reconstruida

1. Ejecuta `[super layoutSubviews]` y retorna si el fragmento está oculto.
2. Lee `bounds.size.width` y `bounds.size.height`, y obtiene `linesArray` del fragment definition.
3. Recorre cada línea. Cada línea reinicia el acumulador horizontal y la altura de línea; el origen Y se conserva y avanza al finalizar la línea.
4. Para cada key definition, resuelve `styleName` a través de `_styles` y lee `stubType`.
5. **`stubType == 1` (espaciador posterior):** resuelve `widthValue` contra el ancho del teclado. Si existe una tecla visible anterior, aumenta el ancho de su frame en ese valor y aumenta `paddingRight` por el mismo valor. No crea una vista nueva.
6. **`stubType == 2` (espaciador anterior):** no crea una vista. Su `widthValue` se conserva como ancho inicial adicional para la siguiente tecla normal.
7. **`stubType == 0` (tecla normal):** obtiene `keyPos`, busca la vista en `allSoftKeys` y omite las vistas ocultas. Si el estilo anterior era `stubType == 2`, resuelve su ancho y lo usa como `leadingStubWidth`.
8. Resuelve `keyWidth = resolveSize(style.widthValue, keyboardWidth)` y `keyHeight = resolveSize(style.heightValue, keyboardHeight)`. Si `affectLineHeight` es verdadero, esa altura pasa a ser la altura de línea.
9. Usa el origen Y acumulado; si `originY + keyHeight` supera el alto del teclado, limita el origen a `keyboardHeight - keyHeight`.
10. Construye `CGRect(originX, originY, leadingStubWidth + keyWidth, keyHeight)` y llama a `roundedRect:`, que redondea por separado los cuatro bordes.
11. Lee `hostViewPadding`. Los paddings horizontal izquierdo/derecho se resuelven contra `keyWidth`; los verticales contra `keyHeight`. Suma `leadingStubWidth` al padding izquierdo.
12. Establece los cuatro paddings de la vista de tecla y solo actualiza `frame` cuando `CGRectEqualToRect` indica que cambió.
13. Avanza el acumulador horizontal por `leadingStubWidth + keyWidth`; al terminar la línea, avanza el origen Y por la altura marcada con `affectLineHeight`.

## Fórmulas

Para cada tecla normal:

- `Wk = resolveSize(widthValue, bounds.width)`
- `Hk = resolveSize(heightValue, bounds.height)`
- `L = resolveSize(hostViewPadding.leftValue, Wk) + leadingStubWidth`
- `R = resolveSize(hostViewPadding.rightValue, Wk)`
- `T = resolveSize(hostViewPadding.topValue, Hk)`
- `B = resolveSize(hostViewPadding.bottomValue, Hk)`
- `frame = roundedRect(x, y, leadingStubWidth + Wk, Hk)`

`resolveSize(value, basis)` mantiene el valor absoluto cuando es mayor que 1.0; de lo contrario lo multiplica por la dimensión base.

## Evidencia de ramas

- La rama de `stubType == 1` llama a `frame`, `setFrame:`, `paddingRight` y `setPaddingRight:` sobre la vista de tecla anterior.
- La rama de `stubType == 2` resuelve el ancho del estilo anterior y lo suma al padding izquierdo y al ancho de la siguiente tecla normal.
- La tecla normal usa `keyPos` y `allSoftKeys`, prueba `isHidden`, lee `widthValue`, `heightValue`, `affectLineHeight` y `hostViewPadding`.
- El frame final se redondea con el helper propio y se compara antes de llamar a `setFrame:`.

## Límites

La implementación fuente ya está en `GKBSoftKeyboardFragmentView.reconstructed.mm`. Es una reconstrucción de la secuencia observada, no código original de Google. No está en el target de Theos, no se ha compilado y no se ha comparado en dispositivo; debe validarse especialmente con layouts que contengan stubs 1 y 2, filas con `affectLineHeight` y teclas ocultas.
