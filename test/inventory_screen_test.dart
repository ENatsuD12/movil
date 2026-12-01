import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/inventory/inventory_screen.dart';

void main() {
  testWidgets('inventario muestra existencias, conteos y transferencias demo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InventoryScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
            permissions: const <String>{},
            currentBranchId: 'demo-centro',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Existencias'), findsOneWidget);
    expect(find.text('Movimientos'), findsOneWidget);
    expect(find.text('Conteos'), findsOneWidget);
    expect(find.text('Transferencias'), findsOneWidget);
    expect(find.text('Leche entera 1 L'), findsOneWidget);
    expect(find.textContaining('Agotado'), findsWidgets);

    await tester.tap(find.text('Conteos'));
    await tester.pumpAndSettle();
    expect(find.text('CON-DEMO-001'), findsOneWidget);

    await tester.tap(find.text('Transferencias'));
    await tester.pumpAndSettle();
    expect(find.text('TR-DEMO-001'), findsOneWidget);
  });
}
