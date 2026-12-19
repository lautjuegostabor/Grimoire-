# Auditoría verificada de Keyboard.ipa

## Resultado

La extracción completa de archivos de `Keyboard.ipa` está realizada localmente y fue comparada contra el ZIP original, entrada por entrada.

- IPA: `Keyboard.ipa`
- SHA-256: `9f7184c873b2e6ade8affca3ecab328135cb14e92152db74dfe48d116c605f3d`
- Entradas ZIP totales: 3.633 (incluye directorios).
- Archivos regulares: 2.051.
- Tamaño descomprimido de los archivos: 74.457.729 bytes.
- Prueba CRC del ZIP: correcta.
- Archivos extraídos: 2.051.
- Rutas faltantes: 0.
- Diferencias de tamaño: 0.
- Archivos extra no pertenecientes al IPA: 0.

La comparación se realizó entre cada ruta del IPA y el árbol extraído localmente; no fue una estimación basada en el número de archivos.

## Estructura principal

- Aplicación: `Payload/Gboard.app`
- Bundle ID de aplicación: `com.google.keyboard`
- Versión incluida en este IPA: `2.3.19 (444584732)`
- Extensión de teclado: `Payload/Gboard.app/PlugIns/Gboard.appex`
- Bundle ID de la extensión: `com.google.keyboard.KeyboardExtension`
- Ejecutable de la extensión: `Gboard`
- Archivos dentro de `Gboard.appex`: 801
- Tamaño del ejecutable de extensión: 24.200.408 bytes

## Ubicación de la extracción comprobada

El árbol completo está en el entorno de trabajo en:

`/mnt/data/ipa_work/gboard/Payload/Gboard.app/`

El análisis de metadatos, símbolos y desensamblado está separado en:

`/mnt/data/gboard_re/`

## Qué significa para esta rama

El árbol completo ha sido extraído y verificado localmente. **No se debe confundir esa extracción con la publicación de los 2.051 archivos binarios dentro de GitHub**: la rama contiene el código de modificación y documentos técnicos, no una copia completa del IPA desplegada en el repositorio.

El código original de Google no se recupera automáticamente al extraer un IPA. El archivo `GKBSoftKeyboardFragmentView.reconstructed.mm` es una reconstrucción/pseudocódigo basada en metadatos Objective-C y desensamblado, no el fuente original.

## Separación de fuentes

- `Keyboard.ipa` es la única base funcional del teclado.
- Los recursos añadidos al rediseño, como Volte Rounded e iconos, se toman de Grimoire.
- No se importa ni se utiliza contenido de Grafito en esta implementación.
