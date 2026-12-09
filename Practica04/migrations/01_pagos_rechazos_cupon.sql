-- Ejecutar despues de verificar identidad del VPS y respaldo completo.
-- DDL MySQL confirma implicitamente; ejecutar cada etapa por separado.
USE bd_test;

-- Caso 2. Las transacciones anteriores conservan NULL.
SET @p04_ddl = IF(
  EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'bd_test'
      AND TABLE_NAME = 'tb_payment_transaction'
      AND COLUMN_NAME = 'rejection_reason'
  ),
  'SELECT ''rejection_reason ya existe: verificar su definicion'' AS resultado',
  'ALTER TABLE bd_test.tb_payment_transaction ADD COLUMN rejection_reason VARCHAR(255) NULL DEFAULT NULL'
);
PREPARE p04_migration FROM @p04_ddl;
EXECUTE p04_migration;
DEALLOCATE PREPARE p04_migration;

-- Caso 5. Solo los registros del tipo cupon utilizan este indicador.
-- NULL permite conservar sin reinterpretar los metodos anteriores.
SET @p04_ddl = IF(
  EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'bd_test'
      AND TABLE_NAME = 'tbd_user_payment_methods'
      AND COLUMN_NAME = 'coupon_available'
  ),
  'SELECT ''coupon_available ya existe: verificar su definicion'' AS resultado',
  'ALTER TABLE bd_test.tbd_user_payment_methods ADD COLUMN coupon_available BOOLEAN NULL DEFAULT NULL'
);
PREPARE p04_migration FROM @p04_ddl;
EXECUTE p04_migration;
DEALLOCATE PREPARE p04_migration;

SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'bd_test'
  AND ((TABLE_NAME = 'tb_payment_transaction' AND COLUMN_NAME = 'rejection_reason')
    OR (TABLE_NAME = 'tbd_user_payment_methods' AND COLUMN_NAME = 'coupon_available'));

-- Diferenciar el instrumento Spin/SPEI del canal efectivo exigido en casos 3 y 4.
SET @p04_ddl=IF(EXISTS(SELECT 1 FROM information_schema.COLUMNS
 WHERE TABLE_SCHEMA='bd_test' AND TABLE_NAME='tb_payments' AND COLUMN_NAME='payment_channel'),
 'SELECT ''payment_channel ya existe: verificar definicion'' AS resultado',
 'ALTER TABLE bd_test.tb_payments ADD COLUMN payment_channel VARCHAR(30) NULL DEFAULT NULL');
PREPARE p04_migration FROM @p04_ddl;
EXECUTE p04_migration;
DEALLOCATE PREPARE p04_migration;
