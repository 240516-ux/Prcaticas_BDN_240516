# Verificación del diccionario · 9 de diciembre de 2026

## Estructura

Documenté las tres columnas incorporadas en Práctica 04: `tb_payment_transaction.rejection_reason`, `tb_payments.payment_channel` y `tbd_user_payment_methods.coupon_available`. El diccionario, el CSV y el MERE contienen 25 tablas y 210 columnas. Se conservan 36 restricciones de clave foránea: 34 relaciones dibujadas y dos autorreferencias descritas en sus campos.

La base documental procede de la exportación propia del VPS del 11 de noviembre y de los cambios comprobados durante Práctica 04. La medición actual de filas se obtuvo el 9 de diciembre de 2026 a las 07:14:11 UTC mediante COUNT(*) sobre las 25 tablas. Suma 186,047 filas e incluye 7,507 usuarios, 7,501 perfiles, 22,007 productos y 93,079 entradas de auditoría. Los conteos de noviembre se conservan por separado como históricos.

## Navegación, resultados e imágenes

Las pruebas en Chrome comprueban pantallas de 1440×1000 y 390×1000: panel lateral completo desde el borde izquierdo en escritorio, menú desplegable sobre el contenido en móvil, búsqueda de tablas y campos, filtro por módulo y navegación entre los cinco casos y las tablas. No hay desbordamiento horizontal de la página.

El inventario muestra las cifras exactas de las 25 tablas. Cada tabla explica su participación en Práctica 04 y 16 incluyen proyecciones de resultados comprobados. Estas proyecciones no se presentan como exportaciones completas. La lista de deseos tiene cero registros en la medición actual.

Se incorporaron siete capturas originales propias de la ejecución en MySQL: seis capturas de comprobaciones por caso y la consulta final de órdenes. Cada captura tiene descripción, ampliación en un diálogo y acceso al archivo original. Las pruebas confirman que las siete imágenes cargan y que el visor se abre y se cierra. Las imágenes no se modificaron ni se generaron artificialmente. Se revisaron capturas de la interfaz en escritorio y móvil.

La verificación es reproducible con `node Practica03/tools/verificar_diccionario.mjs`; utiliza Chrome y la instalación local de Archify. El resultado se guarda en `.archify/diccionario-resultados-20261209/verificacion-navegador.json`.

## Diagramas de Archify

La vista enfocada `diagramas/pagos_cupones.html` contiene siete tablas con todos sus campos, los tres campos nuevos y sus relaciones. Pasó las verificaciones de estructura, artefacto, procedencia y navegador. Revisé visualmente la captura de escritorio en tema oscuro.

El MERE completo también está actualizado y pasó la validación estructural y de artefacto. Su vista panorámica no supera la comprobación automática de legibilidad y altura en las pantallas menores: el texto mínimo medido es aproximadamente 5 px en 1440×900. Por eso el menú señala que requiere zoom y ofrece por separado la vista enfocada de pagos. No se retiraron columnas para reducir el mapa.

## Alcance

Conservé el generador y su plantilla para regenerar el diccionario. No modifiqué la base de datos durante esta actualización. Las mediciones y las capturas corresponden a mi base `bd_test` y a mis órdenes C1–C5.

La consulta de categoría del caso 3 devolvió category_ID = 1 y productos = 3. Esta comprobación también se refleja en los resultados publicados.

## Revisión final de consistencia

Se contrastaron los nombres y los tipos de las 210 columnas entre metadatos documentados, CSV, MERE y explorador. Se revisaron las claves y referencias, la cobertura de los 25 conteos y los resultados de los cinco casos. Las listas de tablas de cada caso incluyen tanto las consultas al catálogo y usuarios como las escrituras de compra y su auditoría; no indican que se hayan insertado registros nuevos en todos esos catálogos.

El alcance del contraste con el servidor es la medición COUNT(*) del 9 de diciembre a las 07:14:11 UTC y las consultas de compra y categoría ejecutadas en el VPS. No se realizó una conexión nueva para extraer nuevamente todos los metadatos del servidor. El diccionario es documentación publicada de esos resultados, no una consulta en tiempo real.
