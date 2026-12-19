# GKBSoftKeyView.updateView — análisis ARM64

Método: IMP `0x10027ca3c` del ejecutable original `Gboard.appex/Gboard`.

## Secuencia observada

1. Pone `_contentsCleared` en falso y obtiene `softKeyDef.id_p`.
2. Si el identificador no es `softkey_force_touch`, hace visible la vista.
3. Recorre `labelsArray`. Para cada definición lee `value`, `shouldLocalizeLabel`, `key` y atributos. La ruta de localización usa el idioma actual y `gkb_bundledKeyboardLocalizedStringForLanguage:key:`; hay ramificaciones distintas para cadenas comunes y cadenas propias del teclado.
4. La cadena especial `softkey_lm_download_prompt` resuelve el nombre visible del idioma con `GKBLanguageID` y `NSBundle`.
5. Busca la subvista asociada a cada etiqueta por su identificador. El binario distingue `UILabel`, botones y vistas que implementan `setText:`; aplica texto plano o texto atribuido y actualiza los estados del botón.
6. Recorre `iconsArray`, obtiene cada `key`, resuelve la vista de icono correspondiente y establece imágenes para los estados normal/seleccionado. Hay tratamiento especial para `softkey_globe` y el recurso de ajustes.
7. Consulta `contentTrait` y `actionsArray` para establecer `accessibilityTraits` y `isAccessibilityElement`. Las teclas sin acciones añaden el trait de no habilitado. Este tramo ya está codificado como helper independiente `updateAccessibilityFromSoftKeyDefinition` en `GKBSoftKeyView.reconstructed.mm`: `contentTrait == 1` selecciona `UIAccessibilityTraitButton`; los demás valores usan `KeyboardKey | PlaysSound`; `actionsArray` vacío suma `NotEnabled` y la vista pasa a ser accessibility element.
8. Recorre `viewAttributesArray`, busca las vistas por `viewId` y aplica los atributos del modelo. También limpia atributos obsoletos usando el mapa de atributos anteriores y el diccionario de defaults.

## Por qué no se publicó un reemplazo fuente

El método es una rutina grande, de aproximadamente varios cientos de instrucciones, con manipulación de cadenas atribuidas, atributos de vistas y estados de imágenes. Aunque están identificados los selectores, los registros que transportan los diccionarios y el orden de llamadas todavía requieren un mapa completo de argumentos para cada clase de subvista. Una implementación parcial podría borrar atributos, localizar etiquetas con la variante equivocada o perder iconos.

El código inyectado no reemplaza este selector: el original de Gboard sigue ejecutándose. Para el rediseño es más seguro mantenerlo intacto y aplicar el tema después de que se complete el layout original.


## Subrutina de accesibilidad separada

La parte de traits se extrajo como helper verificable y no pretende ser un reemplazo completo de `updateView`. Se puede revisar en `GKBSoftKeyView.reconstructed.mm`, método `updateAccessibilityFromSoftKeyDefinition`. El selector original `updateView` permanece intacto en el binario de Google y todavía no existe un reemplazo de fuente completo para texto, imágenes y `viewAttributesArray`.
