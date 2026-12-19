# Estado de reconstrucción — GKBSoftKeyboardFragmentView

Fuente: ARM64 del ejecutable `Payload/Gboard.app/PlugIns/Gboard.appex/Gboard` y su metadato Objective-C.

| Método | Estado | Evidencia |
|---|---|---|
| `initWithStyleDefination:fragmentDefination:styles:` | Reconstruido: super init, almacena tres objetos y llama a `createKeys` | IMP `0x10027e3b8` |
| `createKeys` | Reconstruido: recorre `linesArray` y `keysArray`, resuelve estilo por `styleName`, lee `viewClass` y crea la vista | IMP `0x10027ec34` |
| `createOneSoftKeyView:style:className:` | Reconstruido para `stubType == 0`: resuelve clase, instancia, oculta, asigna `keyPos` a restoration identifier/theme tag, desactiva autoresizing y agrega la subvista. `stubType` se lee del objeto de estilo. | IMP `0x10027eed8` |
| `resolveSize:basedOn:` | Fórmula exacta: `value > 1.0 ? value : value * basis` | IMP `0x10027f024` |
| `roundedRect:` | Redondea minX/minY/maxX/maxY por separado y reconstruye el CGRect | IMP `0x10027f038` |
| `layoutSubviews` | Flujo confirmado; fórmula geométrica aún sin cerrar | IMP `0x10027e4b0` |

## Tipos y selectores confirmados

La clase contiene `_styleDefinition` (`GKBKeyboardViewStyleDef`), `_keyboardDefinition` (`GKBKeyboardViewFragmentDef`) y `_styles` (`NSMutableDictionary`).

Los métodos inspeccionados acceden a `linesArray`, `keysArray`, `styleName`, `viewClass`, `stubType`, `keyPos`, `heightValue`, `leftValue`, `rightValue` y los cuatro valores de padding.

## Límite técnico

El archivo fuente asociado es una reconstrucción basada en desensamblado, no código original recuperado ni una implementación compilada y probada. `layoutSubviews` tiene varias ramas de geometría que todavía deben mapearse; no se debe sustituir la implementación original mientras esa fórmula siga incompleta.
