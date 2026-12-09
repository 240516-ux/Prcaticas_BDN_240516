-- Solo los tipos de pago solicitados por los casos 2 a 5.
-- Revisar catalogo en el VPS antes de aplicar. No agrega productos ni usuarios.
-- No sustituye tipos equivalentes existentes: confirmar sus codigos primero.
USE bd_test;
START TRANSACTION;
INSERT INTO tbc_payment_methods_types(code,description,status)
SELECT 'CREDIT_CARD','Tarjeta de credito',b'1'
WHERE NOT EXISTS(SELECT 1 FROM tbc_payment_methods_types WHERE code='CREDIT_CARD');
INSERT INTO tbc_payment_methods_types(code,description,status)
SELECT 'SPIN','Tarjeta digital Spin',b'1'
WHERE NOT EXISTS(SELECT 1 FROM tbc_payment_methods_types WHERE code='SPIN');
INSERT INTO tbc_payment_methods_types(code,description,status)
SELECT 'SPEI','Transferencia SPEI',b'1'
WHERE NOT EXISTS(SELECT 1 FROM tbc_payment_methods_types WHERE code='SPEI');
INSERT INTO tbc_payment_methods_types(code,description,status)
SELECT 'GIFT_COUPON','Cupon de regalo',b'1'
WHERE NOT EXISTS(SELECT 1 FROM tbc_payment_methods_types WHERE code='GIFT_COUPON');
COMMIT;
SELECT ID,code,description,status+0 AS activo FROM tbc_payment_methods_types ORDER BY ID;
