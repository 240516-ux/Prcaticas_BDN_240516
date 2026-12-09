-- Caso 3: 3 productos existentes de una categoria, Casa Papas, Spin,
-- pago unico total, cancelacion de una partida completa, reembolso y entrega.
-- AppWeb/AppMobile; detener ejecucion al primer error. Misma sesion.
-- TODO: pendiente de definicion: user_id propio, domicilio y cuenta simulada Spin.
USE bd_test;
SET @p04_entrada=NULL; -- Sustituir por JSON_OBJECT(...) con datos propios.
SET ROLE user_not_registered;
CALL p04_preparar_compra(3,@p04_entrada);
SET ROLE buyer;
CALL p04_finalizar_compra();
-- Si falla: ROLLBACK; SET @p04_lista=0;
