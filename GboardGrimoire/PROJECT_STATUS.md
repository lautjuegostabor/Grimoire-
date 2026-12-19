# Estado del proyecto — Gboard Grimoire

## Avance publicado en esta rama
- Hook visual sobre las vistas originales: paleta carbón, teclas oscuras con relieve, Shift violeta, Delete coral y Volte Rounded.
- Estilizado superficial de menús, candidatos y popups, preservando los handlers y la geometría especializada del binario original.
- Reconstrucciones ARM64 de vistas clave, búsqueda táctil, colección de teclas alternativas, lista de variantes, contenedor de touches, menú de idiomas y popup selector.
- Grilla paginada de teclas alternativas reconstruida con las conversiones ARM64 FCVTZU/FCVTPU.
- GKBMenuItemSoftKeyView: awakeFromNib, reset, offsets de primera columna, alturas de background y constraints del checkmark (-10/-20), además de divisores por fila/columna.
- GKBSelectorPopupView: inicialización, nib, ciclo de vida, layout row-major de celdas, mapeo de touch, selección con feedback háptico, anuncio de accesibilidad, offset y navegación entre páginas.
- Auditoría detallada: [FINAL_AUDIT.md](FINAL_AUDIT.md) y [RECONSTRUCTION_STATUS.md](Reconstructed/RECONSTRUCTION_STATUS.md).

## Pendientes técnicos reales
- GKBSoftKeyView.updateView: ya hay helpers fuente para labels localizadas/atribuidas, imágenes y atributos por vista; faltan rollback/cache de atributos antiguos y ramas especiales de icono/localización.
- GKBSoftKeyboardFragmentView.layoutSubviews: reconstruido a nivel de fuente; falta compilarlo y validar los stubs/filas en dispositivo.
- GKBSoftKeyboardViewWithFixedLayout.layoutSubviews: reconstrucción parcial; faltan otras ramas de frames/constraints.
- GKBMenuKeyboardView.configureForLanguageCount:shouldShowOneHandMode:width:height:.
- GKBSelectorPopupView.populateContent y resolveLayout: mapeo final de arrays de labels/icons y cálculo del frame/offset con límites de ventana.
- Confirmar que los PNG de Icons8 sean de la familia Plumpy y su licencia; todavía no están asignados a teclas.
- Mapear Shift/Delete/Return por definiciones reales y validar todos los layouts/idiomas.

## Build y entrega
- El workflow .github/workflows/gboard-grimoire-build.yml es exclusivamente manual (workflow_dispatch), sin trigger de push.
- No se lanzó compilación durante este avance.
- Theos compila únicamente Injected.m; las reconstrucciones .mm son código de referencia y no forman parte del target.
- No hay dylib compilado, IPA firmada ni pruebas confirmadas en iPhone.
- package-ipa.sh prepara una IPA sin firma y requiere firma con perfiles/entitlements compatibles antes de instalar.

## Fuentes permitidas
- Base funcional: Keyboard.ipa, únicamente.
- Recursos: Grimoire-v1.1.12.ipa, únicamente.
- Grafito-UIKit-26fc0a5.ipa: excluido de código, recursos y dependencias.

La rama ya tiene una base de reconstrucción mucho más amplia, pero **todavía no es una IPA lista para instalar**.
