# Estado de entrega — 19 de diciembre de 2026

## Terminado en esta entrega
- Auditoría integral por ruta, tamaño y SHA-256: 2.051/2.051 archivos de Keyboard.ipa y 266/266 de Grimoire-v1.1.12.ipa.
- Módulo Objective-C de presentación para las vistas originales de Gboard, sin reemplazar el cálculo de layout, hit-testing ni acciones originales.
- Fuente Volte Rounded Bold y 44 PNG auditados como candidatos Icons8 procedentes únicamente de Grimoire.
- Análisis ARM64 del layout y de la selección/proximidad táctil.
- Scripts para compilación Theos y modificación/empaquetado de IPA en macOS.
- Grafito permanece excluido de código, recursos y dependencias.

## Bloqueos verificables
El entorno de trabajo no dispone de macOS, Xcode, SDK iOS ni Theos; tampoco se dispone de un certificado/perfil de aprovisionamiento del usuario ni de un iPhone conectado. Por tanto, no se pudo compilar la biblioteca, producir una IPA instalable, firmarla o probarla en dispositivo. El script de empaquetado genera expresamente una IPA sin firma.

El manifiesto de los 44 PNG permite atribuirlos a Icons8, pero no confirma que sean de la familia Plumpy ni acredita por sí solo derechos de redistribución. Se mantienen como candidatos auditados.

Los archivos `.reconstructed.mm` son reconstrucciones analíticas a partir del binario, no código fuente original de Google ni implementaciones probadas.
