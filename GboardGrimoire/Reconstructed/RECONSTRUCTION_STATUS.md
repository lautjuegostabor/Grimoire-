# Estado de reconstrucción de Gboard

Fuente: metadatos Objective-C y desensamblado ARM64 del ejecutable de `Keyboard.ipa`.

Los archivos `.reconstructed.mm` son reconstrucciones de referencia, no código original de Google. No se compilan con el Makefile actual: Theos compila solo `Injected.m`.

## Métodos reconstruidos y publicados

- `GKBSoftKeyView`: geometría, hit-test, highlight, accesibilidad, carga de nib, índice de subviews, inicialización, reset, padding y asignación de definición. El método `updateView` (IMP `0x10027ca3c`) sigue sin reconstrucción.
- `GKBSoftKeyboardView`: inicializador, actualización de definición por ID, layoutData, índices lazy, búsqueda táctil directa/cercana, cálculo de distancia, adición de puntos y notificación de layout.
- `GKBSoftKeyboardFragmentView`: inicialización, creación de teclas y helpers de tamaño/rectángulo. `layoutSubviews` (IMP `0x10027e4b0`) sigue incompleto.
- `GKBSoftKeyboardViewWithFixedLayout`: resolución de tamaños, lookup de metadata, creación de teclado/fragmentos y layout por padding.
- `GKBSpaceSoftKeyView`: actualización de etiqueta e idioma, caption, definición y frame.
- `GKBSoftKeyCollectionViewFlowLayout`: delegación del layout al objeto collection view.
- `GKBSoftKeyCollectionView`: actualización de datos, lazy init, data source y contentSize. `layoutAttributesForCellsInRect:` (IMP `0x1002a2b98`) sigue incompleto.
- `GKBSoftKeyListView`: lista de variantes, data source y reenvío de touches.
- `GKBKeyboardViewContainerView`: ciclo de touch, delegado, vista de teclado, activar/desactivar. Tres helpers de background task aún no aparecen en la reconstrucción.
- `GKBMenuKeyboardView`: colecciones de vistas, rowCount y decisión de dos columnas.
- `GKBBasicPopupView`: contrato básico de medición, datos, etiqueta y reset.

## Pendientes de reconstrucción

1. `GKBSoftKeyView.updateView` — IMP `0x10027ca3c`.
2. `GKBSoftKeyboardFragmentView.layoutSubviews` — IMP `0x10027e4b0`; faltan las fórmulas finales de frame/padding y las ramas completas de `stubType`.
3. `GKBSoftKeyCollectionView.layoutAttributesForCellsInRect:` — IMP `0x1002a2b98`; falta la geometría paginada.
4. `GKBMenuKeyboardView`: `configureForLanguageCount:shouldShowOneHandMode:width:height:`, `hideUnusedViews`, `resetMenuItem:`, `configureAsFirstColumn:height:`, `configureAsFirstColumn:`, `configureAsSecondColumn:height:`, `configureAsSelectedLanguageInFirstColumn:`, `configureAsSelectedLanguageInSecondColumn:`, `configureFirstSecondColumn:` y `configureLastSecondColumn:`.
5. `GKBKeyboardViewContainerView`: `cancelPendingBackgroundTaskIfNeeded`, `runBackgroundTask:afterDelay:` y `runHandlerAndEndBackgroundTask:`.
6. `GKBPopupBubbleWrapper`: inicialización, tamaño, offset/posición, reset, manejo de toque y layout de contenido.
7. `GKBSlidePopupView`: geometría de popup, selección de elementos y ruta de forma.
8. `GKBSelectorPopupView`: todavía sin reconstrucción específica.

Otras clases como `GKBFixedNumberCandidatesView` y `GKBKeyboardViewLayoutHelper` permanecen en el binario original y no se reimplementan. Su aspecto/interacción no se ha validado por completo en dispositivo.

## Estado de integración visual

- El hook actual cambia color, borde, radio, sombra y tipografía de las vistas que alcanza.
- Shift/Delete se reconocen mediante texto de accesibilidad; falta validarlo en idiomas/layouts reales o reemplazarlo por identificación robusta usando definiciones.
- Los 44 PNG de Grimoire son candidatos auditados como Icons8. No se confirmó Plumpy ni licencia y todavía no se asignan a teclas concretas.
- La preservación de escritura, hit-testing, predicción, popups, dictado, idiomas y orientación sigue pendiente de pruebas en iPhone.

## Reglas de entrega

- Base funcional exclusiva: `Keyboard.ipa`.
- Recursos exclusivos: `Grimoire-v1.1.12.ipa`.
- `Grafito-UIKit-26fc0a5.ipa` permanece completamente excluido.
- Workflow de GitHub Actions: solo `workflow_dispatch`; no compila con push.
- No hay compilación, firma ni instalación confirmadas. El empaquetador produce una IPA sin firma.
- El Theos Makefile compila únicamente `Injected.m`; que ese dylib compile no valida las reconstrucciones `.mm`.

Auditoría más detallada: `GboardGrimoire/FINAL_AUDIT.md`.
