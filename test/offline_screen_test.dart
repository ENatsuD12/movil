import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/offline/offline_screen.dart';

void main() {
  testWidgets('sincronización demo muestra asignación, cola y conflictos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyncScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
            permissions: const <String>{},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asignación offline activa'), findsOneWidget);
    expect(find.textContaining('Operaciones pendientes'), findsOneWidget);
    expect(find.textContaining('Conflictos'), findsOneWidget);
    expect(find.textContaining('Leche entera 1 L'), findsWidgets);
    expect(find.text('sale.create · pending'), findsOneWidget);
  });
}
