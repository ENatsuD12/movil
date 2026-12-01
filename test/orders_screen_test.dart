import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/orders/orders_screen.dart';

void main() {
  testWidgets('pedidos demo muestra bandeja, detalle y conciliación', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrdersScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
            permissions: const <String>{},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pedidos'), findsOneWidget);
    expect(find.text('Conciliación'), findsOneWidget);
    expect(find.text('PED-DEMO-001'), findsOneWidget);
    expect(find.text('PED-DEMO-002'), findsOneWidget);
    expect(find.textContaining('Modo demostración'), findsOneWidget);

    await tester.tap(find.text('PED-DEMO-001'));
    await tester.pumpAndSettle();
    expect(find.text('Leche entera 1 L'), findsOneWidget);
    expect(find.textContaining('María López'), findsWidgets);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Conciliación'));
    await tester.pumpAndSettle();
    expect(find.text('PED-DEMO-003'), findsOneWidget);
    expect(find.text('Conciliación de pagos'), findsOneWidget);
  });
}
