# Auditoría técnica actualizada de Gboard Grimoire

Última revisión estática: desensamblado ARM64, Objective-C runtime metadata, código publicado y pipeline del repositorio en la rama `Grimoire-Teclado`.

**No es una prueba de compilación ni de ejecución.** Los archivos `.reconstructed.mm` son reconstrucciones de referencia, no fuente original de Google, y no forman parte del target de Theos. El Makefile compila únicamente `Injected.m`.

## Resultado actual

La rama tiene un módulo de estilo visual extendido y una cobertura de análisis/reconstrucción de las principales clases del teclado. La implementación original de Gboard sigue siendo la que gestiona el layout, hit-testing, acciones y entrada. El hook visual se ejecuta después de las rutinas originales y ahora alcanza también el contenido nib de cada tecla y las vistas montadas por el helper de modo una mano/orientación. No hay IPA compilada, firmada ni probada en iPhone.

## Reconstrucciones principales

| Clase | Cobertura publicada | Pendiente |
|---|---|---|
| `GKBSoftKeyView` | Inicialización, nib, índices, geometría, hit-test, padding, accesibilidad, keyCode, helpers para labels localizadas/atribuidas, imágenes de UIImageView/UIButton y aplicación de viewAttributes. | `updateView` sigue siendo parcial: falta rollback/cache de atributos anteriores, la rama exacta del icono globo y una rama de localización específica. `resetView`/`clearLabelAndIcons` también conservan límites. |
| `GKBSoftKeyboardFragmentView` | Inicializador, creación de teclas y `layoutSubviews`: cálculo por fila, `stubType` 1/2, offsets, paddings host y redondeo por bordes. | Pendiente compilar y validar con layouts reales y teclas ocultas. |
| `GKBSoftKeyboardView` | Inicializador, update de definiciones, índices lazy, búsqueda de teclas, nearby keys, distancia, layoutData, delegate y layout callback. | Pendiente validar la reconstrucción estática en compilador/dispositivo. |
| `GKBSoftKeyboardViewWithFixedLayout` | Ciclo de vida, carga de style/fragment, metadata lookup, resolución de medidas y creación de vistas. | Su `layoutSubviews` (IMP `0x100280308`) es **parcial/scaffold**, no reemplazo completo. |
| `GKBSoftKeyCollectionView` + flow layout | Data source/delegate, carga lazy, contentSize y geometría paginada por filas/columnas, orientación y padding. `layoutAttributesForCellsInRect:` ya está reconstruido, incluyendo FCVTZU/FCVTPU. | Pendiente compilación/validación en iPhone; no forma parte del target compilado. |
| `GKBSoftKeyListView` | Inicializadores, datasource, celdas con key views y forwarding táctil al contenedor. | Pendiente prueba de long-press/variantes. |
| `GKBKeyboardViewContainerView` | Los 12 métodos de instancia declarados en runtime: tracking multitouch, eventos 0–4, delegado, vista hija, activate/deactivate y accessors weak. | Reconstrucción de referencia, no integrada en el dylib ni validada en dispositivo. |
| `GKBSpaceSoftKeyView` | Texto/idiomas del espacio, caption y tamaño de caption. | Validar idiomas y dependencias de localización/font. |
| `GKBBasicPopupView` | Tamaño, keyData, etiqueta, reset y accessors. | Referencia, no validada. |\n| `GKBMenuItemSoftKeyView` | `awakeFromNib`, `reset`, configuradores de altura para ambas columnas, primera columna sin altura, checkmark para ambas columnas y divisores de primera/última fila. | Otros accessors y estados de menú; falta validar constraints en dispositivo. |
| `GKBSelectorPopupView` | Inicialización, didMoveToSuperview, loadSelectorItemView, layout de celdas, offsetX, nextViewIndex, deselect/reset y accessors. | `populateContent` (mapeo de keyData/labels/icons y estados) y `resolveLayout` (geometría del popup respecto al ancla/ventana) siguen pendientes de reconstrucción completa. |
| `GKBMenuKeyboardView` | Arrays de outlets, reglas de filas/columnas, `hideUnusedViews`, `resetMenuItem:` y wrappers de configuración que despachan a subviews `GKBMenuItemSoftKeyView`. | `configureForLanguageCount:shouldShowOneHandMode:width:height:` y validación de constraints en dispositivo. |

Documentación relacionada: `Reconstructed/RECONSTRUCTION_STATUS.md`, `GKBSoftKeyViewUpdate.analysis.md`, `GKBSoftKeyboardFragmentViewLayout.analysis.md`, `GKBSelectorPopupView.analysis.md` y `RUNTIME_RETAINED_COMPONENTS.analysis.md`.

## Otros componentes identificados

La auditoría del runtime detectó además `GKBPopupHandler`, `GKBPopupKeyboardHelper`, `GKBFlickGuidePopupView`, `GKBPopupBubbleWrapper`, `GKBSlidePopupView`, `GKBMenuItemSoftKeyView`, `GKBKeyboardViewLayoutHelper`, `GKBKeyboardViewHelper`, `GKBKeyboardLayoutManager`, `GKBKeyboardViewCache`, `GKBPredefinedSoftkeys`, `GKBCandidateSoftKeyBuilder`, `GKBCandidatesCollectionViewFlowLayout`, `GKBCollectionViewInKeyboard` y vistas localizadas/de 9 teclas.

Estas funciones permanecen originales en el ejecutable base. El módulo visual no las reemplaza. Sus métodos y responsabilidades se documentan en `RUNTIME_RETAINED_COMPONENTS.analysis.md`.

## Visual y recursos

- Paleta carbón, keycaps oscuras con borde/sombra, Shift violeta, Delete coral y Volte Rounded están aplicados a las vistas alcanzadas por los hooks. La superficie ahora se aplica a `hostView.subviews.firstObject`, no solo al wrapper lógico `GKBSoftKeyView`.
- Los popups de selector/flick y el menú de idiomas reciben estilos superficiales; sus paths, frames, constraints y eventos originales se conservan.
- Shift/Delete/Return se distinguen por labels/accesibilidad. **Todavía falta un mapping firme por acción/keyCode en las definiciones reales**, así que esta detección puede variar según idioma/layout.
- Grimoire aporta Volte Rounded y 44 PNG genéricos Icons8. No se ha demostrado que esos PNG sean de familia Plumpy ni hay un mapping a acciones de Gboard. El empaquetador los incluye como candidatos, pero **no están integrados como iconos de teclas**.
- `Grafito-UIKit-26fc0a5.ipa` está excluido. No se copia código, recurso ni dependencia de Grafito.

## Pipeline y estado de entrega

- Workflow `.github/workflows/gboard-grimoire-build.yml`: solo `workflow_dispatch`; ningún push dispara compilación.
- El constructor instala cada hook por separado: la ausencia de una clase privada opcional no cancela los demás hooks. Los alias se instalan por clase y se comprueban las firmas de los selectores antes del reemplazo.
- No se ha lanzado el workflow en esta revisión.
- Theos compila únicamente `Injected.m`; no compila los archivos de reconstrucción ni genera el IPA final por sí solo.
- `scripts/package-ipa.sh` prepara una IPA sin firma. Se requiere firma con perfiles/entitlements correctos.
- No se ha compilado, firmado, instalado ni probado en iPhone. El hook de modo una mano/orientación, el nuevo recorrido nib y los hooks de popup requieren validación dinámica para descartar diferencias entre versiones de Gboard.

## Bloqueos para una entrega funcional

1. Completar el rollback/cache de atributos y las ramas específicas restantes de `GKBSoftKeyView.updateView`.
2. Validar en compilador y dispositivo el `GKBSoftKeyboardFragmentView.layoutSubviews` reconstruido.
3. Completar y validar `GKBSoftKeyboardViewWithFixedLayout.layoutSubviews`.
4. Terminar selector de variantes y reconstruir `configureForLanguageCount:shouldShowOneHandMode:width:height:`; los dispatchers y rutinas internas de constraints para el menú ya están codificados.
5. Confirmar Shift/Delete/Return con mapping de acciones, no solo accesibilidad.
6. Confirmar la familia/licencia de iconos y asignarlos a teclas, si el catálogo corresponde.
7. Ejecutar el workflow manual, resolver errores reales de compilación, empaquetar y firmar.
8. Probar en iPhone escritura, shift, backspace, space, return, predicción, long-press/variantes, candidatos, idiomas, dictado, teclado numérico, orientación y modo una mano.

La rama es una base avanzada para el rediseño y la ingeniería inversa; **todavía no es una IPA lista para instalar**.
