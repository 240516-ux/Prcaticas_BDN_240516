"""Ejecuta uno de los cinco casos autorizados con una conexion AppWeb/AppMobile.

Uso: python simular_compra.py 1 parametros.json --host SERVIDOR --port 40517
     --user AppWeb --ssl-ca certificado.pem
La contrasena MySQL se solicita de forma privada. Los parametros personales
y la cuenta de pago simulada permanecen fuera del repositorio.
Requiere la migracion 01 y un respaldo verificado antes de ejecutar.
"""
import argparse
import getpass
import html
from datetime import datetime, timezone
import json
import unicodedata
from decimal import Decimal, ROUND_DOWN
from pathlib import Path

import pymysql


def validate_parameters(case, parameters):
    """Comprueba los datos necesarios antes de abrir una transaccion."""
    if parameters.get('_example'):
        raise ValueError('Completa una copia privada y retira _example antes de ejecutar.')
    code = parameters['order_code']
    if not isinstance(code, str) or not code or len(code) > 30:
        raise ValueError('order_code debe tener entre 1 y 30 caracteres.')
    address = parameters['address']
    for field in ('label', 'recipient_name', 'delivery_instructions', 'components'):
        if not address.get(field):
            raise ValueError('Falta el domicilio: ' + field)
    for component in address['components']:
        if not component.get('type') or not component.get('value'):
            raise ValueError('Cada componente necesita type y value.')
    payment = parameters['payment']
    for field in ('type_code', 'provider', 'reference', 'label'):
        if not payment.get(field):
            raise ValueError('Falta el dato de pago: ' + field)
    if case != 5:
        reference = payment['reference']
        if not isinstance(reference, str) or len(reference) != 16 or not reference.isascii() or not reference.isdigit():
            raise ValueError('La cuenta simulada debe tener 16 digitos ASCII.')
    if case == 1:
        for field in ('email', 'nick', 'password_hash'):
            if not parameters['account'].get(field):
                raise ValueError('Falta el dato de cuenta: ' + field)
        for field in ('first_name', 'last_name'):
            if not parameters['person'].get(field):
                raise ValueError('Falta el dato personal: ' + field)
    elif int(parameters['user_id']) <= 0:
        raise ValueError('Indica un user_id existente.')
    if case == 4 and not parameters.get('pickup_instructions'):
        raise ValueError('Indica el punto de recoleccion en pickup_instructions.')


def execute_case(connection, case, parameters):
    validate_parameters(case, parameters)
    try:
        connection.begin()
        purchase = Compra(connection, case, parameters)
        identity = purchase.execute(
            'SELECT DATABASE() AS db,VERSION() AS version,CURRENT_USER() AS account'
        ).fetchone()
        if identity['db'] != 'bd_test' or not identity['version'].startswith('8.4.'):
            raise ValueError('El destino debe ser bd_test en el MySQL 8.4 del VPS.')
        if identity['account'].split('@', 1)[0] not in ('AppWeb', 'AppMobile'):
            raise ValueError('El caso debe ejecutarse con AppWeb o AppMobile.')
        purchase.check_required_columns()
        order = purchase.run()
        result = purchase.verify(order)
        connection.commit()
        return result
    except Exception:
        connection.rollback()
        raise


class Compra:
    def __init__(self, connection, case, parameters):
        self.connection = connection
        self.cursor = connection.cursor()
        self.case = case
        self.parameters = parameters
        self.code = parameters['order_code']

    def execute(self, sql, values=()):
        self.cursor.execute(sql, values)
        return self.cursor

    def insert(self, table, values):
        columns = ', '.join(chr(96) + name + chr(96) for name in values)
        placeholders = ', '.join(['%s'] * len(values))
        self.execute(f'INSERT INTO {table} ({columns}) VALUES ({placeholders})', tuple(values.values()))
        return self.cursor.lastrowid

    def check_required_columns(self):
        """Detiene antes de insertar si falta una decision ya prevista en el modelo.

        No aplica ALTER TABLE ni cambia datos historicos automaticamente.
        """
        required = [('tb_payment_transaction', 'rejection_reason'), ('tb_payments', 'payment_channel')]
        if self.case == 5:
            required.append(('tbd_user_payment_methods', 'coupon_available'))
        for table, column in required:
            found = self.execute('''
                SELECT COLUMN_NAME FROM information_schema.COLUMNS
                WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=%s AND COLUMN_NAME=%s
            ''', (table, column)).fetchone()
            if not found:
                raise ValueError(
                    f'Falta {table}.{column}. No se insertaron compras. '
                    'Revisar la migracion 01; no se aplica automaticamente.'
                )

    def select_products(self):
        quantity_limit = {1: 5, 2: 5, 3: 10, 4: 3, 5: 0}[self.case]
        conditions = "p.status=b'1' AND r.status=b'1' AND p.current_stock >= %s"
        extra = ''
        args = [quantity_limit]
        if self.case == 3:
            category = self.execute("""
                SELECT c.category_ID FROM tbd_products_categories c
                JOIN tb_products p ON p.ID=c.product_ID
                WHERE c.status=b'1' AND p.status=b'1' AND p.current_stock>=10
                  AND EXISTS(SELECT 1 FROM tbd_products_users_providers r
                             WHERE r.product_ID=p.ID AND r.status=b'1')
                GROUP BY c.category_ID HAVING COUNT(DISTINCT p.ID)>=3
                ORDER BY c.category_ID LIMIT 1
            """).fetchone()
            if not category:
                raise ValueError('No hay categoria con tres productos disponibles.')
            extra = """ AND EXISTS(SELECT 1 FROM tbd_products_categories c
                        WHERE c.product_ID=p.ID AND c.category_ID=%s AND c.status=b'1')"""
            args.append(category['category_ID'])
        if self.case == 4:
            provider = self.execute("""
                SELECT r.user_ID FROM tbd_products_users_providers r
                JOIN tb_products p ON p.ID=r.product_ID
                WHERE r.status=b'1' AND p.status=b'1' AND p.current_stock>=3
                GROUP BY r.user_ID HAVING COUNT(DISTINCT p.ID)>=3
                ORDER BY r.user_ID LIMIT 1
            """).fetchone()
            if not provider:
                raise ValueError('No hay proveedor con tres productos disponibles.')
            extra = ' AND r.user_ID=%s'
            args.append(provider['user_ID'])
        if self.case == 5:
            extra = ' AND p.current_stock BETWEEN 0 AND 4'
        limit = {1: 5, 2: 10, 3: 3, 4: 3, 5: 1}[self.case]
        # Un proveedor por producto evita duplicar articulos con varios proveedores.
        sql = f"""
            SELECT p.ID, p.name, p.current_price, p.current_stock, r.user_ID
            FROM tb_products p JOIN tbd_products_users_providers r ON r.product_ID=p.ID
            WHERE {conditions} {extra}
              AND r.user_ID=(SELECT MIN(r2.user_ID) FROM tbd_products_users_providers r2
                             WHERE r2.product_ID=p.ID AND r2.status=b'1'
                             {'AND r2.user_ID=r.user_ID' if self.case == 4 else ''})
            ORDER BY {'RAND()' if self.case == 2 else 'p.ID'} LIMIT {limit}
            FOR UPDATE
        """
        products = list(self.execute(sql, tuple(args)).fetchall())
        if len(products) != limit:
            raise ValueError('No hay suficientes productos para este caso.')
        for index, product in enumerate(products):
            if self.case == 5:
                quantity = product['current_stock'] + 1
            elif self.case == 2:
                quantity = self.execute('SELECT FLOOR(1+RAND()*5) AS quantity').fetchone()['quantity']
            else:
                quantity = index + 1
            product['quantity'] = int(quantity)
        return products

    def ship(self, seller_order, address, suffix):
        shipment = self.insert('tb_shipments', {
            'seller_order_ID': seller_order, 'address_ID': address,
            'carrier': 'Simulación de compra', 'tracking_number': self.code + suffix,
            'shipment_status': 'Shipped',
        })
        self.execute('UPDATE tb_shipments SET shipped_at=NOW() WHERE ID=%s', (shipment,))
        return shipment

    def run(self):
        self.execute('SET ROLE user_not_registered')
        if self.execute('SELECT ID FROM tb_orders WHERE order_code=%s', (self.code,)).fetchone():
            raise ValueError('El codigo de orden ya existe; se detiene para evitar duplicados.')
        if self.case == 1:
            account = self.parameters['account']
            user_id = self.insert('tb_users', {
                'email': account['email'], 'nick': account['nick'],
                'password': account['password_hash'],
            })
            person = self.parameters['person']
            self.insert('tb_people', {
                'user_id': user_id, 'first_name': person['first_name'],
                'last_name': person['last_name'],
                **{key: person[key] for key in
                   ('second_last_name', 'birth_date', 'gender', 'phone', 'nationality') if key in person},
            })
        else:
            user_id = int(self.parameters['user_id'])
            if not self.execute("SELECT ID FROM tb_users WHERE ID=%s AND status=b'1'", (user_id,)).fetchone():
                raise ValueError('El usuario existente no esta activo.')
        products = self.select_products()
        cart = self.insert('tb_carts', {'user_ID': user_id})
        for product in products:
            self.insert('tbd_cart_items', {
                'cart_ID': cart, 'provider_ID': product['user_ID'],
                'product_ID': product['ID'], 'quantity': product['quantity'],
            })
        order = self.insert('tb_orders', {'buyer_ID': user_id, 'order_code': self.code})
        sellers = {}
        total = Decimal('0.00')
        for product in products:
            provider = product['user_ID']
            if provider not in sellers:
                sellers[provider] = self.insert('tb_buyer_orders', {'seller_ID': provider, 'order_ID': order})
            amount = product['current_price'] * product['quantity']
            total += amount
            product['seller_order'] = sellers[provider]
            product['item_id'] = self.insert('tbd_order_items', {
                'seller_order_ID': sellers[provider], 'product_ID': product['ID'],
                'provider_ID': provider, 'product_name': product['name'],
                'quantity': product['quantity'], 'unit_price': product['current_price'],
            })
            self.execute('UPDATE tb_buyer_orders SET subtotal=subtotal+%s WHERE ID=%s',
                         (amount, sellers[provider]))
        address_data = self.parameters['address']
        address = self.insert('tb_user_addresses', {
            'user_ID': user_id,
            'address_label': 'Casa Papas' if self.case == 3 else address_data['label'],
            'recipient_name': address_data['recipient_name'],
            'delivery_instructions': address_data['delivery_instructions'],
        })
        for component in address_data['components']:
            self.insert('tbd_address_components', {
                'address_ID': address, 'component_type': component['type'], 'value': component['value'],
            })
        self.execute('UPDATE tb_orders SET address_ID=%s WHERE ID=%s', (address, order))
        payment = self.parameters['payment']
        method = self.execute("SELECT ID,code,description FROM tbc_payment_methods_types WHERE code=%s AND status=b'1'",
                              (payment['type_code'],)).fetchone()
        if not method:
            raise ValueError('El tipo de pago indicado no existe o no esta activo.')
        method_text = ' '.join((method['code'], method['description'], payment['provider'])).lower()
        method_text = ''.join(character for character in unicodedata.normalize('NFD', method_text)
                              if not unicodedata.combining(character))
        terms = {1: ('debito', 'debit'), 2: ('credito', 'credit'), 3: ('spin',),
                 4: ('spei',), 5: ('regalo', 'gift', 'cupon')}
        if not any(term in method_text for term in terms[self.case]):
            raise ValueError('El metodo de pago no corresponde al caso seleccionado.')
        method_values = {
            'user_ID': user_id, 'payment_method_type_ID': method['ID'],
            'provider': payment['provider'], 'provider_method_ref': payment['reference'],
            'label': payment['label'],
        }
        if self.case != 5:
            if len(payment['reference']) != 16 or not payment['reference'].isascii() or not payment['reference'].isdigit():
                raise ValueError('La cuenta simulada debe tener 16 digitos ASCII.')
            method_values['last_four'] = payment['reference'][-4:]
        else:
            method_values['coupon_available'] = 1
        method_id = self.insert('tbd_user_payment_methods', method_values)
        if self.case == 5:
            self.execute('UPDATE tbd_user_payment_methods SET coupon_available=0 WHERE ID=%s', (method_id,))
            seller_order = products[0]['seller_order']
            cancellation = self.insert('tb_order_cancellations', {
                'seller_order_ID': seller_order, 'reason': 'Falta de inventario',
                'cancellation_status': 'Completed',
            })
            self.insert('tbd_cancellation_items', {
                'cancellation_ID': cancellation, 'seller_order_ID': seller_order,
                'order_item_ID': products[0]['item_id'], 'quantity': products[0]['quantity'],
            })
            self.execute("UPDATE tb_buyer_orders SET fulfillment_status='Canceled' WHERE ID=%s", (seller_order,))
            self.execute("UPDATE tb_orders SET order_status='Canceled' WHERE ID=%s", (order,))
            self.execute('UPDATE tbd_user_payment_methods SET coupon_available=1 WHERE ID=%s', (method_id,))
            return order
        self.execute('SET ROLE buyer')
        payments = []
        installments = 6 if self.case == 2 else 1
        base = (total / installments).quantize(Decimal('0.01'), rounding=ROUND_DOWN)
        for month in range(installments):
            amount = total - base * (installments - 1) if month == installments - 1 else base
            rejected = self.case == 2 and month == 5
            payment_id = self.insert('tb_payments', {
                'order_ID': order, 'user_payment_method_ID': method_id, 'amount': amount,
                'payment_status': 'Failed' if rejected else 'Authorized',
                'payment_channel': 'Efectivo' if self.case in (3, 4) else 'Tarjeta',
            })
            self.execute("""UPDATE tb_payments p JOIN tb_orders o ON o.ID=p.order_ID
                            SET p.creation_date=DATE_ADD(o.creation_date, INTERVAL %s MONTH)
                            WHERE p.ID=%s""", (month, payment_id))
            transaction = self.insert('tb_payment_transaction', {
                'payment_ID': payment_id, 'provider': payment['provider'],
                'transaction_ref': self.code + '-P' + str(month + 1),
                'transaction_type': 'Authorization', 'amount': amount,
                'transaction_status': 'Failed' if rejected else 'Success',
                'rejection_reason': 'límite excedido de crédito' if rejected else None,
            })
            self.execute("""UPDATE tb_payment_transaction t JOIN tb_payments p ON p.ID=t.payment_ID
                            SET t.creation_date=p.creation_date WHERE t.ID=%s""", (transaction,))
            if not rejected:
                self.insert('tb_payment_transaction', {
                    'payment_ID': payment_id, 'provider': payment['provider'],
                    'transaction_ref': self.code + '-CAP' + str(month + 1),
                    'transaction_type': 'Capture', 'amount': amount,
                    'transaction_status': 'Success',
                })
                self.execute("UPDATE tb_payments SET payment_status='Paid' WHERE ID=%s", (payment_id,))
            payments.append(payment_id)
        for product in products:
            self.execute('UPDATE tb_products SET current_stock=current_stock-%s WHERE ID=%s AND current_stock>=%s',
                         (product['quantity'], product['ID'], product['quantity']))
            if self.cursor.rowcount != 1:
                raise ValueError('Cambio inesperado de inventario; se revierte el caso.')
        self.execute("UPDATE tb_orders SET order_status='Preparing' WHERE ID=%s", (order,))
        for seller_order in sellers.values():
            self.execute("UPDATE tb_buyer_orders SET fulfillment_status='Accepted' WHERE ID=%s", (seller_order,))
        if self.case == 3:
            product = products[0]
            amount = product['quantity'] * product['current_price']
            cancellation = self.insert('tb_order_cancellations', {
                'seller_order_ID': product['seller_order'], 'reason': 'Cancelación parcial del comprador',
                'cancellation_status': 'Completed',
            })
            self.insert('tbd_cancellation_items', {
                'cancellation_ID': cancellation, 'seller_order_ID': product['seller_order'],
                'order_item_ID': product['item_id'], 'quantity': product['quantity'],
            })
            self.execute('UPDATE tb_buyer_orders SET subtotal=subtotal-%s WHERE ID=%s',
                         (amount, product['seller_order']))
            self.execute('UPDATE tb_products SET current_stock=current_stock+%s WHERE ID=%s',
                         (product['quantity'], product['ID']))
            self.insert('tb_refunds', {
                'payment_ID': payments[0], 'cancellation_ID': cancellation,
                'amount': amount, 'reason': 'Cancelación parcial', 'refund_status': 'Paid',
            })
            self.insert('tb_payment_transaction', {
                'payment_ID': payments[0], 'provider': payment['provider'],
                'transaction_ref': self.code + '-REFUND', 'transaction_type': 'Refund',
                'amount': amount, 'transaction_status': 'Success',
            })
        for index, seller_order in enumerate(sellers.values()):
            if self.case == 3:
                remaining = sum(p['quantity'] * p['current_price'] for p in products
                                if p['seller_order'] == seller_order and p is not products[0])
                if remaining == 0:
                    self.execute("UPDATE tb_buyer_orders SET fulfillment_status='Canceled' WHERE ID=%s",
                                 (seller_order,))
                    continue
            shipment = self.ship(seller_order, address, '-S' + str(index + 1))
            if self.case == 4:
                self.execute("UPDATE tb_shipments SET shipment_status='Failed' WHERE ID=%s", (shipment,))
                pickup = self.parameters['pickup_instructions']
                self.execute('UPDATE tb_user_addresses SET delivery_instructions=%s WHERE ID=%s', (pickup, address))
            self.execute("UPDATE tb_shipments SET shipment_status='Delivered',delivered_at=NOW() WHERE ID=%s", (shipment,))
            self.execute("UPDATE tb_buyer_orders SET fulfillment_status='Delivered' WHERE ID=%s", (seller_order,))
        self.execute("UPDATE tb_orders SET order_status='Delivered' WHERE ID=%s", (order,))
        if self.case == 2:
            product = products[0]
            return_id = self.insert('tb_returns', {
                'seller_order_ID': product['seller_order'], 'reason': 'Producto recibido dañado',
                'return_status': 'Received',
            })
            self.insert('tbd_return_items', {
                'return_ID': return_id, 'seller_order_ID': product['seller_order'],
                'order_item_ID': product['item_id'], 'quantity': 1, 'item_condition': 'Damaged',
            })
            self.execute('UPDATE tb_products SET current_stock=current_stock-1 WHERE ID=%s AND current_stock>=1',
                         (product['ID'],))
            if self.cursor.rowcount != 1:
                raise ValueError('No hay unidad disponible para el reenvio.')
            shipment = self.ship(product['seller_order'], address, '-RETURN-' + str(return_id))
            self.execute("UPDATE tb_shipments SET shipment_status='Delivered',delivered_at=NOW() WHERE ID=%s", (shipment,))
            self.execute("UPDATE tb_returns SET return_status='Completed' WHERE ID=%s", (return_id,))
        return order

    def verify(self, order):
        """Las comprobaciones se ejecutan antes del COMMIT del caso."""
        summary = self.execute("""
            SELECT o.order_status,
              (SELECT COUNT(*) FROM tb_payments p WHERE p.order_ID=o.ID) AS payments,
              (SELECT COUNT(*) FROM tb_payment_transaction t
               JOIN tb_payments p ON p.ID=t.payment_ID
               WHERE p.order_ID=o.ID AND t.transaction_type='Authorization'
                 AND t.transaction_status='Success') AS authorized,
              (SELECT COUNT(*) FROM tb_payment_transaction t
               JOIN tb_payments p ON p.ID=t.payment_ID
               WHERE p.order_ID=o.ID AND t.transaction_status='Failed'
                 AND t.rejection_reason='límite excedido de crédito') AS rejected,
              (SELECT COUNT(*) FROM tbd_order_items i
               JOIN tb_buyer_orders s ON s.ID=i.seller_order_ID
               WHERE s.order_ID=o.ID) AS items
            FROM tb_orders o WHERE o.ID=%s
        """, (order,)).fetchone()
        expected = {
            1: ('Delivered', 1, 1, 0, 5),
            2: ('Delivered', 6, 5, 1, 10),
            3: ('Delivered', 1, 1, 0, 3),
            4: ('Delivered', 1, 1, 0, 3),
            5: ('Canceled', 0, 0, 0, 1),
        }[self.case]
        actual = tuple(summary[key] for key in
                       ('order_status', 'payments', 'authorized', 'rejected', 'items'))
        if actual != expected:
            raise ValueError('La validacion de la compra fallo; se revierte el caso.')
        if self.case == 5:
            coupon = self.execute("""
                SELECT m.coupon_available
                FROM tbd_user_payment_methods m
                JOIN tb_orders o ON o.buyer_ID=m.user_ID
                WHERE o.ID=%s AND m.provider_method_ref=%s AND m.provider=%s
            """, (order, self.parameters['payment']['reference'],
                  self.parameters['payment']['provider'])).fetchone()
            if not coupon or coupon['coupon_available'] != 1:
                raise ValueError('El cupon no quedo disponible.')
        return {'case': self.case, 'order_id': order, **summary}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('case', type=int, choices=range(1, 6))
    parser.add_argument('parameters', type=Path)
    parser.add_argument('--host', required=True)
    parser.add_argument('--port', type=int, default=40517)
    parser.add_argument('--user', choices=('AppWeb', 'AppMobile'), required=True)
    parser.add_argument('--ssl-ca', required=True)
    parser.add_argument('--evidence-dir', type=Path, help='Carpeta privada de evidencia JSON y HTML')
    args = parser.parse_args()
    parameters = json.loads(args.parameters.read_text(encoding='utf-8-sig'))
    validate_parameters(args.case, parameters)
    connection = pymysql.connect(
        host=args.host, port=args.port, user=args.user,
        password=getpass.getpass('Contraseña MySQL: '), database='bd_test',
        ssl_ca=args.ssl_ca, ssl_verify_cert=True, ssl_verify_identity=True,
        charset='utf8mb4', autocommit=False, cursorclass=pymysql.cursors.DictCursor,
    )
    try:
        result = execute_case(connection, args.case, parameters)
        evidence = {**result, 'order_code': parameters['order_code'], 'result': 'commit',
                    'verified_at_utc': datetime.now(timezone.utc).isoformat(),
                    'database': 'bd_test', 'student': 'Alan Cruz Baltazar', 'student_id': '240516'}
        if args.evidence_dir:
            args.evidence_dir.mkdir(parents=True, exist_ok=True)
            content = json.dumps(evidence, ensure_ascii=False, indent=2, default=str)
            destination = args.evidence_dir / ('caso-' + str(args.case))
            destination.with_suffix('.json').write_text(content, encoding='utf-8')
            destination.with_suffix('.html').write_text(
                '<!doctype html><html lang="es"><meta charset="utf-8">'
                '<title>Evidencia de compra · Alan Cruz Baltazar</title>'
                '<h1>Práctica 04 · Caso ' + str(args.case) + '</h1><pre>' + html.escape(content) + '</pre>',
                encoding='utf-8')
        print(json.dumps(evidence, ensure_ascii=False))
    finally:
        connection.close()


if __name__ == '__main__':
    main()
