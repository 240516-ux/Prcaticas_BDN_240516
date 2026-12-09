"""Pruebas locales de los cinco flujos. El cursor es doble de prueba, sin servidor."""
import copy
import importlib.util
import unittest
from decimal import Decimal
from pathlib import Path
from unittest.mock import Mock, patch

module_path = Path(__file__).parents[1] / 'scripts' / 'simular_compra.py'
spec = importlib.util.spec_from_file_location('simular_compra', module_path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class Cursor:
    def __init__(self, rows=()):
        self.rows = rows
        self.rowcount = 1

    def fetchone(self):
        return self.rows[0] if self.rows else None

    def fetchall(self):
        return self.rows


class CompraDePrueba(module.Compra):
    def __init__(self, connection, case, parameters):
        super().__init__(connection, case, parameters)
        self.records = {}
        self.commands = []
        self.final_status = 'Pending'
        self.coupon_available = None

    def insert(self, table, values):
        records = self.records.setdefault(table, [])
        records.append(copy.deepcopy(values))
        return len(records)

    def execute(self, sql, values=()):
        self.commands.append((' '.join(sql.split()), values))
        self.cursor = Cursor()
        if 'DATABASE()' in sql:
            if 'information_schema.COLUMNS' in sql:
                self.cursor = Cursor([{'COLUMN_NAME': values[1]}])
            else:
                self.cursor = Cursor([{'db': 'bd_test', 'version': '8.4.13', 'account': 'AppWeb@%'}])
        elif 'WHERE order_code=%s' in sql:
            self.cursor = Cursor()
        elif 'FROM tb_users WHERE' in sql:
            self.cursor = Cursor([{'ID': 17}])
        elif 'FROM tbc_payment_methods_types' in sql:
            descriptions = {1: 'Tarjeta débito', 2: 'Tarjeta crédito', 3: 'Spin',
                            4: 'SPEI', 5: 'Cupón regalo'}
            self.cursor = Cursor([{'ID': self.case, 'code': str(self.case),
                                   'description': descriptions[self.case]}])
        elif 'UPDATE tb_orders SET order_status=' in sql:
            self.final_status = sql.split("order_status='")[1].split("'")[0]
        elif 'SET coupon_available=' in sql:
            self.coupon_available = int(sql.split('coupon_available=')[1][0])
        elif 'SELECT o.order_status' in sql:
            transactions = self.records.get('tb_payment_transaction', [])
            self.cursor = Cursor([{
                'order_status': self.final_status,
                'payments': len(self.records.get('tb_payments', [])),
                'authorized': sum(t['transaction_type'] == 'Authorization' and
                                  t['transaction_status'] == 'Success' for t in transactions),
                'rejected': sum(t.get('rejection_reason') == 'límite excedido de crédito'
                                for t in transactions),
                'items': len(self.records['tbd_order_items']),
            }])
        elif 'SELECT m.coupon_available' in sql:
            self.cursor = Cursor([{'coupon_available': self.coupon_available}])
        return self.cursor

    def select_products(self):
        # Datos exclusivos de la prueba; no se insertan en ninguna base.
        count = {1: 5, 2: 10, 3: 3, 4: 3, 5: 1}[self.case]
        return [{
            'ID': index + 1, 'name': 'Producto de prueba',
            'current_price': Decimal('10.01'), 'current_stock': 0 if self.case == 5 else 20,
            'user_ID': index + 1 if self.case == 3 else 13,
            'quantity': 1 if self.case == 5 else index % 5 + 1,
        } for index in range(count)]


class CasosOficiales(unittest.TestCase):
    def run_case(self, case):
        parameters = {
            'order_code': 'P04-PRUEBA-' + str(case), 'user_id': 17,
            'account': {'email': 'prueba@example.invalid', 'nick': 'prueba',
                        'password_hash': 'hash-exclusivo-del-doble-de-prueba'},
            'person': {'first_name': 'Prueba', 'last_name': 'Local'},
            'address': {'label': 'Trabajo', 'recipient_name': 'Prueba',
                        'delivery_instructions': 'Domicilio de prueba',
                        'components': [{'type': 'Calle', 'value': 'Prueba'}]},
            'payment': {'type_code': str(case), 'provider': 'Prueba',
                        'reference': '0000000000000000', 'label': 'Prueba'},
            'pickup_instructions': 'Punto de prueba',
        }
        connection = Mock()
        purchase = CompraDePrueba(connection, case, parameters)
        with patch.object(module, 'Compra', return_value=purchase):
            result = module.execute_case(connection, case, parameters)
        connection.commit.assert_called_once()
        connection.rollback.assert_not_called()
        self.assertEqual(result['case'], case)
        self.assertFalse(any('INSERT INTO tb_logs' in sql for sql, _ in purchase.commands))
        return purchase, connection, parameters

    def test_1_compra_exitosa(self):
        purchase, connection, parameters = self.run_case(1)
        self.assertEqual(len(purchase.records['tb_users']), 1)
        self.assertEqual(len(purchase.records['tb_people']), 1)
        self.assertEqual(len(purchase.records['tbd_cart_items']), 5)
        roles = [sql for sql, _ in purchase.commands if sql.startswith('SET ROLE')]
        self.assertEqual(roles, ['SET ROLE user_not_registered', 'SET ROLE buyer'])
        self.assertEqual(len(purchase.records['tb_payments']), 1)
        # Un error de ejecucion revierte toda la transaccion.
        connection.reset_mock()
        with patch.object(module, 'Compra', return_value=purchase), patch.object(
                purchase, 'run', side_effect=ValueError('Inventario cambiado')):
            with self.assertRaises(ValueError):
                module.execute_case(connection, 1, parameters)
        connection.rollback.assert_called_once()
        connection.commit.assert_not_called()

    def test_2_seis_pagos_y_reenvio(self):
        purchase, _, _ = self.run_case(2)
        payments = purchase.records['tb_payments']
        transactions = purchase.records['tb_payment_transaction']
        self.assertEqual(len(payments), 6)
        self.assertEqual(sum(t['transaction_status'] == 'Success' and t['transaction_type'] == 'Authorization' for t in transactions), 5)
        self.assertEqual(sum(t['transaction_type'] == 'Capture' for t in transactions), 5)
        self.assertEqual(transactions[-1]['rejection_reason'], 'límite excedido de crédito')
        months = [values[0] for sql, values in purchase.commands if 'DATE_ADD' in sql]
        self.assertEqual(months, list(range(6)))
        self.assertEqual(sum(p['amount'] for p in payments), Decimal('300.30'))
        self.assertEqual(len(purchase.records['tbd_return_items']), 1)
        self.assertEqual(len(purchase.records['tb_shipments']), 2)

    def test_3_cancelacion_y_reembolso(self):
        purchase, _, _ = self.run_case(3)
        self.assertEqual(len(purchase.records['tb_payments']), 1)
        self.assertEqual(purchase.records['tb_refunds'][0]['amount'], Decimal('10.01'))
        self.assertEqual(purchase.records['tb_user_addresses'][0]['address_label'], 'Casa Papas')
        self.assertEqual(len(purchase.records['tb_shipments']), 2)
        self.assertEqual(len(purchase.records['tbd_cancellation_items']), 1)

    def test_4_mismo_proveedor_y_recoleccion(self):
        purchase, _, _ = self.run_case(4)
        self.assertEqual(len(purchase.records['tb_buyer_orders']), 1)
        self.assertEqual(len(purchase.records['tb_payments']), 1)
        self.assertTrue(any("shipment_status='Failed'" in sql for sql, _ in purchase.commands))
        self.assertTrue(any('delivery_instructions=%s' in sql for sql, _ in purchase.commands))

    def test_5_cancelacion_y_cupon_disponible(self):
        purchase, _, _ = self.run_case(5)
        self.assertEqual(purchase.final_status, 'Canceled')
        self.assertEqual(purchase.coupon_available, 1)
        self.assertNotIn('tb_payments', purchase.records)
        self.assertNotIn('tb_shipments', purchase.records)
        self.assertEqual(len(purchase.records['tbd_cancellation_items']), 1)
        self.assertFalse(any('current_stock=current_stock-' in sql for sql, _ in purchase.commands))


if __name__ == '__main__':
    unittest.main()
