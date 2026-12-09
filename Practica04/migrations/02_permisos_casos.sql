-- Practica 04. Ejecutar por administrador despues del respaldo.
-- Reutiliza los roles existentes de Practica 03.
-- Revisar SHOW GRANTS antes y despues.
GRANT SELECT ON bd_test.tb_users TO 'user_not_registered';
GRANT INSERT ON bd_test.tb_users TO 'user_not_registered';
GRANT INSERT ON bd_test.tb_people TO 'user_not_registered';
GRANT SELECT ON bd_test.tb_products TO 'user_not_registered';
GRANT SELECT ON bd_test.tbd_products_users_providers TO 'user_not_registered';
GRANT SELECT ON bd_test.tbd_products_categories TO 'user_not_registered';
GRANT SELECT ON bd_test.tbc_payment_methods_types TO 'user_not_registered';
GRANT SELECT, INSERT ON bd_test.tb_carts TO 'user_not_registered';
GRANT SELECT, INSERT ON bd_test.tbd_cart_items TO 'user_not_registered';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_orders TO 'user_not_registered';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_buyer_orders TO 'user_not_registered';
GRANT SELECT, INSERT ON bd_test.tbd_order_items TO 'user_not_registered';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_user_addresses TO 'user_not_registered';
GRANT SELECT, INSERT ON bd_test.tbd_address_components TO 'user_not_registered';
GRANT SELECT, INSERT, UPDATE ON bd_test.tbd_user_payment_methods TO 'user_not_registered';
GRANT SELECT, INSERT ON bd_test.tb_order_cancellations TO 'user_not_registered';
GRANT SELECT, INSERT ON bd_test.tbd_cancellation_items TO 'user_not_registered';

GRANT SELECT, UPDATE ON bd_test.tb_products TO 'buyer';
GRANT SELECT, UPDATE ON bd_test.tb_orders TO 'buyer';
GRANT SELECT, UPDATE ON bd_test.tb_buyer_orders TO 'buyer';
GRANT SELECT ON bd_test.tbd_order_items TO 'buyer';
GRANT SELECT, UPDATE ON bd_test.tb_user_addresses TO 'buyer';
GRANT SELECT ON bd_test.tbd_user_payment_methods TO 'buyer';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_payments TO 'buyer';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_payment_transaction TO 'buyer';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_shipments TO 'buyer';
GRANT SELECT, INSERT, UPDATE ON bd_test.tb_returns TO 'buyer';
GRANT SELECT, INSERT ON bd_test.tbd_return_items TO 'buyer';
GRANT SELECT, INSERT ON bd_test.tb_order_cancellations TO 'buyer';
GRANT SELECT, INSERT ON bd_test.tbd_cancellation_items TO 'buyer';
GRANT SELECT, INSERT ON bd_test.tb_refunds TO 'buyer';

-- La conexion AppWeb/AppMobile debe tener ambos roles concedidos.
-- En esta practica utilice AppWeb@localhost con ambos roles concedidos.
-- Antes de instalar en otra instancia, confirmar la cuenta y el Host.
-- Estas concesiones son para la cuenta de conexion de la aplicacion.
-- La seleccion del propietario se realiza en el ejecutor con el user_id de entrada.

-- Solo para la variante Workbench; despues de instalar 00_rutinas_casos.sql.
GRANT CREATE TEMPORARY TABLES ON bd_test.* TO 'user_not_registered';
GRANT EXECUTE ON PROCEDURE bd_test.p04_preparar_compra TO 'user_not_registered';
GRANT EXECUTE ON PROCEDURE bd_test.p04_finalizar_compra TO 'user_not_registered';
GRANT EXECUTE ON PROCEDURE bd_test.p04_finalizar_compra TO 'buyer';
