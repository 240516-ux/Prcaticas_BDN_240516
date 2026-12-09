-- Practica 04, caso 1. Solo lectura; ejecutar en la conexion del VPS.
SELECT @@hostname AS servidor, @@port AS puerto, VERSION() AS version_mysql,
       CURRENT_USER() AS cuenta, CURRENT_ROLE() AS roles_activos;

SELECT COUNT(*) AS usuarios FROM bd_test.tb_users;
SELECT COUNT(*) AS productos,
       SUM(status = b'1' AND current_stock > 0) AS disponibles
FROM bd_test.tb_products;

SELECT COUNT(*) AS productos_elegibles
FROM bd_test.tb_products p
WHERE p.status = b'1' AND p.current_stock >= 5
  AND EXISTS (
    SELECT 1 FROM bd_test.tbd_products_users_providers v
    WHERE v.product_ID = p.ID AND v.status = b'1'
  );

SELECT ID, code, description, status + 0 AS activo
FROM bd_test.tbc_payment_methods_types ORDER BY ID;

SHOW CREATE TABLE bd_test.tbc_payment_methods_types;
SHOW CREATE TABLE bd_test.tbd_user_payment_methods;
SHOW GRANTS FOR CURRENT_USER();

-- Ejecutar este bloque final con la cuenta del administrador.
-- No consulta contrasenas ni modifica cuentas.
SELECT User, Host, account_locked FROM mysql.user
WHERE User IN ('AppWeb', 'AppMobile', 'user_not_registered', 'buyer')
ORDER BY User, Host;

SELECT FROM_USER AS rol, FROM_HOST AS host_rol,
       TO_USER AS cuenta, TO_HOST AS host_cuenta
FROM mysql.role_edges
WHERE TO_USER IN ('AppWeb', 'AppMobile')
ORDER BY TO_USER, FROM_USER;
