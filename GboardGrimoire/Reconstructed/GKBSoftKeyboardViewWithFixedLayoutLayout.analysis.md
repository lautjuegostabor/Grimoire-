# GKBSoftKeyboardViewWithFixedLayout.layoutSubviews — reconstrucción parcial ARM64

Método: IMP `0x100280308` del ejecutable `Gboard.appex/Gboard`.

## Secuencia confirmada (no constituye una implementación completa)

1. Llama a `[super layoutSubviews]` y retorna si la vista está oculta.
2. Obtiene `bounds` y toma sus dimensiones de ancho y alto.
3. Recupera `_styleDefinition.keyboardPadding` y lee los cuatro valores float: `leftValue`, `rightValue`, `topValue` y `bottomValue`.
4. Calcula el área interna disponible restando los márgenes horizontales al ancho y los verticales al alto.
5. Recorre `_fragments`. Para cada definición obtiene `type` y busca la vista asociada en `_allFragmentViews`.
6. Obtiene el objeto `frame` de la definición del fragmento. Desde ese objeto lee `left`, `top`, `width` y `height` como float.
7. Resuelve `left` y `width` contra el ancho disponible; resuelve `top` y `height` contra el alto disponible. La rutina `resolveSize:basedOn:` devuelve el valor sin escalar cuando es mayor que 1.0; de lo contrario lo multiplica por la dimensión base.
8. Suma el padding izquierdo al origen X y el padding superior al origen Y.
9. Construye el rectángulo, aplica `CGRectIntegral` y compara el resultado con el frame actual de la vista.
10. Solo envía `setFrame:` si `CGRectEqualToRect` informa que el frame cambió.

## Fórmulas confirmadas

Sea (W,H) el tamaño de `bounds`, y (L,R,T,B) los paddings de teclado:

- (W_a = W - L - R)
- (H_a = H - T - B)
- (x = L + resolve(left, W_a))
- (y = T + resolve(top, H_a))
- (w = resolve(width, W_a))
- (h = resolve(height, H_a))

La resolución de medidas es la implementada por el método original reconstruido: valor mayor que 1.0 se considera absoluto; cualquier otro valor se escala por la base.

## Límites y precisión

La extracción muestra que el método trabaja con float de 32 bits para los cuatro componentes del frame y luego los promueve a double para resolverlos. El rectángulo final pasa por `CGRectIntegral`; no se debe sustituir por redondeo de cada componente de forma independiente.

**Importante:** este análisis solo cubre una parte de la rutina. La función ARM64 contiene operaciones adicionales de `setFrame:` y actualizaciones de constraints/otros objetos que todavía no están mapeadas a sus parámetros. El archivo `.mm` es un scaffold analítico, no un reemplazo fiel del método. El original se conserva en el IPA base y no se debe swizzlear esta rutina con la versión parcial.

La implementación está publicada como reconstrucción basada en el binario, no como fuente original de Google. No se ha compilado ni probado en dispositivo.
