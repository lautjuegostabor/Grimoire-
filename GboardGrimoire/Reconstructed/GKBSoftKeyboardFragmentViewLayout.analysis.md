# GKBSoftKeyboardFragmentView.layoutSubviews — mapa del flujo ARM64

Método analizado: IMP `0x10027e4b0` del ejecutable `Gboard.appex/Gboard`.

## Flujo que sí queda confirmado

1. Ejecuta `[super layoutSubviews]`.
2. Consulta `isHidden`; si la vista está oculta, salta a la salida.
3. Obtiene `bounds` y `linesArray` de `_keyboardDefinition`.
4. Recorre las líneas mediante fast enumeration y, dentro de cada línea, su `keysArray`.
5. Por cada definición consulta `styleName`, busca el estilo en el diccionario `_styles` con `objectForKey:` y lee `stubType`.
6. Lee `keyPos`, consulta `allSoftKeys` y busca la vista correspondiente por identificador.
7. Consulta valores geométricos de la definición/estilo, incluidos `heightValue`, `leftValue`, `rightValue` y valores adicionales de posición/dimensión. Recupera el `frame` actual de la vista.
8. Actualiza propiedades de padding del estilo mediante setters (superior, inferior, izquierdo y derecho).
9. Construye rectángulos, usa `CGRectGetMinX`, `CGRectGetMinY`, `CGRectGetWidth`, `CGRectGetHeight` y pasa el rectángulo por `roundedRect:`.
10. Compara el rectángulo calculado con el rectángulo anterior usando `CGRectEqualToRect` y evita la actualización de frame cuando no cambió.
11. Acumula valores de altura de fila para continuar con la fila siguiente.

## Lo que aún requiere descodificación adicional

- Traducción exacta de todos los valores relativos/absolutos a coordenadas.
- Todas las ramas condicionadas por `stubType` y el tratamiento de espacios/teclas expansibles.
- La correspondencia de los selectores guardados en registros/stack slots con cada getter/setter de dimensión, para recuperar el orden exacto de operaciones.
- Las fórmulas completas para los cuatro paddings dependientes del ancho/alto de la tecla.

No se presenta una fórmula aproximada como código de reemplazo. La estrategia de la modificación visual es ejecutar sus hooks después del layout original, conservando este cálculo y el hit-testing de Google.
