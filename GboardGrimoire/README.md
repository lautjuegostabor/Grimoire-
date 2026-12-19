# Gboard Grimoire UI — primera implementación runtime

Este directorio ya contiene **código de modificación para la extensión original de Gboard**. No es un teclado nuevo ni una app de reemplazo. El módulo `GboardGrimoire.dylib` se carga en el proceso de `Gboard.appex` y cambia la presentación de las vistas de tecla que ya crea Gboard; no reemplaza sus objetos de entrada ni su lógica de escritura.

## Fuentes respetadas

- `Keyboard.ipa`: única base funcional. Las clases y selectores enganchados se verificaron en sus metadatos Objective-C: `GKBSoftKeyView`, `GKBSoftKeyboardView`, `GKBSoftKeyboardFragmentView`, `setSoftKeyDef:`, `setIsHighlighted:`, `layoutSublayersOfLayer:` y `layoutSubviews`.
- `VolteRounded-Bold.ttf`: se toma exclusivamente de `Grimoire-v1.1.12.ipa` (`GrimoireWidgetsExtension.appex`). Esta rama no incorpora recursos ni binarios de Grafito.
- `Icons8-Audit-Candidates/`: 44 PNG enumerados por `ui-icons-audit.json` de `Grimoire-v1.1.12.ipa`. El audit los atribuye a Icons8, pero no acredita que todos sean de la familia Plumpy. No se los etiqueta como Plumpy sin confirmación visual/licencia.
- La imagen de referencia del usuario define la dirección: fondo carbón, teclas volumétricas oscuras, Shift violeta y retroceso coral.

## Implementado en `Injected.m`

- Interposición Objective-C mediante `method_exchangeImplementations`, sin requerir MobileSubstrate ni jailbreak por diseño.
- Estilo posterior a `setSoftKeyDef:` y al layout de Gboard.
- Teclas oscuras con esquinas continuas, borde y sombra; Shift violeta; retroceso coral; teclas de espacio/retorno separadas.
- Registro de la fuente Volte Rounded y aplicación a las etiquetas de tecla.
- Se conservan las instancias de tecla y sus acciones originales llamando al método original desde el método intercambiado.

## Compilación

Requiere macOS, Theos y SDK de iOS:

```sh
make
```

El resultado es una biblioteca dinámica para arquitectura arm64/arm64e. El recurso `Resources.tar.gz` del repositorio contiene `VolteRounded-Bold.ttf` y los 44 candidatos de iconos. Para obtener un IPA instalable hay que copiar la biblioteca en `Gboard.appex/Frameworks/GboardGrimoire.dylib`, extraer los recursos dentro de `Gboard.appex/Resources/`, agregar el `LC_LOAD_DYLIB` correspondiente al ejecutable `Gboard` de la extensión y volver a firmar todos los componentes con un perfil/certificado válido. La firma original deja de ser válida al modificar el Mach-O.

## Validación pendiente (no se afirma como hecha)

Este código ya está plasmado en el repositorio, pero aún no se ha compilado ni cargado en iOS. Este entorno no incluye Theos/Xcode ni un iPhone conectado. El primer test en dispositivo debe confirmar que los dos botones especiales exponen etiquetas detectables como Shift/Delete; si no, se mapearán por el código de acción de `GKBSoftKeyDef` obtenido en runtime. También deben probarse escritura, predicción, retroceso, shift, espacio, return, cambio de idioma y teclado numérico antes de generar el IPA final.
