-- Caso 1: usuario nuevo, 5 productos, debito, pago unico y entrega.
-- Abrir con AppWeb/AppMobile. Detener ejecucion al primer error.
-- Completar una copia privada de parametros.ejemplo.json y pegar su JSON abajo.
-- TODO: pendiente de definicion: datos del usuario nuevo, domicilio y cuenta simulada.
USE bd_test;
SET @p04_entrada=NULL; -- Sustituir NULL por JSON_OBJECT(...) con tus datos.
SET ROLE user_not_registered;
CALL p04_preparar_compra(1,@p04_entrada);
SET ROLE buyer;
CALL p04_finalizar_compra();
-- Si una instruccion falla: ROLLBACK; SET @p04_lista=0;
-- Verificacion: abrir queries/verificacion_resultados.sql con el order_code usado.
