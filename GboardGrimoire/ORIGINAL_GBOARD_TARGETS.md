# Puntos de integración verificados en Keyboard.ipa

Fuente inspeccionada: metadatos Objective-C del ejecutable de la extensión `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard`.

## Clases y selectores comprobados

### `GKBSoftKeyView` (subclase de UIView)

Selectores de instancia presentes en la lista de métodos de la clase:

- `layoutSublayersOfLayer:` — `v24@0:8@16`
- `setSoftKeyDef:` — `v24@0:8@16`
- `accessibilityLabel` — `@16@0:8`
- `accessibilityHint` — `@16@0:8`
- `setIsHighlighted:` — `v20@0:8B16`
- `keyCodeForPressAction` — `i16@0:8`

Esto confirma que la vista expone el definidor de tecla, estado resaltado, accesibilidad y código de acción. El código de estilo no debe cambiar el target/action de la tecla.

### `GKBSoftKeyboardView`

Selectores de instancia presentes:

- `setSoftKeyDefs:toViewWithId:`
- `layoutSubviews`
- `layoutData`
- `allSoftKeys`
- `allSoftKeyListHolders`

### `GKBSoftKeyboardFragmentView`

Selectores de instancia presentes:

- `initWithStyleDefination:fragmentDefination:styles:`
- `layoutSubviews`
- `createKeys`
- `createOneSoftKeyView:style:className:`
- `resolveSize:basedOn:`
- `roundedRect:`

También se identificaron ivars `_styleDefinition`, `_keyboardDefinition` y `_styles`.

## Implicación para la implementación

El punto menos invasivo para el primer rediseño es conservar la creación y las acciones originales de cada `GKBSoftKeyView`, y aplicar presentación después de `setSoftKeyDef:` y durante el layout. La lógica de construcción de filas/teclas debe permanecer en Gboard.

La semántica de Shift/Backspace debe resolverse preferentemente desde `keyCodeForPressAction` o los campos del `GKBSoftKeyDef` en runtime, no depender exclusivamente del texto visible o de etiquetas de accesibilidad.

## Alcance de la evidencia

Estos nombres y firmas se obtuvieron de metadatos del binario original. No equivalen a disponer del código fuente de Google ni prueban por sí solos el comportamiento interno de cada selector.
