import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/purchasing/purchasing_screen.dart';

void main() {
  testWidgets(
    'compras muestra proveedores, visitas, compras y reposición demo',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PurchasingScreen(
              api: ApiClient(),
              token: null,
              isDemo: true,
              permissions: const <String>{},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proveedores'), findsOneWidget);
      expect(find.text('Visitas'), findsOneWidget);
      expect(find.text('Compras'), findsOneWidget);
      expect(find.text('Reposición'), findsOneWidget);
      expect(find.text('Distribuidora del Norte'), findsOneWidget);
      expect(find.textContaining('Modo demostración'), findsOneWidget);

      await tester.tap(find.text('Visitas'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ofertas pendientes'), findsOneWidget);
      expect(find.textContaining('Leche entera 1 L'), findsOneWidget);

      await tester.tap(find.text('Compras'));
      await tester.pumpAndSettle();
      expect(find.text('C-DEMO-001'), findsOneWidget);

      await tester.tap(find.text('Reposición'));
      await tester.pumpAndSettle();
      expect(find.text('Faltantes'), findsOneWidget);
      expect(find.text('LC-DEMO-001'), findsOneWidget);
    },
  );
}
