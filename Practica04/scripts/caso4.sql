-- Caso 4: 3 productos de un proveedor existente, SPEI, pago unico,
-- envio fallido por ausencia y entrega en punto de recoleccion.
-- AppWeb/AppMobile; detener ejecucion al primer error. Misma sesion.
-- TODO: pendiente de definicion: user_id propio, domicilio, punto y cuenta simulada SPEI.
USE bd_test;
SET @p04_entrada=NULL; -- Sustituir por JSON_OBJECT(...) con datos propios.
SET ROLE user_not_registered;
CALL p04_preparar_compra(4,@p04_entrada);
SET ROLE buyer;
CALL p04_finalizar_compra();
-- Si falla: ROLLBACK; SET @p04_lista=0;
