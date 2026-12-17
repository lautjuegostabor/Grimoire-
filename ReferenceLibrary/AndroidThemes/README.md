# Biblioteca privada de temas Android

Colección de referencia para Grimoire. No forma parte de la app ni de sus recursos de compilación. Conservar el repositorio privado. No redistribuir ni incorporar recursos de terceros sin revisar sus licencias y permisos. No ejecutar archivos DEX, bibliotecas nativas ni APK archivados.

## Inventario preparado el 16/12/2026

| Colección | Archivo original | Entradas originales | Copias descifradas | XML binarios convertidos |
|---|---|---:|---:|---:|
| OxygenCustomizer | Status.zip | 9462 | 0 | 1911 |
| Forlorn 1.5.1 | soymuybuenoagregado.apk | 719 | 125 | 214 |
| SimpleMbah | Simplembah.apk | 2700 | 0 | 203 |
| Simplifi 2.1 | Simplifi.apk | 1682 | 1173 | 254 |
| Iconify 7.3.0 FOSS | Iconify.v7.3.0.Foss.apk | 13535 | 0 | 2340 |
| AnotherTheme 1.9 | AnotherTheme-v1.9.apk | 7518 | 6695 | 522 |
| Total | 6 fuentes | 35616 | 7993 | 5444 |

Se conservan los originales, duplicados, estados, variantes de resolución, fuentes, configuraciones, imágenes y XML. Los 17 archivos .enc de Forlorn que no se descifraron se conservan intactos. Cinco XML de Simplifi presentan advertencias de parseo y conservan sus bytes originales y copias descifradas. La conversión AXML es auxiliar, con referencias numéricas; el binario original es la fuente autoritativa.

## Estado de almacenamiento

La biblioteca completa está referenciada en [Release android-themes-v1](https://github.com/lautjuegostabor/ClearControl/releases/tag/android-themes-v1). Se verificó mediante la API de GitHub que los 11 ZIP y los cuatro índices están enlazados en la descripción de la Release (no en Assets). Los 11 ZIP locales pasan las comprobaciones CRC y sus SHA-256 coinciden con la tabla de este documento. La integridad de los binarios remotos todavía no pudo verificarse porque el conector no admite descargas de estos adjuntos. Existe además una copia en la Biblioteca de ChatGPT, con el nombre `Grimoire_Biblioteca_Android.zip` (167797753 bytes), localizable por nombre en futuras conversaciones. Para consultar la colección sin descargar toda la Release, usar esa copia de Biblioteca. No se requiere compilar Grimoire.

Cada ZIP es independiente. Extraer en una misma carpeta para reconstruir el árbol por colección, con `original/` y `decodificado/`. `manifest.json` contiene tamaños y hashes SHA-256; `inventario.tsv` identifica cada entrada; `temas.tsv` indexa grupos y paquetes objetivo. `Catalogos_y_Sye` contiene láminas anteriores y archivos Sye complementarios. Para buscar un diseño, consultar primero el catálogo visual, después el índice de tema y por último el XML/PNG original. No modificar geometrías ni asumir que nombres iguales acreditan autoría.

## Archivos esperados (SHA-256)

| ZIP | SHA-256 |
|---|---|
| OxygenCustomizer_01.zip | c5a989374c092cec90ce7fdec0c23017002242e55d6aed3e040a2818e0743acb |
| OxygenCustomizer_02.zip | 1883bc8730c007cb019f93256969ec7c40181ebd8463ab324c52e94c718d8fa8 |
| OxygenCustomizer_03.zip | 245d4635e681d89f2a3b55dbb6a54306047de5e161a865de2e8a7497254b8bf1 |
| Forlorn_1.5.1_01.zip | 4e22291d0fcc2007b55996f1ae247a346e67ff36e0e49202e2c2aea060911113 |
| SimpleMbah_01.zip | 73a75e056f17d2a0cc1d41afc730e80ce444238806a64bab3170d8820bb88235 |
| Simplifi_2.1_01.zip | 76f3e33edd37b1cb2f13c0ece8d742beaaef4a074c3347d90bce6aabec575315 |
| Iconify_7.3.0_FOSS_01.zip | 64000229f74a3d9f329ba8e949b7aa579973f78f7da485aeee20df8bf04ceaab |
| Iconify_7.3.0_FOSS_02.zip | 2e3990f5354f2a7c0b91622faaa0ba544c99ee37fe296aad8d72807f93580d83 |
| AnotherTheme_1.9_01.zip | 7adcc163d5a70a109f8fa98945918bf7fe0c0184ae36c7de8c564270497b4f07 |
| Catalogos_y_Sye_01.zip | 7c8942128ee1177ad5b3965ed7acb9b391d445d64a3f4493a73f6e9adf5198db |
| Catalogos_y_Sye_02.zip | 87d24892db4f84fd97e543026099b19123c71f197dd206e3aef6964cfe2905b1 |
