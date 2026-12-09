-- Solo lectura. Confirmar en VPS antes de instalar/ejecutar rutinas de compra.
SELECT @@hostname AS servidor,VERSION() AS version_mysql,CURRENT_USER() AS cuenta;
SELECT EVENT_OBJECT_TABLE,TRIGGER_NAME,ACTION_TIMING,EVENT_MANIPULATION,ACTION_STATEMENT
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA='bd_test' AND EVENT_OBJECT_TABLE IN (
 'tb_products','tb_carts','tbd_cart_items','tb_orders','tb_buyer_orders','tbd_order_items',
 'tb_payments','tb_payment_transaction','tb_shipments','tb_returns','tbd_return_items',
 'tb_order_cancellations','tbd_cancellation_items','tb_refunds'
) ORDER BY EVENT_OBJECT_TABLE,ACTION_TIMING,EVENT_MANIPULATION;
SELECT TABLE_NAME,ENGINE FROM information_schema.TABLES
WHERE TABLE_SCHEMA='bd_test' AND TABLE_TYPE='BASE TABLE' ORDER BY TABLE_NAME;
SELECT ROUTINE_NAME,SECURITY_TYPE FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA='bd_test' AND ROUTINE_NAME IN ('p04_preparar_compra','p04_finalizar_compra');
