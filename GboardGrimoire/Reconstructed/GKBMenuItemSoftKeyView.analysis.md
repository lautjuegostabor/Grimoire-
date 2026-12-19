# GKBMenuItemSoftKeyView — auditoría ARM64

Runtime metadata: 32 métodos de instancia.

El archivo `Injected.m` aplica la superficie carbón y el estilo de divisores/checkmark al elemento de menú, pero no reemplaza la lógica original de configuración.

Métodos originales identificados:
- `awakeFromNib` — IMP `0x1002714a4`.
- `reset` — IMP `0x10027151c`.
- `configureAsFirstColumnItemWithHeight:` — IMP `0x100271810`.
- `configureAsFirstColumnItem` — IMP `0x1002718fc`.
- `configureAsSecondColumnItemWithHeight:` — IMP `0x100271a60`.
- `configureFirstColumnCheckmarkTrailingConstraint` — IMP `0x100271c54`.
- `configureSecondColumnCheckmarkTrailingConstraint` — IMP `0x100271de8`.
- `configureFirstSecondColumnItem` — IMP `0x100271f7c`.
- `configureLastSecondColumnItem` — IMP `0x100271fc0`.
- Los restantes son getters/setters de backgroundImageView, divisores, checkmark y constraints.

La rutina `awakeFromNib` conserva offsets geométricos originales para image/dividers/checkmark. La rutina de tema excluye explícitamente `GKBMenuItemSoftKeyView` del estilizado genérico de keycaps para no sobrescribir el fondo especial del menú.
