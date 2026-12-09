-- Caso 3. Parametros ficticios utilizados en la simulacion del VPS.
-- Las ordenes C1-C5 YA EXISTEN: no volver a ejecutar las compras entregadas.
-- Para otra ejecucion de laboratorio, cambiar codigo unico y datos de cuenta si aplica.
-- Detener el script al primer error; las dos llamadas deben usar la misma sesion.
-- Caso 5 requiere previamente un producto activo con proveedor activo y stock 0-4.
USE bd_test;
SET ROLE 'user_not_registered'@'%';
SET @p04_entrada = JSON_OBJECT(
  'order_code', 'P04-240516-C3',
  'user_id', 11,
  'address', JSON_OBJECT(
    'label', 'Casa Papas',
    'recipient_name', 'Usuario de laboratorio 11',
    'delivery_instructions', 'Domicilio ficticio; sin entrega real',
    'components', JSON_ARRAY(
      JSON_OBJECT('type', 'Pais', 'value', 'Mexico'),
      JSON_OBJECT('type', 'Estado', 'value', 'Puebla'),
      JSON_OBJECT('type', 'Ciudad', 'value', 'Ciudad de prueba'),
      JSON_OBJECT('type', 'Calle', 'value', 'Calle ficticia 3'),
      JSON_OBJECT('type', 'Codigo postal', 'value', '00000')
    )
  ),
  'payment', JSON_OBJECT(
    'provider', 'P04_240516_SIMULADO',
    'reference', '0000000000240518',
    'label', 'Spin ficticio caso 3'
  )
);
CALL p04_preparar_compra(3, @p04_entrada);
SET ROLE 'buyer'@'%';
CALL p04_finalizar_compra();
-- Ante error: ROLLBACK; SET @p04_lista=0;
