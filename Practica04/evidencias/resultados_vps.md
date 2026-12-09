# Resultados de ejecución en VPS · Práctica 04

Alan Cruz Baltazar · 240516

Fuente: comandos ejecutados por el alumno y capturas compartidas en el chat durante el 8 y 9 de diciembre de 2026 (hora de México). Este registro transcribe resultados observados; no es una conexión independiente del agente al VPS. Las fechas internas del servidor pueden diferir por zona horaria.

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

Para construir esa condición de prueba se guardó el stock del producto 16514 (15 unidades), se cambió temporalmente a cero y se confirmó el cambio. Después se ejecutó el caso 5, que solicitó una unidad y canceló la orden. Finalmente se restauró el stock a 15; la consulta posterior confirmó tanto las 15 unidades como la orden 6 Canceled. Este cambio es preparación explícita de laboratorio, no una falta de inventario natural del catálogo.

## Alcance de las comprobaciones

La consulta final mostró exactamente los códigos C1–C5 con IDs 2–6: cuatro Delivered y uno Canceled. Son operaciones simuladas, sin cobros bancarios ni entregas físicas. El importe inicial del caso 3 precede al reembolso; el del caso 5 no representa un cobro.

La elección de categoría del caso 3 corresponde a la lógica de la rutina; no se recibió una consulta independiente de categoría en las capturas. Los roles se comprobaron mediante CURRENT_ROLE en sesión; los triggers existentes registran actor pero no guardan el rol activo (actor_roles NULL).

El respaldo privado previo fue comprobado por tamaño y cierre del dump. No se ejecutó una prueba de restauración. No se incluyen credenciales, hashes, ni respaldos de la base de datos en este registro.

## Archivos para entrega y comprobacion

Los scripts `scripts/caso1.sql` a `caso5.sql` contienen parametros ficticios concretos para los cinco escenarios y mantienen los codigos ya ejecutados. Son referencias de la simulacion: no deben repetirse sobre las ordenes existentes. El hash de registro se genera al ejecutar y no es el hash almacenado originalmente. Los textos descriptivos de domicilio se normalizan; los destinatarios, etiquetas, usuarios y referencias ficticias conservan los utilizados.

`queries/cierre_practica04.sql` permite revisar las ordenes existentes, categoria compartida, proveedor, cantidades, tipos de pago y transacciones sin crear compras. La consulta adicional de categoria se incluye para comprobacion; no se afirma haberla ejecutado remotamente.

El catalogo observado antes de las compras tenia 7,506 usuarios y 22,007 productos. Se utilizaron registros existentes; no se agregaron miles de usuarios o productos para aparentar una cantidad distinta. Los estados de atencion se representan con Preparing/Accepted y finalmente Delivered, o Canceled para inventario insuficiente.
