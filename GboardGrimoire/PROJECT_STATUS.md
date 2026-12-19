# Estado del proyecto — Gboard Grimoire

## Lo que está publicado
- Hook visual Objective-C sobre las vistas originales de Gboard.
- Colores base, bordes, esquinas, sombras y Volte Rounded para las etiquetas alcanzadas por el recorrido visual.
- Estilizado adicional de menús, candidatos y superficies de popup, sin reemplazar sus acciones originales.
- Recursos de Volte Rounded y 44 PNG candidatos de Icons8 extraídos únicamente de Grimoire.
- Reconstrucciones ARM64 de múltiples clases y métodos; ver `Reconstructed/RECONSTRUCTION_STATUS.md`.
- Auditoría de cobertura y pendientes: `FINAL_AUDIT.md`.
- Extracción de origen cotejada por ruta/tamaño/SHA-256: 2.051 archivos de Keyboard.ipa y 266 de Grimoire-v1.1.12.ipa.

## Lo que todavía no está terminado
- `GKBSoftKeyView.updateView`, `GKBSoftKeyboardFragmentView.layoutSubviews` y `GKBSoftKeyCollectionView.layoutAttributesForCellsInRect:`.
- Geometría del menú de idiomas, popups especializados y algunas rutinas del contenedor táctil.
- Mapeo fiable de Shift/Delete/Return en todos los idiomas y layouts.
- Verificación de que los 44 PNG sean de la familia Plumpy/licenciables e integración real de iconos en las teclas.
- Cobertura visual completa de todos los elementos de Gboard, incluyendo candidatos, variantes, orientación y modo una mano.
- Compilación, firma, instalación y pruebas en iPhone.

## Build y entrega
- El workflow `.github/workflows/gboard-grimoire-build.yml` es exclusivamente manual (`workflow_dispatch`). No se activa con push.
- El Makefile de Theos compila solo `Injected.m`. Los archivos `.reconstructed.mm` no forman parte del target.
- No se ha lanzado una compilación durante esta revisión. No hay dylib compilado ni IPA instalable confirmados.
- `package-ipa.sh` genera una IPA sin firma; todavía requiere firma compatible y validación de instalación.

## Procedencia
- Base funcional única: `Keyboard.ipa`.
- Recursos: `Grimoire-v1.1.12.ipa`.
- `Grafito-UIKit-26fc0a5.ipa`: excluido de código, recursos y dependencias de esta rama.

La rama debe considerarse una base avanzada de implementación y análisis, **no una entrega terminada**.
