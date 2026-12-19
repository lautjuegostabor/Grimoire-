# Estado integral de auditoría y reconstrucción de Gboard

Base de análisis: `Keyboard.ipa`, ejecutable ARM64 `Gboard.appex/Gboard` y Objective-C runtime metadata.

Este repositorio contiene reconstrucciones analíticas de código compilado. **No es el fuente original de Google.** Los archivos `.reconstructed.mm` no forman parte del target de Theos: el `Makefile` actual compila únicamente `Injected.m`.

## 1. Métodos reconstruidos con cobertura fuente útil

| Clase | Métodos | Estado |
|---|---|---|
| `GKBSoftKeyboardView` | `initWithCoder:`, `setSoftKeyDefs:toViewWithId:`, índices lazy de teclas/holders, `getTouchedViewForTouch:`, `nearbyKeysForTouch:`, `distanceOfPoint:toRect:`, `addPoint:withinRect:toSet:`, `layoutSubviews`, `layoutData`, delegate weak | Reconstruidos en archivos separados. Los métodos táctiles conservan threshold 10.0, orden X+/X−/Y+/Y−, literal float32 0.3 promovido a double y sentinel de distancia. |
| `GKBSoftKeyView` | `initView`, `initializeIfNeeded`, `setSoftKeyDef:`, `reset`, `resetView` (parcial), `resetVisibility`, `clearView`, `clearContents`, `clearLabelAndIcons` (parcial), accesibilidad, contenido/hit-test/geometría, nib e índices de subviews, padding/host accessors, `keyCodeForPressAction`, helpers de labels/icons y aplicación de view attributes | `updateView` (IMP `0x10027ca3c`) está descompuesto en helpers parciales: localización common/keyboard, texto atribuido, botones/vistas `setText:`, iconos, traits y aplicación directa de attributes. Queda el rollback/cache de atributos, la rama especial de globo y la localización exacta de algunos tipos. `resetView` tampoco replica aún todo el recorrido interno de subviews. |
| `GKBSoftKeyboardFragmentView` | init, `createKeys`, `createOneSoftKeyView:` rama `stubType == 0`, `resolveSize:`, `roundedRect:` | Reconstruidos. `layoutSubviews` (IMP `0x10027e4b0`) ya tiene una reconstrucción fuente publicada: resuelve frames por fila/tecla, paddings anidados y ramas `stubType` 1/2. Falta compilar/validar con layouts reales. |
| `GKBSoftKeyboardViewWithFixedLayout` | `setLayoutName:`, getter `layoutName`, `setNeedsLayout`, `createKeyboard`, carga de style/fragment, `createFragmentView:`, `resolveSize:`, lookup/cache de metadata | Reconstrucción de ciclo de vida y carga. **`layoutSubviews` (IMP `0x100280308`) es parcial/scaffold**; la rutina ARM64 contiene otros cambios de frames/constraints aún sin mapear. No debe sustituir el método original. |
| `GKBSpaceSoftKeyView` | actualización de caption, actualización de etiqueta, setSoftKeyDef, setFrame, caption lazy, etiqueta de idiomas | Reconstrucción de comportamiento visible; todavía requiere validación de dependencias/selección de idiomas en runtime. |
| `GKBSoftKeyListView` | inicializadores, commonInit, data source/delegate, reutilización de celdas, forwarding de los cuatro estados táctiles y búsqueda del contenedor | Reconstruidos como referencia; excluidos del target compilado. |
| `GKBSoftKeyCollectionView` + flow layout | data source/delegate, carga lazy, tamaño de contenido, atributos de celdas por filas/columnas y delegación del layout | **Reconstrucción fuente de `layoutAttributesForCellsInRect:` ya publicada**. Refleja orientación, keyboard padding, rango visible, índice `row * columns + column` y conversión ARM64 FCVTZU/FCVTPU. Pendiente compilación/validación; excluida del target compilado. |
| `GKBKeyboardViewContainerView` | tracking multi-touch, callbacks actions 0–4, teclado hijo, activación/desactivación y weak accessors | Reconstrucción de referencia. En el IPA final continúa la implementación original. |
| `GKBBasicPopupView` | inicialización, tamaño estimado, key data, reset, aceptación de touch y accessors | Reconstrucción de referencia del contrato básico. |

`GKBMenuKeyboardView` también tiene reconstruidos `resetMenuItem:` y los siete wrappers de configuración que recorren subviews y delegan en `GKBMenuItemSoftKeyView`.

`GKBMenuItemSoftKeyView` está reconstruida parcialmente en `GKBMenuItemSoftKeyView.reconstructed.mm`: `awakeFromNib`, `reset`, configuración de primera/segunda columna con altura, ajustes de offsets laterales y constraints de checkmark (-10/-20), y visibilidad de divisores para las variantes primera/última fila.

## 2. Clases ya identificadas pero no reconstruidas completamente

- `GKBSelectorPopupView` (21 métodos): inicialización, `didMoveToSuperview`, carga de nib, layout de celdas, `offsetX`, `nextViewIndex:`, `handleTouch:`, `selectItemByIndex:`, `deselectCurrentItem`, `reset` y accessors reconstruidos. Faltan `populateContent` (mapeo completo keyData/labels/icons/estados) y `resolveLayout` (frame y posicionamiento relativo al ancla/ventana).
- `GKBMenuKeyboardView` (31 métodos): arrays de vistas, reglas de filas/columnas, `hideUnusedViews`, `resetMenuItem:` y wrappers de configuración por columna/selección reconstruidos; falta la configuración principal por cantidad de idiomas/tamaño y validar las constraints reales.
- `GKBMenuItemSoftKeyView` (32 métodos): 9 rutinas de lifecycle/estado/constraints reconstruidas (`awakeFromNib`, `reset` y siete configuradores); el resto de los accessors y configuración geométrica especial continúa en el binario original.
- `GKBKeyboardViewLayoutHelper` (25 métodos): el original conserva todas sus rutinas de constraints/layout; se añadieron hooks posteriores a setters de header/body/promo/superview/keyboard holder y cambios de una mano/orientación para volver a estilizar las jerarquías montadas. Pendiente validación en iPhone.
- `GKBPopupBubbleWrapper` y `GKBSlidePopupView`: se conserva su geometría y trayectoria original; el módulo visual solo cambia superficie/texto según clase.
- `GKBSelectorItemView` y otras vistas auxiliares: identificadas como dependencias del popup; requieren análisis si se decide reconstruir el selector completo.

La auditoría adicional de componentes que siguen ejecutándose desde el binario original está en `RUNTIME_RETAINED_COMPONENTS.analysis.md`. Los detalles por IMP y los límites están en los archivos `*.analysis.md` de `Reconstructed/`.

## 3. Auditoría visual e integración: faltantes reales

- La fuente Volte Rounded está registrada desde los recursos empaquetados.
- Los 44 PNG auditados de Grimoire son recursos UI genéricos en variantes blanco/negro. El inventario no verifica que sean la familia **Plumpy** ni aporta un mapping de esos iconos a acciones/teclas de Gboard. **No se puede afirmar que el requisito Plumpy ya esté implementado.**
- La identificación visual de Shift/Delete/Return sigue siendo heurística por labels/accesibilidad; falta mapear acciones/keyCode con definiciones reales de layout. No se inventaron keyCodes.
- El módulo de estilo aplica superficie carbón, keycaps, relieve/bordes/sombras, color Shift violeta, Delete coral y tipografía. La keycap se aplica a la primera subview del `hostView` del nib además del wrapper. No reemplaza el motor de layout ni los handlers táctiles originales.
- Los recursos binarios se pasan al empaquetador como archivo externo; no se incorporó ningún recurso de Grafito.

## 4. Build, empaquetado y validación

- Workflow: `.github/workflows/gboard-grimoire-build.yml` tiene **solo `workflow_dispatch`**. No ejecuta compilación en push.
- La instalación de hooks es independiente por clase y valida la firma del selector antes de reemplazarlo.
- Build actual: Theos compila únicamente `Injected.m`; no compila los archivos `.reconstructed.mm` ni produce por sí solo un IPA integrado.
- El empaquetador prepara un IPA sin firma tras inyectar dylib/recursos. Hace falta firmar con perfiles/entitlements compatibles.
- **Todavía no se compiló, firmó, instaló ni probó en iPhone.** La compilación de reconstrucciones seguirá requiriendo un target de validación separado y no se debe confundir con el build de la dylib.
- La clase/funciones originales del IPA se mantienen como motor efectivo. Las reconstrucciones son documentación y referencia, no sustitutos automáticamente instalados.

## 5. Fuentes permitidas

- `Keyboard.ipa`: única base a modificar.
- `Grimoire-v1.1.12.ipa`: solo fuente de Volte Rounded y recursos Icons8 auditados.
- `Grafito-UIKit-26fc0a5.ipa`: totalmente excluido de esta rama.
