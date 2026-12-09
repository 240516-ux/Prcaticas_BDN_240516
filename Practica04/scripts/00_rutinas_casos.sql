-- Alan Cruz Baltazar, 240516. Modelo propio bd_test, MySQL 8.4.
-- Ejecutado en el VPS; los triggers de compra revisados registran auditoria.
-- Instalar con administrador con permisos suficientes, fuera de una compra.
-- No crea tablas permanentes ni carga usuarios/productos de relleno.
-- Requiere revision previa, migracion 01 y permisos EXECUTE/temporales.
-- En Workbench activar Query > Stop Script Execution on Errors.
-- Si falla SET ROLE entre las dos llamadas: ejecutar ROLLBACK.
USE bd_test;
DELIMITER $$
CREATE PROCEDURE p04_preparar_compra(IN p_caso INT, IN p_datos JSON)
SQL SECURITY INVOKER
BEGIN
  DECLARE v_n INT DEFAULT 0;
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_limite INT;
  DECLARE v_categoria INT;
  DECLARE v_proveedor INT;
  DECLARE v_producto INT UNSIGNED;
  DECLARE v_vendedor INT;
  DECLARE v_cantidad INT;
  DECLARE v_precio DECIMAL(12,2);
  DECLARE v_nombre VARCHAR(250);
  DECLARE v_suborden INT UNSIGNED;
  DECLARE v_padre BIGINT UNSIGNED DEFAULT NULL;
  DECLARE v_tipo VARCHAR(30);
  DECLARE v_texto VARCHAR(255);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET @p04_lista=0;
    RESIGNAL;
  END;

  IF COALESCE(@p04_lista,0)=1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hay una compra pendiente en esta sesion; finalizar o ROLLBACK.';
  END IF;
  IF p_caso IS NULL OR p_caso NOT BETWEEN 1 AND 5 OR p_datos IS NULL
     OR JSON_EXTRACT(p_datos,'$._example')=TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Completar caso y JSON de datos propios antes de ejecutar.';
  END IF;
  IF SUBSTRING_INDEX(CURRENT_USER(),'@',1) NOT IN ('AppWeb','AppMobile')
     OR LOCATE('user_not_registered',CURRENT_ROLE())=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Conectar como AppWeb/AppMobile y activar user_not_registered.';
  END IF;
  SET @p04_codigo=JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.order_code'));
  SET @p04_referencia=JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.payment.reference'));
  IF @p04_codigo IS NULL OR CHAR_LENGTH(@p04_codigo) NOT BETWEEN 1 AND 30
     OR @p04_referencia IS NULL
     OR (p_caso<>5 AND @p04_referencia NOT REGEXP '^[0-9]{16}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Indicar codigo unico y cuenta simulada de 16 digitos (o cupon en caso 5).';
  END IF;
  IF JSON_EXTRACT(p_datos,'$.address.components') IS NULL
     OR JSON_TYPE(JSON_EXTRACT(p_datos,'$.address.components'))<>'ARRAY'
     OR JSON_LENGTH(p_datos,'$.address.components')=0
     OR JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.address.recipient_name')) IS NULL
     OR JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.address.label')) IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Completar domicilio, destinatario y componentes.';
  END IF;
  IF p_caso=4 AND JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.pickup_instructions')) IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Indicar el punto de recoleccion del caso 4.';
  END IF;
  IF p_caso=5 AND NOT EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='bd_test'
      AND TABLE_NAME='tbd_user_payment_methods' AND COLUMN_NAME='coupon_available') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Faltan campos previstos por migracion 01; revisar antes de comprar.';
  END IF;
  -- Temporal de trabajo, no es una entidad del modelo.
  DROP TEMPORARY TABLE IF EXISTS p04_seleccion;
  CREATE TEMPORARY TABLE p04_seleccion (
    n INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    producto INT UNSIGNED NOT NULL UNIQUE, vendedor INT NOT NULL,
    nombre VARCHAR(250), precio DECIMAL(12,2), stock_inicial INT,
    cantidad INT, suborden INT UNSIGNED, partida INT UNSIGNED
  ) ENGINE=InnoDB;
  START TRANSACTION;
  SET @p04_lista=0, @p04_caso=p_caso, @p04_datos=p_datos;
  IF EXISTS(SELECT 1 FROM tb_orders WHERE order_code=@p04_codigo) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El codigo de orden ya existe; no repetir la compra.';
  END IF;
  IF p_caso=1 THEN
    IF JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.account.password_hash')) IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Completar datos de cuenta, persona y hash de la aplicacion.';
    END IF;
    INSERT INTO tb_users(email,nick,password)
    VALUES(JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.account.email')),
           JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.account.nick')),
           JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.account.password_hash')));
    SET @p04_usuario=LAST_INSERT_ID();
    INSERT INTO tb_people(user_id,first_name,last_name)
    VALUES(@p04_usuario,JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.person.first_name')),
           JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.person.last_name')));
  ELSE
    SET @p04_usuario=JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.user_id'));
    IF NOT EXISTS(SELECT 1 FROM tb_users WHERE ID=@p04_usuario AND status=b'1') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Seleccionar un usuario existente activo.';
    END IF;
  END IF;
  SET v_limite=CASE p_caso WHEN 1 THEN 5 WHEN 2 THEN 10 WHEN 5 THEN 1 ELSE 3 END;
  IF p_caso=3 THEN
    SELECT MIN(x.category_ID) INTO v_categoria FROM (
      SELECT c.category_ID FROM tbd_products_categories c
      JOIN tb_products p ON p.ID=c.product_ID
      WHERE c.status=b'1' AND p.status=b'1' AND p.current_stock>=10
        AND EXISTS(SELECT 1 FROM tbd_products_users_providers r WHERE r.product_ID=p.ID AND r.status=b'1')
      GROUP BY c.category_ID HAVING COUNT(DISTINCT p.ID)>=3
    ) x;
    IF v_categoria IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No hay tres productos existentes elegibles de una categoria.';
    END IF;
  END IF;
  IF p_caso=4 THEN
    SELECT MIN(x.user_ID) INTO v_proveedor FROM (
      SELECT r.user_ID FROM tbd_products_users_providers r JOIN tb_products p ON p.ID=r.product_ID
      WHERE r.status=b'1' AND p.status=b'1' AND p.current_stock>=3
      GROUP BY r.user_ID HAVING COUNT(DISTINCT p.ID)>=3
    ) x;
    IF v_proveedor IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No hay un proveedor existente con tres productos elegibles.';
    END IF;
  END IF;
  INSERT INTO p04_seleccion(producto,vendedor,nombre,precio,stock_inicial)
  SELECT p.ID,r.user_ID,p.name,p.current_price,p.current_stock
  FROM tb_products p JOIN tbd_products_users_providers r ON r.product_ID=p.ID
  WHERE p.status=b'1' AND r.status=b'1'
    AND r.user_ID=(SELECT MIN(r2.user_ID) FROM tbd_products_users_providers r2
      WHERE r2.product_ID=p.ID AND r2.status=b'1' AND (p_caso<>4 OR r2.user_ID=v_proveedor))
    AND ((p_caso=5 AND p.current_stock BETWEEN 0 AND 4)
      OR (p_caso<>5 AND p.current_stock>=CASE p_caso WHEN 3 THEN 10 WHEN 4 THEN 3 ELSE 5 END))
    AND (p_caso<>3 OR EXISTS(SELECT 1 FROM tbd_products_categories c
      WHERE c.product_ID=p.ID AND c.category_ID=v_categoria AND c.status=b'1'))
  ORDER BY IF(p_caso=2,RAND(),p.ID) LIMIT v_limite;
  SELECT COUNT(*) INTO v_n FROM p04_seleccion;
  IF v_n<>v_limite THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No hay suficientes productos con stock/proveedor para este caso.';
  END IF;
  -- El bloqueo de inventario se toma al pagar con buyer. Esta fase solo lee.
  SET v_i=1;
  WHILE v_i<=v_n DO
    SELECT producto INTO v_producto FROM p04_seleccion WHERE n=v_i;
    SELECT current_stock,current_price,name INTO v_cantidad,v_precio,v_nombre
      FROM tb_products WHERE ID=v_producto AND status=b'1';
    UPDATE p04_seleccion SET stock_inicial=v_cantidad,precio=v_precio,nombre=v_nombre,
      cantidad=CASE WHEN p_caso=5 THEN v_cantidad+1
        WHEN p_caso=2 THEN FLOOR(1+RAND()*LEAST(5,v_cantidad-IF(v_i=1,1,0))) ELSE v_i END
    WHERE n=v_i;
    SET v_i=v_i+1;
  END WHILE;
  IF EXISTS(SELECT 1 FROM p04_seleccion WHERE (p_caso<>5 AND stock_inicial<cantidad)
        OR (p_caso=5 AND (cantidad NOT BETWEEN 1 AND 5 OR stock_inicial>=cantidad))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El inventario cambio; ROLLBACK sin modificar el catalogo.';
  END IF;
  INSERT INTO tb_carts(user_ID) VALUES(@p04_usuario);
  SET @p04_carrito=LAST_INSERT_ID();
  INSERT INTO tbd_cart_items(cart_ID,provider_ID,product_ID,quantity)
    SELECT @p04_carrito,vendedor,producto,cantidad FROM p04_seleccion;
  INSERT INTO tb_orders(buyer_ID,order_code) VALUES(@p04_usuario,@p04_codigo);
  SET @p04_orden=LAST_INSERT_ID();
  SET v_i=1;
  WHILE v_i<=v_n DO
    SELECT producto,vendedor,nombre,precio,cantidad INTO v_producto,v_vendedor,v_nombre,v_precio,v_cantidad
      FROM p04_seleccion WHERE n=v_i;
    SELECT MIN(suborden) INTO v_suborden FROM p04_seleccion WHERE vendedor=v_vendedor;
    IF v_suborden IS NULL THEN
      INSERT INTO tb_buyer_orders(seller_ID,order_ID) VALUES(v_vendedor,@p04_orden);
      SET v_suborden=LAST_INSERT_ID();
    END IF;
    INSERT INTO tbd_order_items(seller_order_ID,product_ID,provider_ID,product_name,quantity,unit_price)
      VALUES(v_suborden,v_producto,v_vendedor,v_nombre,v_cantidad,v_precio);
    UPDATE p04_seleccion SET suborden=v_suborden,partida=LAST_INSERT_ID() WHERE n=v_i;
    UPDATE tb_buyer_orders SET subtotal=subtotal+v_precio*v_cantidad WHERE ID=v_suborden;
    SET v_i=v_i+1;
  END WHILE;
  SELECT SUM(precio*cantidad) INTO @p04_total FROM p04_seleccion;
  INSERT INTO tb_user_addresses(user_ID,address_label,recipient_name,delivery_instructions)
  VALUES(@p04_usuario,IF(p_caso=3,'Casa Papas',JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.address.label'))),
    JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.address.recipient_name')),
    JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.address.delivery_instructions')));
  SET @p04_domicilio=LAST_INSERT_ID();
  SET v_i=0;
  WHILE v_i<JSON_LENGTH(p_datos,'$.address.components') DO
    SET v_texto=CONCAT('$.address.components[',v_i,']');
    INSERT INTO tbd_address_components(address_ID,component_type,value,address_sup_ID)
    VALUES(@p04_domicilio,JSON_UNQUOTE(JSON_EXTRACT(p_datos,CONCAT(v_texto,'.type'))),
      JSON_UNQUOTE(JSON_EXTRACT(p_datos,CONCAT(v_texto,'.value'))),v_padre);
    SET v_padre=LAST_INSERT_ID(),v_i=v_i+1;
  END WHILE;
  UPDATE tb_orders SET address_ID=@p04_domicilio WHERE ID=@p04_orden;
  SET v_tipo=CASE p_caso WHEN 1 THEN 'DEBIT_CARD' WHEN 2 THEN 'CREDIT_CARD'
    WHEN 3 THEN 'SPIN' WHEN 4 THEN 'SPEI' ELSE 'GIFT_COUPON' END;
  SET @p04_tipo=NULL;
  SELECT MIN(ID) INTO @p04_tipo FROM tbc_payment_methods_types WHERE code=v_tipo AND status=b'1';
  IF @p04_tipo IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Falta tipo de pago activo del caso; revisar catalogo, no sustituirlo.';
  END IF;
  INSERT INTO tbd_user_payment_methods(user_ID,payment_method_type_ID,provider,provider_method_ref,label,last_four)
  VALUES(@p04_usuario,@p04_tipo,JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.payment.provider')),
    @p04_referencia,JSON_UNQUOTE(JSON_EXTRACT(p_datos,'$.payment.label')),
    IF(p_caso=5,NULL,RIGHT(@p04_referencia,4)));
  SET @p04_metodo=LAST_INSERT_ID(),@p04_lista=1;
  SELECT @p04_orden AS orden_preparada,@p04_total AS total,'Transaccion abierta; continuar en esta sesion' AS estado;
END$$

CREATE PROCEDURE p04_finalizar_compra()
SQL SECURITY INVOKER
BEGIN
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  DECLARE v_meses INT;
  DECLARE v_mes INT DEFAULT 0;
  DECLARE v_pago BIGINT UNSIGNED;
  DECLARE v_pago_unico BIGINT UNSIGNED;
  DECLARE v_envio BIGINT UNSIGNED;
  DECLARE v_cancelacion BIGINT UNSIGNED;
  DECLARE v_devolucion BIGINT UNSIGNED;
  DECLARE v_suborden INT UNSIGNED;
  DECLARE v_producto INT UNSIGNED;
  DECLARE v_partida INT UNSIGNED;
  DECLARE v_cantidad INT;
  DECLARE v_importe DECIMAL(12,2);
  DECLARE v_cuota DECIMAL(12,2);
  DECLARE v_total DECIMAL(12,2);
  DECLARE v_fecha DATETIME;
  DECLARE v_autorizadas INT;
  DECLARE v_rechazadas INT;
  DECLARE v_stock INT;
  DECLARE v_precio DECIMAL(12,2);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET @p04_lista=0;
    RESIGNAL;
  END;
  IF COALESCE(@p04_lista,0)<>1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Primero preparar la compra en esta misma conexion.';
  END IF;
  IF @p04_caso<>5 AND LOCATE('buyer',CURRENT_ROLE())=0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Activar buyer al pagar; se revierte la compra incompleta.';
  END IF;
  IF @p04_caso<>5 AND NOT EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='bd_test'
      AND TABLE_NAME='tb_payment_transaction' AND COLUMN_NAME='rejection_reason') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Falta rejection_reason; revisar migracion 01 antes de pagar.';
  END IF;
  IF @p04_caso=5 THEN
    SELECT suborden,producto,partida,cantidad INTO v_suborden,v_producto,v_partida,v_cantidad
      FROM p04_seleccion WHERE n=1;
    UPDATE tbd_user_payment_methods SET coupon_available=0 WHERE ID=@p04_metodo;
    INSERT INTO tb_order_cancellations(seller_order_ID,reason,cancellation_status)
      VALUES(v_suborden,'Falta de inventario','Completed');
    SET v_cancelacion=LAST_INSERT_ID();
    INSERT INTO tbd_cancellation_items(cancellation_ID,seller_order_ID,order_item_ID,quantity)
      VALUES(v_cancelacion,v_suborden,v_partida,v_cantidad);
    UPDATE tb_buyer_orders SET fulfillment_status='Canceled' WHERE ID=v_suborden;
    UPDATE tb_orders SET order_status='Canceled' WHERE ID=@p04_orden;
    UPDATE tbd_user_payment_methods SET coupon_available=1 WHERE ID=@p04_metodo;
  ELSE
    SELECT COUNT(*) INTO v_n FROM p04_seleccion;
    SET v_i=1;
    WHILE v_i<=v_n DO
      SELECT producto INTO v_producto FROM p04_seleccion WHERE n=v_i;
      SET v_stock=NULL;
      SELECT current_stock,current_price INTO v_stock,v_precio FROM tb_products
        WHERE ID=v_producto AND status=b'1' FOR UPDATE;
      IF v_stock IS NULL OR EXISTS(SELECT 1 FROM p04_seleccion WHERE n=v_i
          AND (stock_inicial<>v_stock OR precio<>v_precio)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cambio concurrente de stock/precio/estatus; ROLLBACK antes de pagar.';
      END IF;
      SET v_i=v_i+1;
    END WHILE;
    SET v_i=1;
    SET v_meses=IF(@p04_caso=2,6,1),v_cuota=TRUNCATE(@p04_total/IF(@p04_caso=2,6,1),2);
    SELECT creation_date INTO v_fecha FROM tb_orders WHERE ID=@p04_orden;
    WHILE v_mes<v_meses DO
      SET v_importe=IF(v_mes=v_meses-1,@p04_total-v_cuota*(v_meses-1),v_cuota);
      INSERT INTO tb_payments(order_ID,user_payment_method_ID,amount,payment_status,payment_channel,creation_date)
      VALUES(@p04_orden,@p04_metodo,v_importe,IF(v_mes=5,'Failed','Authorized'),IF(@p04_caso IN (3,4),'Efectivo','Tarjeta'),
        DATE_ADD(v_fecha,INTERVAL v_mes MONTH));
      SET v_pago=LAST_INSERT_ID(),v_pago_unico=v_pago;
      INSERT INTO tb_payment_transaction(payment_ID,provider,transaction_ref,transaction_type,
        amount,transaction_status,rejection_reason,creation_date)
      VALUES(v_pago,JSON_UNQUOTE(JSON_EXTRACT(@p04_datos,'$.payment.provider')),
        CONCAT(@p04_codigo,'-P',v_mes+1),'Authorization',v_importe,
        IF(v_mes=5,'Failed','Success'),IF(v_mes=5,'límite excedido de crédito',NULL),
        DATE_ADD(v_fecha,INTERVAL v_mes MONTH));
      IF NOT (@p04_caso=2 AND v_mes=5) THEN
        INSERT INTO tb_payment_transaction(payment_ID,provider,transaction_ref,transaction_type,
          amount,transaction_status,creation_date)
        VALUES(v_pago,JSON_UNQUOTE(JSON_EXTRACT(@p04_datos,'$.payment.provider')),
          CONCAT(@p04_codigo,'-CAP',v_mes+1),'Capture',v_importe,'Success',
          DATE_ADD(v_fecha,INTERVAL v_mes MONTH));
        UPDATE tb_payments SET payment_status='Paid' WHERE ID=v_pago;
      END IF;
      SET v_mes=v_mes+1;
    END WHILE;
    -- Los triggers locales de partidas son de auditoria; contraste obligatorio en VPS.
    -- Si otro trigger ya desconto stock, abortar en lugar de descontarlo otra vez.
    IF EXISTS(SELECT 1 FROM p04_seleccion s JOIN tb_products p ON p.ID=s.producto
              WHERE p.current_stock<>s.stock_inicial) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Un trigger cambio el stock; revisar su cuerpo antes de continuar.';
    END IF;
    SELECT COUNT(*) INTO v_n FROM p04_seleccion;
    WHILE v_i<=v_n DO
      SELECT producto,cantidad INTO v_producto,v_cantidad FROM p04_seleccion WHERE n=v_i;
      UPDATE tb_products SET current_stock=current_stock-v_cantidad
        WHERE ID=v_producto AND current_stock>=v_cantidad AND status=b'1';
      IF ROW_COUNT()<>1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Inventario insuficiente; compra revertida.';
      END IF;
      SET v_i=v_i+1;
    END WHILE;
    UPDATE tb_orders SET order_status='Preparing' WHERE ID=@p04_orden;
    UPDATE tb_buyer_orders SET fulfillment_status='Accepted' WHERE order_ID=@p04_orden;
    IF @p04_caso=3 THEN
      SELECT suborden,producto,partida,cantidad,precio*cantidad
        INTO v_suborden,v_producto,v_partida,v_cantidad,v_importe FROM p04_seleccion WHERE n=1;
      INSERT INTO tb_order_cancellations(seller_order_ID,reason,cancellation_status)
        VALUES(v_suborden,'Cancelacion parcial del comprador','Completed');
      SET v_cancelacion=LAST_INSERT_ID();
      INSERT INTO tbd_cancellation_items(cancellation_ID,seller_order_ID,order_item_ID,quantity)
        VALUES(v_cancelacion,v_suborden,v_partida,v_cantidad);
      UPDATE tb_buyer_orders SET subtotal=subtotal-v_importe WHERE ID=v_suborden;
      UPDATE tb_products SET current_stock=current_stock+v_cantidad WHERE ID=v_producto;
      INSERT INTO tb_refunds(payment_ID,cancellation_ID,amount,reason,refund_status)
        VALUES(v_pago_unico,v_cancelacion,v_importe,'Cancelacion parcial','Paid');
      INSERT INTO tb_payment_transaction(payment_ID,provider,transaction_ref,transaction_type,amount,transaction_status)
        VALUES(v_pago_unico,JSON_UNQUOTE(JSON_EXTRACT(@p04_datos,'$.payment.provider')),
        CONCAT(@p04_codigo,'-REFUND'),'Refund',v_importe,'Success');
    END IF;
    -- Enviar cada suborden exactamente una vez, conservando la partida cancelada.
    SET v_i=1;
    WHILE v_i<=v_n DO
      SELECT suborden INTO v_suborden FROM p04_seleccion WHERE n=v_i;
      IF v_i=(SELECT MIN(n) FROM p04_seleccion WHERE suborden=v_suborden) THEN
        SELECT SUM(precio*cantidad) INTO v_total FROM p04_seleccion
          WHERE suborden=v_suborden AND (@p04_caso<>3 OR n<>1);
        IF COALESCE(v_total,0)=0 THEN
          UPDATE tb_buyer_orders SET fulfillment_status='Canceled' WHERE ID=v_suborden;
        ELSE
          INSERT INTO tb_shipments(seller_order_ID,address_ID,carrier,tracking_number,shipment_status,shipped_at)
            VALUES(v_suborden,@p04_domicilio,'Simulacion de compra',CONCAT(@p04_codigo,'-S',v_i),'Shipped',NOW());
          SET v_envio=LAST_INSERT_ID();
          IF @p04_caso=4 THEN
            UPDATE tb_shipments SET shipment_status='Failed' WHERE ID=v_envio;
            UPDATE tb_user_addresses SET delivery_instructions=CONCAT('Ausencia del destinatario; recoleccion: ',
              JSON_UNQUOTE(JSON_EXTRACT(@p04_datos,'$.pickup_instructions'))) WHERE ID=@p04_domicilio;
          END IF;
          UPDATE tb_shipments SET shipment_status='Delivered',delivered_at=NOW() WHERE ID=v_envio;
          UPDATE tb_buyer_orders SET fulfillment_status='Delivered' WHERE ID=v_suborden;
        END IF;
      END IF;
      SET v_i=v_i+1;
    END WHILE;
    UPDATE tb_orders SET order_status='Delivered' WHERE ID=@p04_orden;
    IF @p04_caso=2 THEN
      SELECT suborden,producto,partida INTO v_suborden,v_producto,v_partida FROM p04_seleccion WHERE n=1;
      INSERT INTO tb_returns(seller_order_ID,reason,return_status)
        VALUES(v_suborden,'Producto recibido dañado','Received');
      SET v_devolucion=LAST_INSERT_ID();
      INSERT INTO tbd_return_items(return_ID,seller_order_ID,order_item_ID,quantity,item_condition)
        VALUES(v_devolucion,v_suborden,v_partida,1,'Damaged');
      UPDATE tb_products SET current_stock=current_stock-1 WHERE ID=v_producto AND current_stock>=1;
      IF ROW_COUNT()<>1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No hay unidad de reemplazo; caso revertido.';
      END IF;
      INSERT INTO tb_shipments(seller_order_ID,address_ID,carrier,tracking_number,shipment_status,shipped_at,delivered_at)
        VALUES(v_suborden,@p04_domicilio,'Simulacion de compra',CONCAT(@p04_codigo,'-REEMPLAZO'),'Delivered',NOW(),NOW());
      UPDATE tb_returns SET return_status='Completed' WHERE ID=v_devolucion;
    END IF;
  END IF;
  -- Comprobaciones reales antes de confirmar.
  SELECT COUNT(*) INTO v_n FROM tbd_order_items i JOIN tb_buyer_orders s ON s.ID=i.seller_order_ID
    WHERE s.order_ID=@p04_orden;
  IF v_n<>CASE @p04_caso WHEN 1 THEN 5 WHEN 2 THEN 10 WHEN 5 THEN 1 ELSE 3 END THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Numero de productos incorrecto; ROLLBACK.';
  END IF;
  IF @p04_caso<>5 THEN
    IF EXISTS(SELECT 1 FROM tb_products p JOIN p04_seleccion s ON s.producto=p.ID
      WHERE p.current_stock<>s.stock_inicial-s.cantidad
        +IF(@p04_caso=3 AND s.n=1,s.cantidad,0)-IF(@p04_caso=2 AND s.n=1,1,0)) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Inventario final no coincide con compra/reembolso/reemplazo; ROLLBACK.';
    END IF;
    SELECT SUM(t.transaction_status='Success'),SUM(t.transaction_status='Failed')
      INTO v_autorizadas,v_rechazadas FROM tb_payment_transaction t
      JOIN tb_payments p ON p.ID=t.payment_ID
      WHERE p.order_ID=@p04_orden AND t.transaction_type='Authorization';
    IF COALESCE(v_autorizadas,0)<>IF(@p04_caso=2,5,1)
       OR COALESCE(v_rechazadas,0)<>IF(@p04_caso=2,1,0) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Autorizaciones incorrectas; ROLLBACK.';
    END IF;
  ELSE
    IF EXISTS(SELECT 1 FROM tb_products p JOIN p04_seleccion s ON s.producto=p.ID
       WHERE p.current_stock<>s.stock_inicial)
       OR NOT EXISTS(SELECT 1 FROM tbd_user_payment_methods WHERE ID=@p04_metodo AND coupon_available=1) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Stock o cupon incorrectos; ROLLBACK.';
    END IF;
  END IF;
  COMMIT;
  SET @p04_lista=0;
  SELECT @p04_caso AS caso,ID AS orden,order_code,order_status,@p04_total AS importe_inicial
    FROM tb_orders WHERE ID=@p04_orden;
END$$
DELIMITER ;
