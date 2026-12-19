# Componentes de runtime adicionales detectados — comportamiento preservado

Esta pasada se hizo contra el inventario Objective-C de `Keyboard.ipa`. Los siguientes componentes están presentes en el binario y forman parte del teclado funcional, pero **no están reimplementados por el módulo de tema**. Se mantienen en el ejecutable original del IPA base.

## Interacción y popups

- `GKBPopupHandler` (11 métodos): muestra/oculta popup, procesa touch, trackea si hay popup visible, selectedKeyData y display link de hide.
- `GKBPopupKeyboardHelper` (9 métodos): enlaza touch handler, teclado, helper y popup manager; procesa touches/acciones, muestra/oculta popups y gestiona taps/offset al anchor.
- `GKBSelectorPopupView` (21 métodos): accessors simples parciales documentados aparte; load nib, layout y selección siguen pendientes de reconstrucción fuente.
- `GKBFlickGuidePopupView` (20 métodos): popup de gestos/flick, cuatro direcciones, label, tamaño y offset. Se conserva completo en Gboard.
- `GKBPopupBubbleWrapper` (10 métodos), `GKBSlidePopupView` (9 métodos) y `GKBCrossSelectorView` (13 métodos): geometría/paths y selección propios; solo reciben tema superficial o texto, no reemplazo de lógica.

## Estado de teclado y distribución

- `GKBKeyboardViewHelper` (28 métodos): crea/descarta vistas, aplica cambios de estado, calcula state masks, parsea layouts/key mappings y actualiza definiciones de tecla.
- `GKBKeyboardLayoutManager` (4 métodos) y `GKBKeyboardViewCache` (4 métodos): carga, cache y libera layouts/vistas.
- `GKBKeyboardViewLayoutHelper` (25 métodos): modo una mano, orientación, side panel, constraints de header/body/promo y botones.
- `GKBBasicKeyboardLayoutHandler` (16 métodos): gestiona disposición base y eventos.
- `GKB9KeysSoftKeyboardView` (6 métodos): offsets y posiciones del teclado de 9 teclas.
- `GKBZhQwertySoftKeyboardView` y otras vistas localizadas: siguen con la lógica original.

## Generación de vistas y candidatos

- `GKBPredefinedSoftkeys` (38 métodos): fábricas/nibs de keycaps especiales (label, space, candidate, icon, delete, 9-key, etc.). `GKBSoftKeyView.loadViewFromNibNamed:` usa esta fábrica.
- `GKBCandidateSoftKeyBuilder` (11 métodos) y `GKBCandidatesCollectionViewFlowLayout` (6 métodos): construcción y layout de teclas de candidatos.
- `GKBCollectionViewInKeyboard` (6 métodos): reenvío de eventos touch al contenedor de teclado.

## Consecuencia para el rediseño

No son tareas pendientes de reescritura funcional: el ejecutable base ya contiene estos métodos. La modificación visual debe respetar sus frames, constraints, mapping, handlers y datos. Si más adelante se decide reemplazar alguno de estos subsistemas, tendrá que ser un trabajo separado con trazado ARM64 y pruebas en iPhone; el módulo de tema actual no debe sustituirlos.
