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

## Código de referencia añadido

El archivo `GKBSoftKeyView.reconstructed.mm` contiene ahora dos descomposiciones del método:

- `updateLabelsAndIconsFromSoftKeyDefinition`: vacía `_contentsCleared`, hace visible la tecla salvo `softkey_force_touch`, recorre labels, aplica la opción de localización común/teclado, preserva atributos de `UILabel.attributedText`, actualiza botones normal/selected, actualiza vistas con `setText:`, recorre `iconsArray` y asigna imágenes a UIImageView/UIButton.
- `applyViewAttributesFromSoftKeyDefinition`: recorre `viewAttributesArray`, resuelve el `viewId` bajo `hostView.subviews.firstObject`, y entrega cada elemento de `attributesArray` a `GKBThemeController.applyAttributeDef:forView:`.

También está separado `updateAccessibilityFromSoftKeyDefinition`, que reproduce la rama de `contentTrait` y `actionsArray`.

## Lo que sigue sin reconstrucción completa

- La rama específica de imagen para `softkey_globe` que consulta `GKBDeviceUtilities.isDeviceWithChin`; el helper conserva el recurso de icono configurado mientras no se terminen de mapear los dos operandos de esa rama.
- La reconciliación de atributos anteriores: el binario guarda/recupera valores por nombre de atributo, elimina claves obsoletas y restaura defaults. El helper actual aplica atributos nuevos, pero no reproduce todavía todo el rollback/cache.
- La llamada localizada exacta `gkb_bundledKeyboardLocalizedStringForLanguage:key:` para todos los tipos de etiqueta; el helper actual cubre la bifurcación common bundle vs keyboard bundle y el prompt de descarga de idioma.

No se añadió un método `updateView` que pretenda sustituir la rutina completa. La implementación original de Gboard permanece activa; estos helpers son una reconstrucción parcial de referencia y no están integrados en el Theos target.


## Subrutina de accesibilidad separada

La parte de traits se extrajo como helper verificable y no pretende ser un reemplazo completo de `updateView`. Se puede revisar en `GKBSoftKeyView.reconstructed.mm`, método `updateAccessibilityFromSoftKeyDefinition`. El selector original `updateView` permanece intacto en el binario de Google y todavía no existe un reemplazo de fuente completo para texto, imágenes y `viewAttributesArray`.
