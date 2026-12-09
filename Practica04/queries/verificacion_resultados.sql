-- Elegir el codigo de una orden creada por simular_compra.py.
-- Tras ejecutar casoN.sql, @p04_codigo contiene su codigo en la misma sesion.
SET @p04_order_code = @p04_codigo;
-- Para revisar otra orden: SET @p04_order_code='TU_CODIGO_REAL';
SELECT ID, order_code, buyer_ID, order_status, address_ID
FROM bd_test.tb_orders WHERE order_code=@p04_order_code;

SELECT i.product_ID, i.provider_ID, i.quantity, i.unit_price, i.subtotal,
       s.fulfillment_status
FROM bd_test.tbd_order_items i
JOIN bd_test.tb_buyer_orders s ON s.ID=i.seller_order_ID
JOIN bd_test.tb_orders o ON o.ID=s.order_ID
WHERE o.order_code=@p04_order_code;

SELECT c.ID,c.reason,c.cancellation_status,i.order_item_ID,i.quantity
FROM bd_test.tb_order_cancellations c
JOIN bd_test.tb_buyer_orders s ON s.ID=c.seller_order_ID
JOIN bd_test.tb_orders o ON o.ID=s.order_ID
JOIN bd_test.tbd_cancellation_items i ON i.cancellation_ID=c.ID
WHERE o.order_code=@p04_order_code;

SELECT r.ID,r.reason,r.return_status,i.order_item_ID,i.quantity,i.item_condition
FROM bd_test.tb_returns r
JOIN bd_test.tb_buyer_orders s ON s.ID=r.seller_order_ID
JOIN bd_test.tb_orders o ON o.ID=s.order_ID
JOIN bd_test.tbd_return_items i ON i.return_ID=r.ID
WHERE o.order_code=@p04_order_code;

SELECT m.ID,m.label,m.coupon_available
FROM bd_test.tbd_user_payment_methods m
JOIN bd_test.tb_payments p ON p.user_payment_method_ID=m.ID
JOIN bd_test.tb_orders o ON o.ID=p.order_ID
WHERE o.order_code=@p04_order_code
UNION ALL
SELECT m.ID,m.label,m.coupon_available FROM bd_test.tbd_user_payment_methods m
WHERE m.ID=@p04_metodo AND @p04_caso=5 AND @p04_codigo=@p04_order_code;

SELECT p.ID, p.amount, p.payment_status, p.payment_channel, p.creation_date,
       t.transaction_type, t.transaction_status, t.rejection_reason,
       t.creation_date AS transaction_date
FROM bd_test.tb_payments p
JOIN bd_test.tb_orders o ON o.ID=p.order_ID
LEFT JOIN bd_test.tb_payment_transaction t ON t.payment_ID=p.ID
WHERE o.order_code=@p04_order_code
ORDER BY p.creation_date,t.ID;

SELECT s.ID,s.shipment_status,s.tracking_number,s.shipped_at,s.delivered_at
FROM bd_test.tb_shipments s
JOIN bd_test.tb_buyer_orders b ON b.ID=s.seller_order_ID
JOIN bd_test.tb_orders o ON o.ID=b.order_ID
WHERE o.order_code=@p04_order_code;

SELECT r.amount,r.reason,r.refund_status
FROM bd_test.tb_refunds r
JOIN bd_test.tb_payments p ON p.ID=r.payment_ID
JOIN bd_test.tb_orders o ON o.ID=p.order_ID
WHERE o.order_code=@p04_order_code;
