# Apariencia compuesta y controles Glummy
- Base: 1.1.10 desarrollo, rollback Negro c6fa8a1.
- Independientes: familia Plumpy/Favorites, tratamiento Pastel/Negro original, Wi-Fi negro/celeste/verde y tamaño normal/grande.
- Los seis valores históricos de preferencias se mantienen y las nuevas combinaciones se serializan de forma atómica en el mismo transporte de notificaciones. Favorites Blue antiguo conserva su migración histórica.
- Negro conserva el rollback solicitado; no reintroduce la recolorización monocromática rechazada. La elección del Wi-Fi principal no modifica los dos nuevos Glummy de color fijo.
- Glummy: originales AnotherTheme 1.9, grupo type2_(Signal)_Glummy, ic_wifi_signal_3.xml (01733) e ic_signal_cellular_4_4_bar.xml (01729). Trazos convertidos a contornos, capas coloreadas con paletas existentes. Escala fija 75.50312%. No se incluyen APK ni ejecutables.
- Los 29 identificadores preexistentes conservan acciones y códigos. Se agregan tres alias, con estado y recarga compartidos. El nombre de galería distingue variantes, la etiqueta de estado es Activado/Desactivado.
- Reducción de símbolos: 171 anteriores -> 147 planificados con los nuevos controles y combinaciones; se elimina la copia Small redundante.
- Sin compilación ni pruebas en dispositivo. Revisión de licencias de recursos de terceros pendiente antes de redistribuir.

### Optical sizing follow-up
The approved Sye v1 release remains the base. AirDrop alone uses the user-approved variant C (contrast): primary outer/inner arc, secondary outer segment and rounded triangle. Sye Wi-Fi alternate receives +20% linear scale, data alternate +8%; independent Glummy Wi-Fi/data controls receive +12% fixed linear scale. All other geometry, state routing, and palettes remain unchanged. Build authorized for 1.1.12 (65).
