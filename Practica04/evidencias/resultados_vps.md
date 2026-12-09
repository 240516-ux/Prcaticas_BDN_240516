# Resultados de ejecución en VPS · Práctica 04

Alan Cruz Baltazar · 240516

Ejecuté las simulaciones y las consultas de verificación en el VPS durante el 8 y 9 de diciembre de 2026 (hora de México). En este registro presento los resultados obtenidos. Las fechas internas del servidor pueden diferir por zona horaria.

Esquema: `bd_test`. Contenedor del daemon de sistema: `dade5bd5de07`, MySQL 8.4.13. Cuenta de las simulaciones: `AppWeb@localhost`. Los números de cuenta usados son ficticios.

| Caso | Código | ID orden | Importe inicial | Estado final | Comprobaciones observadas |
| --- | --- | --- | --- | --- | --- |
| 1 | P04-240516-C1 | 2 | 1500.00 | Delivered | Cinco productos, cantidades 1–5; pago único Paid, Authorization y Capture Success; envío Delivered. |
| 2 | P04-240516-C2 | 3 | 3500.00 | Delivered | Diez productos, cantidades 1–5; cinco cuotas Paid de 583.33 y una Failed de 583.35 por límite excedido de crédito; devolución Completed por daño y envío REEMPLAZO Delivered. |
| 3 | P04-240516-C3 | 4 | 600.00 | Delivered | Tres productos con cantidades 1, 2 y 3; cancelación Completed de una unidad; subtotal vigente 500.00; pago 600.00 en efectivo asociado a Spin; reembolso 100.00 Paid; Casa Papas y envío Delivered. |
| 4 | P04-240516-C4 | 5 | 600.00 | Delivered | Tres productos en una suborden de proveedor, cantidades 1–3; pago 600.00 Paid en efectivo asociado a SPEI; Casa con instrucciones de ausencia del destinatario y recolección; envío Delivered. |
| 5 | P04-240516-C5 | 6 | 100.00 | Canceled | Cancelación Completed por falta de inventario, una unidad; cupón ID 6 disponible nuevamente (1); cero pagos y cero envíos. |

## Preparación y recuperación del caso 5

El primer intento falló antes de crear la orden: no existía un producto activo con proveedor activo y stock entre 0 y 4, condición que requiere la rutina para solicitar entre 1 y 5 unidades sin inventario suficiente. La consulta de órdenes devolvió Empty set.

Para preparar la condición de prueba guardé el stock del producto 16514 (15 unidades), lo cambié temporalmente a cero y confirmé el cambio. Después ejecuté el caso 5, que solicitó una unidad y canceló la orden. Finalmente restauré el stock a 15 y comprobé las existencias y el estado Canceled de la orden 6. La falta de inventario fue una condición preparada para esta simulación.

## Alcance de las comprobaciones

La consulta final mostró exactamente los códigos C1–C5 con IDs 2–6: cuatro Delivered y uno Canceled. Son operaciones simuladas, sin cobros bancarios ni entregas físicas. El importe inicial del caso 3 precede al reembolso; el del caso 5 no representa un cobro.

La rutina selecciona los tres productos del caso 3 mediante una categoría común. La comprobación adicional por consulta de esa categoría queda pendiente. Verifiqué los roles mediante CURRENT_ROLE en la sesión; los triggers existentes registran el actor, pero no guardan el rol activo (actor_roles NULL).

Comprobé el respaldo privado previo por su tamaño y el cierre del dump. No realicé una prueba de restauración. Este registro no incluye credenciales, hashes ni respaldos de la base de datos.

## Archivos para entrega y comprobacion

Los scripts `scripts/caso1.sql` a `caso5.sql` contienen parametros ficticios concretos para los cinco escenarios y mantienen los codigos ya ejecutados. Son referencias de la simulacion: no deben repetirse sobre las ordenes existentes. El hash de registro se genera al ejecutar y no es el hash almacenado originalmente. Los textos descriptivos de domicilio se normalizan; los destinatarios, etiquetas, usuarios y referencias ficticias conservan los utilizados.

`queries/cierre_practica04.sql` permite revisar las ordenes existentes, categoria compartida, proveedor, cantidades, tipos de pago y transacciones sin crear compras. Incluí la consulta adicional de categoría para completar su comprobación en el VPS; todavía no la he ejecutado.

Antes de las compras consulté el catálogo: tenía 7,506 usuarios y 22,007 productos. Para los casos 2–5 utilicé usuarios existentes y conservé ese catálogo de productos. Los estados de atencion se representan con Preparing/Accepted y finalmente Delivered, o Canceled para inventario insuficiente.
