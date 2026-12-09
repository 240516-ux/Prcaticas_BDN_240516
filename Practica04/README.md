# Práctica 04 · Procesos de simulación de compra

**Alan Cruz Baltazar · 240516 · Grupo 7A**

Implementación para el esquema propio `bd_test`. Se consultó como referencia la rama `Practica04` de RodriguezBJLuis/Practicas_BDN_240480, commit `2c5cfe1`; no se modificó ese repositorio ni se importaron sus datos. Aquí se conservan los nombres propios: `tb_users.nick`, `tb_products.name`, `tbd_cart_items` y la relación de proveedor `tbd_products_users_providers.user_ID`.

## Estado comprobado al cierre de la ejecución

Los cinco casos se ejecutaron manualmente por el alumno en el VPS, en `bd_test`, mediante `AppWeb@localhost`. Los resultados se contrastaron con consultas y capturas compartidas en el chat; el agente no ejecutó las compras remotamente. Véase [el registro de resultados](evidencias/resultados_vps.md).

- Órdenes 2–5: `Delivered`; orden 6: `Canceled` por falta de inventario.
- Roles `user_not_registered` y `buyer`, procedimientos INVOKER y tres columnas de soporte instalados. El cambio de rol se verificó en la sesión de AppWeb.
- Respaldo privado previo generado y comprobado por tamaño y cierre del dump; no se probó su restauración ni se publica el archivo.
- Cinco pruebas unitarias y cinco simulaciones SQL locales previas: correctas. La evidencia local sigue identificada como local y el cliente Python no se utilizó para las compras del VPS.
- Lectura previa del catálogo: 7,506 usuarios y 22,007 productos; no representa un conteo posterior a las compras.

## Casos

| Caso | Flujo implementado | Resultado esperado |
| --- | --- | --- |
| 1 | Usuario nuevo, cinco productos con cantidades distintas, domicilio propio, débito ficticio, autorización y captura | Un pago cobrado y entrega simulada |
| 2 | Usuario existente, diez productos aleatorios, cantidades 1–5, domicilio de trabajo, seis parcialidades, cinco autorizaciones y rechazo de la sexta, reclamación y reemplazo | Cinco pagos cobrados, uno fallido y envío adicional |
| 3 | Tres productos de una categoría, cantidades dentro de 1–10, Casa Papas, Spin, cancelación de un renglón y reembolso | Total ajustado y entrega de lo restante |
| 4 | Tres productos del mismo proveedor, cantidades 1–3, SPEI, entrega fallida y recolección | Entrega final e instrucciones de recolección |
| 5 | Una partida cuya cantidad supera las existencias, cupón, cancelación y liberación del cupón | Sin cobro, sin envío y sin descuento de inventario |

Las cuentas de pago son exclusivamente ficticias. Las fechas mensuales son simuladas. No se efectúan pagos bancarios ni entregas físicas. Se conserva Spin/SPEI como instrumento y `tb_payments.payment_channel` registra efectivo en los casos 3 y 4. Los pagos autorizados incorporan una captura y terminan en Paid; la sexta cuota del caso 2 permanece Failed.

## Archivos y orden de trabajo

1. `queries/verificacion_previa.sql`: identidad, estructura, inventario, proveedores y categorías.
2. `queries/revision_triggers_compra.sql`: revisar que los triggers no dupliquen descuentos de stock o ajustes.
3. Crear un respaldo completo en almacenamiento privado y verificarlo; no incorporarlo al repositorio.
4. `migrations/01_pagos_rechazos_cupon.sql`: motivo de rechazo, disponibilidad de cupón y canal de pago. El DDL tiene confirmación implícita.
5. `migrations/03_metodo_debito_caso1.sql` y `04_metodos_restantes.sql`: solo tras contrastar los tipos existentes.
6. `scripts/00_rutinas_casos.sql`: instala los dos procedimientos INVOKER. Si ya existen, revisar su definición antes de reinstalar; no se eliminan automáticamente.
7. `migrations/02_permisos_casos.sql`: administrador con capacidad de conceder permisos. La asignación a cuentas reales debe hacerse después de comprobar User/Host; no cambia contraseñas.
8. Ejecutar como AppWeb/AppMobile una sola variante por caso: scripts Workbench `caso1.sql` a `caso5.sql`, o el cliente Python. No ejecutar ambas para producir la misma compra.
9. Revisar `queries/verificacion_resultados.sql` por código único de orden.

## Variante Python

```powershell
python -m pip install -r Practica04/requirements.txt
python Practica04/scripts/simular_compra.py 1 RUTA_PRIVADA/parametros-caso1.json --host HOST_CERTIFICADO --port 40517 --user AppWeb --ssl-ca RUTA_PRIVADA/ca.pem --evidence-dir RUTA_PRIVADA/evidencias
```

Completar una copia privada de `parametros.ejemplo.json`, retirar `_example` y utilizar usuarios y productos existentes. Caso 1 crea únicamente el usuario ficticio de la compra. Casos 2–5 requieren un ID activo real del laboratorio. La contraseña MySQL se solicita en forma interactiva. El cliente exige TLS y comprueba `bd_test`, versión 8.4 y cuenta de aplicación antes de escribir.

El código de orden es único. Ante errores se ejecuta ROLLBACK; ante éxito se comprueba el resultado antes del COMMIT. El JSON/HTML generado contiene el resumen confirmado, no contraseñas ni la cuenta de pago completa. La evidencia local o un mock no se etiqueta como resultado del VPS.

## Verificación local

```powershell
python -m unittest discover -s Practica04/tests -v
```

Las pruebas unitarias no se conectan al VPS. Los datos sintéticos de prueba no se cargan al servidor de la práctica. Los scripts no crean productos de relleno ni modifican el esquema `bd_test_alan`.
