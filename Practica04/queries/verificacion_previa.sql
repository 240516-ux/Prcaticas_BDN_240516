-- Practica 04. Consultas de lectura antes de ejecutar los cinco casos.
-- Abrir en la conexion de bd_test del VPS.
SELECT DATABASE() AS esquema_activo, CURRENT_USER() AS cuenta,
       CURRENT_ROLE() AS roles_activos, VERSION() AS version_mysql;

SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'bd_test'
  AND TABLE_NAME IN (
    'tb_users', 'tb_people', 'tb_products', 'tb_carts', 'tbd_cart_items',
    'tb_orders', 'tb_buyer_orders', 'tbd_order_items',
    'tb_user_addresses', 'tbd_address_components',
    'tbc_payment_methods_types', 'tbd_user_payment_methods',
    'tb_payments', 'tb_payment_transaction', 'tb_shipments',
    'tb_returns', 'tbd_return_items', 'tb_order_cancellations',
    'tbd_cancellation_items', 'tb_refunds', 'tbd_products_users_providers'
  )
ORDER BY TABLE_NAME, ORDINAL_POSITION;

SELECT COUNT(*) AS usuarios, SUM(status = b'1') AS usuarios_activos
FROM bd_test.tb_users;

SELECT COUNT(*) AS productos,
       SUM(status = b'1' AND current_stock > 0) AS productos_disponibles
FROM bd_test.tb_products;

SELECT provider.user_ID AS proveedor, COUNT(*) AS productos_disponibles
FROM bd_test.tbd_products_users_providers AS provider
JOIN bd_test.tb_products AS product ON product.ID = provider.product_ID
WHERE provider.status = b'1'
  AND product.status = b'1'
  AND product.current_stock >= 3
GROUP BY provider.user_ID
HAVING COUNT(*) >= 3;

SELECT category.category_ID, COUNT(*) AS productos_con_diez_unidades
FROM bd_test.tbd_products_categories AS category
JOIN bd_test.tb_products AS product ON product.ID = category.product_ID
WHERE category.status = b'1'
  AND product.status = b'1'
  AND product.current_stock >= 10
GROUP BY category.category_ID
HAVING COUNT(*) >= 3;

SELECT ID, code, description, status + 0 AS activo
FROM bd_test.tbc_payment_methods_types
ORDER BY ID;

SELECT TABLE_NAME, COLUMN_NAME, REFERENCED_TABLE_NAME,
       REFERENCED_COLUMN_NAME, CONSTRAINT_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'bd_test'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME, ORDINAL_POSITION;

SHOW GRANTS FOR CURRENT_USER();
SELECT * FROM information_schema.APPLICABLE_ROLES;
-- TODO: pendiente de definicion. Comprobar AppWeb o AppMobile con
-- user_not_registered al registrarse y buyer al pagar, en la misma conexion.
