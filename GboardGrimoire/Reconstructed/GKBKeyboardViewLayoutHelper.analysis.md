# GKBKeyboardViewLayoutHelper — clase adyacente detectada en auditoría

Runtime metadata: 25 métodos de instancia. No estaba incluida en la primera lista de clases reconstruidas.

Sus métodos administran las vistas header/body/promo, el holder del teclado, sus constraints y el modo de una mano:
- `setSuperView:`, `setHeaderView:`, `setBodyView:`, `setPromoView:`
- `switchToOneHandMode`, `closeOneHandMode`, `changeModeForOrientation:`
- `setButtonStates:`, `setKeyboardHolder:`
- `updateLayoutConstraintForView:inViewHolder:`, `createSidePanel`, `resetHolderConstraints`
- `createButtonWithIcon:`, `switchToFullMode`, `switchToType:`, `switchOneHandModeDirection`, `resetIconForDirection`
- getters/setters para delegate, superView, headerView, bodyView, promoView y keyboardHolder.

No se agregaron reemplazos para estas funciones. El original de Gboard sigue gestionando el modo de una mano y los cambios de orientación. Se registra aquí para que la auditoría estructural no lo confunda con una clase inexistente o reconstruida.
