# GKBSoftKeyboardFragmentView.layoutSubviews — mapa del flujo ARM64

Método analizado: IMP `0x10027e4b0` del ejecutable `Gboard.appex/Gboard`.

## Flujo confirmado

1. Ejecuta `[super layoutSubviews]` y retorna inmediatamente si el fragmento está oculto.
2. Obtiene `bounds`; conserva el ancho disponible y la altura del contenedor.
3. Obtiene `linesArray` desde `_keyboardDefinition` y recorre las líneas con fast enumeration.
4. Por cada línea obtiene `keysArray` y reinicia los acumuladores horizontales/verticales que usa la fila.
5. Por cada definición de tecla obtiene `styleName`, resuelve el objeto de estilo desde `_styles` y consulta `stubType`.
6. Obtiene `keyPos` y usa el índice `allSoftKeys` para localizar la vista asociada a la tecla.
7. Lee valores de tamaño/posición del estilo y usa `resolveSize:basedOn:` para convertir dimensiones relativas a puntos, usando el ancho o alto del teclado como base.
8. La altura resuelta se combina con `affectLineHeight` para determinar si la tecla afecta la altura de la fila.
9. Consume `hostViewPadding` y los valores laterales/superiores/inferiores del estilo. Se observan llamadas a los setters `setPaddingLeft:`, `setPaddingRight:`, `setPaddingTop:` y `setPaddingBottom:`.
10. Construye rectángulos, los pasa por `roundedRect:` y compara el resultado con el frame anterior mediante `CGRectEqualToRect`. Evita escribir el frame cuando no cambió.
11. Al terminar una fila acumula su altura para posicionar la siguiente.

## Ramas de `stubType`

El método no trata todas las definiciones como teclas normales:

- La rama de `stubType` distinto de cero resuelve `widthValue`, actualiza una dimensión horizontal existente y avanza el acumulador de anchura de la fila. En esa ruta también aparece el par de acceso/actualización de `paddingRight`.
- La rama de `stubType == 0` consulta `allSoftKeys[keyPos]`, verifica `isHidden` y continúa con el cálculo del frame y de los paddings de la vista de tecla.

La secuencia también distingue el caso `stubType == 2` al formar el ancho que se usa en la rama de layout; no se debe colapsar esa condición en una única fórmula para todas las teclas.

## Selectores geométricos localizados

- Definición: `widthValue`, `heightValue`, `leftValue`, `rightValue`, `topValue`, `bottomValue`.
- Control de fila: `affectLineHeight`.
- Padding anidado: `hostViewPadding`, `paddingRight` y setters de padding de los cuatro lados.
- Vistas: `keyPos`, `allSoftKeys`, `frame`, `setFrame:`.
- Helpers propios: `resolveSize:basedOn:` y `roundedRect:`.

## Qué falta para declararlo cerrado

La lectura confirma el recorrido y las ramas, pero no alcanza todavía para publicar una implementación fuente fiel de toda la geometría:

- Falta terminar el mapeo de cada valor cargado a los argumentos de los setters de padding en cada rama.
- Falta cerrar el tratamiento de `hostViewPadding` y su interacción con `paddingRight`.
- Falta expresar en una única fórmula validada el ancho final y el origen de cada tecla para los diferentes `stubType`.
- Falta verificar el tratamiento de vistas faltantes/ocultas en todos los saltos de la función.

No se añadió una fórmula aproximada como reemplazo. El método original sigue siendo el que calcula la geometría del teclado; las modificaciones visuales deben ejecutarse después del layout original y no reemplazar este cálculo.

