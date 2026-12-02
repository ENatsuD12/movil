// Prueba E2E real del cliente Flutter contra la API Laravel local.
//
// Solo se ejecuta cuando POSLY_E2E=1:
//   $env:POSLY_E2E = '1'
//   $env:API_BASE_URL = 'http://127.0.0.1:8000'
//   flutter test test/e2e/api_e2e_test.dart
//
// O usa scripts/e2e-local.ps1, que levanta y detiene la API automáticamente.
//
// No usa FlutterSecureStorage ni la UI: habla con la API mediante ApiClient
// con el contexto business/branch que devuelve el login.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';

const _ownerEmail = 'owner-posly@posly.test';
const _ownerPassword = 'posly.end_';
const _defaultBaseUrl = 'http://127.0.0.1:8000';

final bool _e2eEnabled = Platform.environment['POSLY_E2E'] == '1';
final String _baseUrl =
    (Platform.environment['API_BASE_URL'] ?? _defaultBaseUrl).trim();

void main() {
  test(
    'E2E API: login, contexto, lecturas, CRUD de cliente y servicio',
    () async {
      final api = ApiClient(baseUrl: _baseUrl, requireHttps: false);
      final suffix = DateTime.now().toUtc().millisecondsSinceEpoch;
      String? token;
      String? customerId;
      String? productId;

      try {
        // -------------------------------------------------------------------
        // 1. Login y contexto multi-tenant
        // -------------------------------------------------------------------
        final loginResult = await api.request(
          'POST',
          'auth/login',
          auth: false,
          body: {
            'email': _ownerEmail,
            'password': _ownerPassword,
            'device_name': 'posly-e2e',
          },
        );

        final loginData = _asMap(loginResult.data, 'login');
        token = loginData['token'];
        expect(token, isA<String>(), reason: 'El login no devolvió un token.');
        expect((token as String).isNotEmpty, isTrue);

        final user = _asMap(loginData['user'], 'login.user');
        expect(user['email'], _ownerEmail);

        final memberships = _asList(
          loginData['memberships'],
          'login.memberships',
        );
        expect(
          memberships,
          isNotEmpty,
          reason: 'El usuario de prueba no tiene negocios activos.',
        );

        final membership = _asMap(memberships.first, 'login.memberships[0]');
        final business = _asMap(
          membership['business'],
          'login.memberships[0].business',
        );
        final branches = _asList(
          membership['branches'],
          'login.memberships[0].branches',
        );
        expect(
          branches,
          isNotEmpty,
          reason: 'El usuario de prueba no tiene sucursales activas.',
        );
        final branch = _asMap(
          branches.first,
          'login.memberships[0].branches[0]',
        );

        api.context.businessId = business['id'] as String;
        api.context.branchId = branch['id'] as String;

        expect(_nonEmptyId(api.context.businessId), isTrue);
        expect(_nonEmptyId(api.context.branchId), isTrue);

        // -------------------------------------------------------------------
        // 2. /auth/me con el contexto aplicado
        // -------------------------------------------------------------------
        final meResult = await api.request('GET', 'auth/me', token: token);
        final me = _asMap(meResult.data, 'auth/me');
        final meUser = _asMap(me['user'], 'auth/me.user');
        expect(meUser['email'], _ownerEmail);
        final meContext = _asMap(me['context'], 'auth/me.context');
        final meBusiness = _asMap(
          meContext['business'],
          'auth/me.context.business',
        );
        expect(meBusiness['id'], api.context.businessId);

        // -------------------------------------------------------------------
        // 3. Lecturas principales
        // -------------------------------------------------------------------
        final dashboard = await api.getJson('dashboard', token: token);
        _asMap(dashboard, 'dashboard');

        final products = await api.getJson(
          'products?per_page=10',
          token: token,
        );
        _asList(products, 'products');

        final inventory = await api.getJson(
          'inventory?per_page=10',
          token: token,
        );
        _asList(inventory, 'inventory');

        final customers = await api.getJson(
          'customers?per_page=10',
          token: token,
        );
        _asList(customers, 'customers');

        final sales = await api.getJson('sales?per_page=10', token: token);
        _asList(sales, 'sales');

        // -------------------------------------------------------------------
        // 4. CRUD de un cliente de prueba
        // -------------------------------------------------------------------
        final customerName = 'E2E Cliente $suffix';
        final createdCustomer = await api.postJson(
          'customers',
          token: token,
          body: {
            'full_name': customerName,
            'email': 'e2e+$suffix@posly.test',
            'phone': '5550000000',
            'notes': 'Registro temporal creado por api_e2e_test.dart',
          },
        );
        final createdCustomerData = _asMap(createdCustomer, 'customers.store');
        final customer = _asMap(
          createdCustomerData['customer'],
          'customers.store.customer',
        );
        customerId = customer['id'] as String;
        expect(_nonEmptyId(customerId), isTrue);
        expect(customer['full_name'], customerName);

        final updatedName = '$customerName (actualizado)';
        final updatedCustomer = await api.putJson(
          'customers/$customerId',
          token: token,
          body: {'full_name': updatedName, 'phone': '5551111111'},
        );
        final updatedCustomerData = _asMap(updatedCustomer, 'customers.update');
        expect(updatedCustomerData['full_name'], updatedName);
        expect(updatedCustomerData['phone'], '5551111111');

        final fetchedCustomer = await api.getJson(
          'customers/$customerId',
          token: token,
        );
        final fetchedCustomerData = _asMap(fetchedCustomer, 'customers.show');
        final fetchedCustomerModel = _asMap(
          fetchedCustomerData['customer'],
          'customers.show.customer',
        );
        expect(fetchedCustomerModel['full_name'], updatedName);

        // -------------------------------------------------------------------
        // 5. CRUD de un producto de servicio de prueba
        // -------------------------------------------------------------------
        final options = await api.getJson('catalog/options', token: token);
        final optionsData = _asMap(options, 'catalog/options');
        final units = _asList(optionsData['units'], 'catalog/options.units');
        expect(
          units,
          isNotEmpty,
          reason: 'El negocio no tiene unidades de medida configuradas.',
        );
        final unit = _asMap(units.first, 'catalog/options.units[0]');

        final serviceName = 'E2E Servicio $suffix';
        final sku = 'E2E-SVC-$suffix';
        final createdProduct = await api.postJson(
          'products',
          token: token,
          body: {
            'name': serviceName,
            'sku': sku,
            'base_uom_id': unit['id'],
            'product_type': 'service',
            'tracks_inventory': false,
            'is_active': true,
            'description': 'Producto temporal creado por api_e2e_test.dart',
          },
        );
        final createdProductData = _asMap(createdProduct, 'products.store');
        productId = createdProductData['id'] as String;
        expect(_nonEmptyId(productId), isTrue);
        expect(createdProductData['name'], serviceName);
        expect(createdProductData['sku'], sku);
        expect(createdProductData['product_type'], 'service');
        expect(createdProductData['tracks_inventory'], isFalse);

        final patchedServiceName = '$serviceName (actualizado)';
        final patchedProduct = await api.patchJson(
          'products/$productId',
          token: token,
          body: {
            'name': patchedServiceName,
            'description': 'Actualizado por api_e2e_test.dart',
          },
        );
        final patchedProductData = _asMap(patchedProduct, 'products.update');
        expect(patchedProductData['id'], productId);
        expect(patchedProductData['name'], patchedServiceName);

        final fetchedProduct = await api.getJson(
          'products/$productId',
          token: token,
        );
        final fetchedProductData = _asMap(fetchedProduct, 'products.show');
        expect(fetchedProductData['name'], patchedServiceName);

        // -------------------------------------------------------------------
        // 6. Notificaciones: marcar una como leída si existe alguna pendiente
        // -------------------------------------------------------------------
        final notifications = await api.getJson(
          'notifications?per_page=20',
          token: token,
        );
        final notificationList = _asList(notifications, 'notifications');
        Map<String, dynamic>? unreadNotification;
        for (final item in notificationList) {
          if (item is Map<String, dynamic> && item['read_at'] == null) {
            unreadNotification = item;
            break;
          }
        }

        if (unreadNotification == null) {
          // No hay notificaciones pendientes; no es un fallo del E2E.
          debugPrint(
            '[E2E] Sin notificaciones pendientes: se omite PATCH notifications/{id}/read.',
          );
        } else {
          final notificationId = unreadNotification['id'] as String;
          final readResult = await api.patchJson(
            'notifications/$notificationId/read',
            token: token,
          );
          final readData = _asMap(readResult, 'notifications.read');
          expect(readData['notification_id'], notificationId);
          expect(readData['read_at'], isA<String>());
        }

        // -------------------------------------------------------------------
        // 7. Borrado explícito (además del finally, para verificar DELETE)
        // -------------------------------------------------------------------
        final deletedProduct = await api.deleteJson(
          'products/$productId',
          token: token,
        );
        expect(deletedProduct, isNull);
        productId = null;

        final deletedCustomer = await api.deleteJson(
          'customers/$customerId',
          token: token,
        );
        expect(deletedCustomer, isNull);
        customerId = null;

        debugPrint('[E2E] Flujos completados contra $_baseUrl');
      } finally {
        // Limpieza defensiva: si el test falla a mitad, no dejamos registros
        // activos. Los DELETE son idempotentes para nuestro propósito.
        if (productId != null) {
          await _silentDelete(api, 'products/$productId', token);
        }
        if (customerId != null) {
          await _silentDelete(api, 'customers/$customerId', token);
        }
        if (token != null && token.isNotEmpty) {
          try {
            await api.request(
              'POST',
              'auth/logout',
              token: token,
              notifyUnauthorized: false,
            );
          } on ApiException {
            // La limpieza de datos ya ocurrió; el token puede revocarse luego.
          }
        }
      }
    },
    skip: _e2eEnabled
        ? false
        : 'Prueba E2E deshabilitada. Define POSLY_E2E=1 para ejecutarla.',
  );
}

Map<String, dynamic> _asMap(dynamic value, String label) {
  if (value is Map<String, dynamic>) return value;
  fail('$label: se esperaba un objeto JSON y se recibió ${value.runtimeType}.');
}

List<dynamic> _asList(dynamic value, String label) {
  if (value is List) return value;
  fail('$label: se esperaba una lista JSON y se recibió ${value.runtimeType}.');
}

bool _nonEmptyId(String? value) => value != null && value.isNotEmpty;

Future<void> _silentDelete(ApiClient api, String path, String? token) async {
  try {
    await api.deleteJson(path, token: token);
  } on ApiException {
    // 404 si ya estaba borrado, 401 si el login falló: no enmascarar el
    // error original del test con un fallo de limpieza.
  } on Exception {
    // Un fallo de red durante la limpieza tampoco debe ocultar el error real.
  }
}
