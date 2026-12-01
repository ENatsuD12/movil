import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/catalog/catalog_screen.dart';

void main() {
  testWidgets('catálogo muestra productos en modo demo', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
            permissions: const <String>{},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Leche entera 1 L'), findsOneWidget);
    expect(find.textContaining('REF-600'), findsOneWidget);
    expect(find.text('Nuevo'), findsOneWidget);
  });
}
