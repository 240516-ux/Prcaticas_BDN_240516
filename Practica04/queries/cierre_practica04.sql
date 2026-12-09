-- Solo lectura. Revisar resultados existentes; no repite compras.
USE bd_test;
SELECT ID, order_code, order_status FROM tb_orders
WHERE order_code IN ('P04-240516-C1','P04-240516-C2','P04-240516-C3','P04-240516-C4','P04-240516-C5')
ORDER BY order_code;

-- Debe devolver al menos una categoria compartida por los tres productos de C3.
SELECT c.category_ID, COUNT(DISTINCT i.product_ID) AS productos_misma_categoria
FROM tb_orders o JOIN tb_buyer_orders b ON b.order_ID=o.ID
JOIN tbd_order_items i ON i.seller_order_ID=b.ID
JOIN tbd_products_categories c ON c.product_ID=i.product_ID AND c.status=b'1'
WHERE o.order_code='P04-240516-C3'
GROUP BY c.category_ID HAVING COUNT(DISTINCT i.product_ID)=3;

SELECT o.order_code, COUNT(DISTINCT i.product_ID) AS productos,
COUNT(DISTINCT i.provider_ID) AS proveedores, MIN(i.quantity) AS minimo, MAX(i.quantity) AS maximo
FROM tb_orders o JOIN tb_buyer_orders b ON b.order_ID=o.ID
JOIN tbd_order_items i ON i.seller_order_ID=b.ID
WHERE o.order_code IN ('P04-240516-C1','P04-240516-C2','P04-240516-C3','P04-240516-C4','P04-240516-C5')
GROUP BY o.order_code ORDER BY o.order_code;

-- Tipo dependiente y longitud, sin mostrar cuentas completas.
SELECT m.label, t.code, CHAR_LENGTH(m.provider_method_ref) AS longitud_referencia, m.coupon_available
FROM tbd_user_payment_methods m JOIN tbc_payment_methods_types t ON t.ID=m.payment_method_type_ID
WHERE m.provider='P04_240516_SIMULADO' ORDER BY m.ID;

SELECT o.order_code, p.amount, p.payment_status, p.payment_channel,
t.transaction_type,t.transaction_status,t.rejection_reason
FROM tb_orders o LEFT JOIN tb_payments p ON p.order_ID=o.ID
LEFT JOIN tb_payment_transaction t ON t.payment_ID=p.ID
WHERE o.order_code IN ('P04-240516-C1','P04-240516-C2','P04-240516-C3','P04-240516-C4','P04-240516-C5')
ORDER BY o.order_code,p.ID,t.ID;

SELECT ID,current_stock FROM tb_products WHERE ID=16514;
