-- Caso 5: producto existente con stock entre 0 y 4; pide stock+1 (maximo 5).
-- Cancela por inventario, sin cobro ni envio, y deja reutilizable el mismo cupon.
-- AppWeb/AppMobile; detener ejecucion al primer error. Misma sesion.
-- TODO: pendiente de definicion: user_id propio, domicilio y referencia del cupon simulado.
USE bd_test;
SET @p04_entrada=NULL; -- Sustituir por JSON_OBJECT(...) con datos propios.
SET ROLE user_not_registered;
CALL p04_preparar_compra(5,@p04_entrada);
-- No hay pago en el caso 5: no se activa buyer.
CALL p04_finalizar_compra();
-- Si falla: ROLLBACK; SET @p04_lista=0;
