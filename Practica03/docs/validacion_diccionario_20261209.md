# Verificación del diccionario · 9 de diciembre de 2026

## Estructura

Documenté las tres columnas incorporadas en Práctica 04: `tb_payment_transaction.rejection_reason`, `tb_payments.payment_channel` y `tbd_user_payment_methods.coupon_available`. El diccionario, el CSV y el MERE contienen 25 tablas y 210 columnas. Se conservan 36 restricciones de clave foránea: 34 relaciones dibujadas y dos autorreferencias descritas en sus campos.

La base documental procede de la exportación propia del VPS del 11 de noviembre y de los cambios comprobados durante Práctica 04. No representa una exportación completa nueva del servidor. Los conteos del 13 de noviembre se conservan como históricos; no se presentan como conteos posteriores a las compras. La consulta `queries/conteos_diccionario_vps.sql` permite obtener otra medición completa con COUNT(*).

## Navegación del diccionario

Comprobé en Chrome las pantallas de 1440×900 y 390×900: menú izquierdo en escritorio, menú superior plegable en móvil, búsqueda de tablas, búsqueda de campos, filtro de módulo, apertura de tablas y restauración de filtros. Las 25 tablas y las 210 columnas están disponibles sin desbordamiento horizontal de la página. Revisé las capturas de ambas pantallas.

## Diagramas de Archify

La vista enfocada `diagramas/pagos_cupones.html` contiene siete tablas con todos sus campos, los tres campos nuevos y sus relaciones. Pasó las verificaciones de estructura, artefacto, procedencia y navegador. Revisé visualmente la captura de escritorio en tema oscuro.

El MERE completo también está actualizado y pasó la validación estructural y de artefacto. Su vista panorámica no supera la comprobación automática de legibilidad y altura en las pantallas menores: el texto mínimo medido es aproximadamente 5 px en 1440×900. Por eso el menú señala que requiere zoom y ofrece por separado la vista enfocada de pagos. No se retiraron columnas para reducir el mapa.

## Alcance

Conservé el generador y su plantilla para regenerar el diccionario. No modifiqué la base de datos durante esta actualización. No utilicé contenido ni archivos de otro diccionario.
