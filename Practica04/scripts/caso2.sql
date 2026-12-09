-- Caso 2: usuario existente, 10 productos aleatorios, 6 mensualidades,
-- 5 autorizaciones y 1 rechazo, devolucion por dano y reenvio real en tablas.
-- AppWeb/AppMobile; detener ejecucion al primer error. Misma sesion en ambas llamadas.
-- TODO: pendiente de definicion: user_id propio, domicilio Trabajo y cuenta simulada.
USE bd_test;
SET @p04_entrada=NULL; -- Sustituir por JSON_OBJECT(...) con datos propios.
SET ROLE user_not_registered;
CALL p04_preparar_compra(2,@p04_entrada);
SET ROLE buyer;
CALL p04_finalizar_compra();
-- Si falla: ROLLBACK; SET @p04_lista=0;
