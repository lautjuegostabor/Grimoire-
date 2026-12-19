# GKBMenuItemSoftKeyView — reconstrucción ARM64 parcial

Clase de elemento del menú de idioma/ajustes. La reconstrucción fuente está en `GKBMenuItemSoftKeyView.reconstructed.mm`. No es código original de Google.

## Métodos reconstruidos

| Selector | IMP | Comportamiento reconstruido |
|---|---:|---|
| `awakeFromNib` | `0x1002714a4` | Llama a super e inicializa los cuatro offsets guardados (image leading/trailing y divider leading/trailing) con el sentinel `0xc0c3000088000000` = `-9728.004150390625`. |
| `reset` | `0x10027151c` | Deja visible topDivider, oculta trailing/bottom divider, desactiva la constraint de alto temporal, restaura la constraint original del checkmark y repone los offsets guardados que ya no sean sentinel. |
| `configureAsFirstColumnItemWithHeight:` | `0x100271810` | Desactiva backgroundImageViewBottomConstraint, crea una height constraint igual al argumento sobre backgroundImageView, la almacena y la activa. |
| `configureAsFirstColumnItem` | `0x1002718fc` | Captura una sola vez los offsets originales de imageViewTrailing y topDividerTrailing, los pone a 0 y muestra trailingDivider. |
| `configureAsSecondColumnItemWithHeight:` | `0x100271a60` | Misma secuencia de constraints de altura que la variante de primera columna. |
| `configureFirstColumnCheckmarkTrailingConstraint` | `0x100271c54` | Guarda la constraint original si aún no existe; sustituye la constraint activa por checkmark.trailing = topDivider.trailing - 10. |
| `configureSecondColumnCheckmarkTrailingConstraint` | `0x100271de8` | Igual que la anterior, con offset -20. |
| `configureFirstSecondColumnItem` | `0x100271f7c` | Oculta topDivider. |
| `configureLastSecondColumnItem` | `0x100271fc0` | Muestra bottomDivider. |

Los wrappers del padre `GKBMenuKeyboardView` ya recorren los elementos hijos y envían estos selectores a cada `GKBMenuItemSoftKeyView`.

## Estado

Las nueve rutinas anteriores tienen reconstrucción fuente. Los demás métodos (incluidos accessors de las propiedades de constraints y otras variantes de layout) continúan en el binario original. Esta clase se conserva como referencia analítica y no se añade al target Theos; falta compilar el código de referencia y contrastarlo en dispositivo.
