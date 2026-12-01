import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posly/core/api/api_client.dart';
import 'package:posly/features/reports/notifications_screen.dart';
import 'package:posly/features/reports/reports_screen.dart';

void main() {
  testWidgets('reportes demo muestra resumen y todas las pestañas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportsScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
            permissions: const <String>{},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Resumen'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Inventario'), findsOneWidget);
    expect(find.text('Caja'), findsOneWidget);
    expect(find.text('Cartera'), findsOneWidget);
    expect(find.text('Compras'), findsOneWidget);
    expect(find.textContaining('Ventas'), findsWidgets);
    expect(find.textContaining('Ganancia bruta'), findsOneWidget);

    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    expect(find.text('Leche entera 1 L'), findsOneWidget);

    await tester.tap(find.text('Inventario'));
    await tester.pumpAndSettle();
    expect(find.text('Valor a costo'), findsOneWidget);

    await tester.tap(find.text('Caja'));
    await tester.pumpAndSettle();
    expect(find.text('Diferencia'), findsOneWidget);

    await tester.tap(find.text('Cartera'));
    await tester.pumpAndSettle();
    expect(find.text('Cartera total'), findsOneWidget);

    await tester.tap(find.text('Compras'));
    await tester.pumpAndSettle();
    expect(find.text('Pendiente'), findsOneWidget);
  });

  testWidgets('notificaciones demo se pueden marcar como leídas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationsScreen(
            api: ApiClient(),
            token: null,
            isDemo: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 no leídas'), findsOneWidget);
    expect(find.text('Existencia baja'), findsOneWidget);
    expect(find.text('Pedido nuevo'), findsOneWidget);

    await tester.tap(find.text('Marcar todas'));
    await tester.pumpAndSettle();
    expect(find.text('0 no leídas'), findsOneWidget);
  });
}
