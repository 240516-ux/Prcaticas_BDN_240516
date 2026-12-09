-- Solo lectura. No ejecuta compras. Alan Cruz Baltazar, 240516.
USE bd_test;
SELECT o.ID,o.order_code,o.order_status,
 (SELECT COUNT(*) FROM tb_buyer_orders b JOIN tbd_order_items i ON i.seller_order_ID=b.ID WHERE b.order_ID=o.ID) productos,
 (SELECT COUNT(*) FROM tb_payments p WHERE p.order_ID=o.ID AND p.payment_status='Paid') pagos_cobrados,
 (SELECT COUNT(*) FROM tb_payments p WHERE p.order_ID=o.ID AND p.payment_status='Failed') pagos_fallidos,
 (SELECT COUNT(*) FROM tb_shipments s JOIN tb_buyer_orders b ON b.ID=s.seller_order_ID WHERE b.order_ID=o.ID) envios,
 (SELECT COALESCE(SUM(r.amount),0) FROM tb_refunds r JOIN tb_payments p ON p.ID=r.payment_ID WHERE p.order_ID=o.ID) reembolso
FROM tb_orders o WHERE o.order_code LIKE 'P04-240516-%' ORDER BY o.ID;

SELECT o.order_code,p.amount,p.payment_status,p.payment_channel,t.transaction_type,
 t.transaction_status,t.rejection_reason
FROM tb_orders o JOIN tb_payments p ON p.order_ID=o.ID
LEFT JOIN tb_payment_transaction t ON t.payment_ID=p.ID
WHERE o.order_code LIKE 'P04-240516-%' ORDER BY o.ID,p.ID,t.ID;
