# Auditoría local de integridad de fuentes

Comparación archivo por archivo entre cada entrada no-directorio de los IPA ZIP originales y los árboles extraídos localmente. Se comprobó existencia de ruta, tamaño y SHA-256; ambos ZIP pasaron `unzip -tq` sin errores de CRC.

| Archivo | SHA-256 del ZIP original | Archivos regulares | Coincidencias | Faltantes | Diferencias |
|---|---|---:|---:|---:|---:|
| `Keyboard.ipa` | `9f7184c873b2e6ade8affca3ecab328135cb14e92152db74dfe48d116c605f3d` | 2.051 | 2.051 | 0 | 0 |
| `Grimoire-v1.1.12.ipa` | `2b07f8dd8f0b8388d0a619c5c936189a6f854ebda4fda629c7afd822c449f5d3` | 266 | 266 | 0 | 0 |

SHA-256 de la fuente extraída Volte Rounded Bold: `b3d000f9cf04b72278c3194876de2abb62e302bd6d9acabacd936549c0a3e822`.

El font extraído se comparó byte por byte con `Resources/VolteRounded-Bold.ttf` del paquete de recursos. La extracción de Grafito quedó expresamente fuera del paquete de implementación.
