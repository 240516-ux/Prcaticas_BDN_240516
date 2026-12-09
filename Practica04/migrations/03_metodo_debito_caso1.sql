-- Caso 1: unico tipo de pago requerido en este paso.
START TRANSACTION;
INSERT INTO bd_test.tbc_payment_methods_types (code, description, status)
SELECT 'DEBIT_CARD', 'Tarjeta de debito', b'1'
WHERE NOT EXISTS (
    SELECT 1 FROM bd_test.tbc_payment_methods_types WHERE code = 'DEBIT_CARD'
);
COMMIT;

SELECT ID, code, description, status + 0 AS activo
FROM bd_test.tbc_payment_methods_types WHERE code = 'DEBIT_CARD';
