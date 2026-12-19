# Auditoría final del estado Gboard Grimoire

Auditoría estática realizada contra:
- Metadatos Objective-C del ejecutable de `Keyboard.ipa`.
- Desensamblado ARM64 del mismo ejecutable.
- Archivos fuente presentes en esta rama.
- Makefile, scripts de empaquetado y workflow de GitHub Actions.

**Esta auditoría no es una prueba de compilación ni de ejecución en un iPhone.** Los archivos `.reconstructed.mm` son reconstrucciones de referencia. El Makefile compila únicamente `Injected.m`.

## Resultado ejecutivo

La rama contiene un hook visual funcional en diseño, pero todavía no existe una entrega compilada, firmada ni probada. La mayor parte de la lógica original de escritura, hit-testing y acciones sigue perteneciendo al binario de Google; las reconstrucciones publicadas sirven para analizarla y no están enlazadas al dylib.

## Cobertura por clase

| Clase | Cobertura del archivo de referencia | Pendiente / nota |
|---|---|---|
| `GKBSoftKeyView` | Se reconstruyen inicialización de vista, carga de nib, índice de subviews, reset, accesibilidad, geometría, padding y highlight. | **Falta `updateView` (IMP `0x10027ca3c`)**: asignación de atributos, texto, imágenes y estados de contenido. No se debe dar esta clase por cerrada. |
| `GKBSoftKeyboardFragmentView` | Inicialización, recorrido de líneas/teclas, creación de vistas, resolución de medidas y rectángulo redondeado. | **Falta `layoutSubviews` (IMP `0x10027e4b0`)**: fórmulas exactas de frames y paddings por rama `stubType`. |
| `GKBSoftKeyboardView` | Inicializador, actualización de definiciones, layoutData, índices de teclas/holders, hit-testing y búsqueda de teclas cercanas. | Referencia completa a nivel de selector, pendiente de compilación y validación. |
| `GKBSoftKeyboardViewWithFixedLayout` | Ciclo de layout, carga de estilos/fragmentos, lookup de metadata y resolución de frames. | Referencia completa a nivel de selector; los cálculos todavía no han sido compilados ni comparados en dispositivo. |
| `GKBSpaceSoftKeyView` | Etiqueta de espacio, texto/caption de idioma, actualización de definición y frame. | Pendiente validar fuentes, idiomas y presentación real. |
| `GKBSoftKeyCollectionViewFlowLayout` | Reenvío al delegado de los atributos de layout y tamaño de contenido. | Pendiente validación en dispositivo. |
| `GKBSoftKeyCollectionView` | Datos, inicialización perezosa, celdas, contadores y tamaño de contenido. | **Falta `layoutAttributesForCellsInRect:` (IMP `0x1002a2b98`)**: grilla paginada y coordenadas exactas. |
| `GKBSoftKeyListView` | Inicializadores, data source, actualización de teclas y reenvío de touches. | Pendiente validación de interacción de popups/variantes. |
| `GKBKeyboardViewContainerView` | Inicialización, touches, delegado, vista de teclado y activación/desactivación. | Faltan `cancelPendingBackgroundTaskIfNeeded`, `runBackgroundTask:afterDelay:` y `runHandlerAndEndBackgroundTask:` en el archivo de referencia. El binario original conserva sus implementaciones. |
| `GKBMenuKeyboardView` | Colecciones de outlets y decisiones de número de filas/dos columnas. | Faltan los métodos de configuración geométrica y estado: `configureForLanguageCount:shouldShowOneHandMode:width:height:`, `hideUnusedViews`, `resetMenuItem:`, `configureAsFirstColumn:height:`, `configureAsFirstColumn:`, `configureAsSecondColumn:height:`, `configureAsSelectedLanguageInFirstColumn:`, `configureAsSelectedLanguageInSecondColumn:`, `configureFirstSecondColumn:` y `configureLastSecondColumn:`. |
| `GKBBasicPopupView` | Contrato básico de tamaño, etiqueta, reset y datos de acción. | Referencia publicada, no probada. |
| `GKBPopupBubbleWrapper` | No hay reconstrucción completa. | Pendientes inicialización, tamaño, offset, posición, reset, manejo de toque y layout de contenido. |
| `GKBSlidePopupView` | El hook visual recolorea etiquetas, preservando su forma. | No hay reconstrucción del layout, selección, hit-testing y ruta de forma. |
| `GKBSelectorPopupView` | Identificada en runtime. | Sin reconstrucción ni prueba visual independiente. |
| `GKBFixedNumberCandidatesView` y vistas de candidatos | El hook aplica color de fondo y tipografía a las subviews que alcance el recorrido. | La lógica original se deja intacta; faltan validación visual/funcional y comprobar qué vistas están bajo el árbol recorrido. |
| `GKBKeyboardViewLayoutHelper` | Se conserva en el binario original, sin reemplazar su lógica. | El modo de una mano, la orientación y las constraints no se han auditado/reconstruido por completo. |

## Problemas detectados y corregidos en esta pasada

- Se añadió `#import <objc/message.h>` para la llamada dinámica a `objc_msgSend`; se eliminó el import duplicado.
- El workflow usa `gmake` (GNU Make) en macOS.
- Se corrigió el escape de paréntesis y punto y coma del comando `find` de GitHub Actions.
- La instalación del SDK de Theos en el workflow evita clonar encima de una carpeta `sdks` ya existente.
- El script local de build prioriza `gmake` y usa `make` como alternativa.
- Se corrigió el ejemplo de empaquetado del README: el archivo de recursos debe ir como argumento 3 y el IPA de salida como argumento 4.
- El README ahora deja explícito que los iconos aún no están mapeados/integrados en teclas.

## Estado de presentación y recursos

- Colores, relieve, bordes, radios y Volte Rounded están implementados en el hook visual para las vistas alcanzadas.
- Shift y Delete se identifican mediante texto de accesibilidad. Esa heurística multilenguaje no está demostrada para todos los idiomas y layouts; falta validarla o sustituirla por identificación basada en las definiciones reales.
- Los 44 PNG se conservan como candidatos auditados de Icons8 procedentes de Grimoire. No se ha confirmado que pertenezcan a la familia Plumpy ni se ha certificado su licencia para redistribución.
- El script copia esos PNG al bundle, pero el hook todavía no los asigna a teclas concretas. **Los iconos no están integrados todavía.**
- La tipografía se registra desde el bundle y se aplica a UILabels encontrados en el árbol; otros tipos de texto/renderizado requieren comprobación visual.
- Las teclas candidatas, los popups, el menú y los modos alternativos necesitan pruebas con layouts/idiomas reales.

## Integración y entrega

- Base: `Keyboard.ipa`, únicamente.
- Recursos: `Grimoire-v1.1.12.ipa`, únicamente.
- `Grafito-UIKit-26fc0a5.ipa`: excluido. No hay código, recurso ni dependencia de Grafito en esta rama.
- Theos incluye solamente `Injected.m`; las reconstrucciones `.mm` no se compilan con el Makefile actual.
- El workflow `.github/workflows/gboard-grimoire-build.yml` tiene solo `workflow_dispatch`: no se activa al hacer push ni al modificar archivos.
- No se lanzó ese workflow en esta revisión; no hay resultado de compilación que declarar.
- `package-ipa.sh` produce una IPA sin firma. Faltan firma con perfiles/entitlements compatibles e instalación/pruebas reales.

## Lista de bloqueo para considerar el trabajo terminado

1. Completar `GKBSoftKeyView.updateView` y `GKBSoftKeyboardFragmentView.layoutSubviews`.
2. Completar el layout paginado de `GKBSoftKeyCollectionView` y los métodos geométricos del menú de idiomas.
3. Cerrar los contratos de `GKBPopupBubbleWrapper` y `GKBSlidePopupView`; revisar el selector popup.
4. Confirmar el mapeo Shift/Delete/Return con definiciones reales, no solo accesibilidad.
5. Verificar la licencia/familia de los PNG e integrarlos realmente, si corresponde.
6. Ejecutar el workflow manual, corregir cualquier error real de compilación, empaquetar, firmar e instalar.
7. Probar escritura, predicción, backspace, shift, espacio, return, long-press/variantes, candidatos, dictado, idiomas, teclado numérico, orientación y modo una mano.

Hasta completar esos puntos, la rama es una **base avanzada de reconstrucción y hook visual**, no una IPA lista para instalar.
