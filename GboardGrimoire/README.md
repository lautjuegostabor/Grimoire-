# Gboard Grimoire UI — implementación inicial

Este directorio contiene el código de una modificación visual pensada para cargarse dentro de la extensión original de Gboard. No crea otro teclado ni reemplaza su lógica de entrada.

## Base funcional

`Keyboard.ipa` es la única base funcional del teclado. La extensión que se modifica es `Payload/Gboard.app/PlugIns/Gboard.appex`, cuyo ejecutable original se llama `Gboard`.

La extracción completa del IPA está verificada localmente. Consultar [KEYBOARD_IPA_EXTRACTION.md](KEYBOARD_IPA_EXTRACTION.md) para los datos exactos, los hashes y el resultado de la comparación entrada por entrada.

## Recursos visuales

Los recursos de tipografía e iconos previstos para esta implementación se extraen de `Grimoire-v1.1.12.ipa`.

- `VolteRounded-Bold.ttf`: se identificó en `GrimoireWidgetsExtension.appex` y se verificó que la copia local coincide byte por byte con el archivo del IPA de Grimoire.
- El audit de Grimoire enumera 44 PNG atribuidos a Icons8. Todavía no se afirma que todas las imágenes correspondan a la familia Plumpy.

Los binarios de recursos todavía no están incorporados en este directorio de GitHub. La ruta local verificada de la fuente es `/mnt/data/gboard-grimoire-implementation/Resources/VolteRounded-Bold.ttf`.

## Código presente

- `Injected.m`: hooks Objective-C para aplicar estilos después de la creación y el layout de las vistas de teclas.
- `Makefile`: objetivo de compilación Theos para generar la biblioteca dinámica.
- `Reconstructed/GKBSoftKeyboardFragmentView.reconstructed.mm`: pseudocódigo reconstruido a partir de metadatos y desensamblado; no es el fuente original de Google.
- `KEYBOARD_IPA_EXTRACTION.md`: auditoría de extracción completa de la base Gboard.

## Estado real

El código fuente de la primera capa visual ya está en la rama, pero todavía no se ha compilado, enlazado al ejecutable de la extensión, firmado ni probado en un iPhone.

El paso de integración aún pendiente es incorporar la biblioteca al proceso de `Gboard.appex`, agregar la carga de la biblioteca al Mach-O de la extensión, incluir la fuente y los iconos en el bundle y volver a firmar la app y la extensión con una identidad y un perfil válidos. La firma original no sirve después de modificar el ejecutable.

Para compilar el módulo se requiere macOS, Theos y un SDK de iOS:

```sh
make
```

No considerar este estado como un IPA instalable hasta que se complete la integración y se verifiquen las funciones de escritura, retroceso, Shift, espacio, Return, predicción y cambio de idioma en un dispositivo.
