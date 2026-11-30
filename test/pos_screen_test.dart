import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/pos/pos_screen.dart';

void main() {
  testWidgets('el POS muestra venta, historial, caja y clientes en demo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PosScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
            permissions: const <String>{},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Venta'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('Caja'), findsOneWidget);
    expect(find.text('Clientes'), findsOneWidget);
    expect(find.textContaining('Modo demostración'), findsOneWidget);
    expect(find.textContaining('Carrito'), findsOneWidget);
    expect(find.text('Cobrar'), findsOneWidget);

    await tester.tap(find.text('Caja'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Caja no disponible'), findsOneWidget);
  });
}
