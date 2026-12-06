import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';

Future<void> openReference(WidgetTester tester, String reference) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1;

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: BibleReferenceText(
            text: reference,
            contextText: reference,
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.byType(RichText));
  // The dialog contains an intentionally animated loading indicator while
  // the offline Bible is read. Pump the route transition without waiting for
  // every animation in the dialog to settle.
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('una cita con rango abre el diálogo con la referencia exacta',
      (tester) async {
    await openReference(tester, 'Juan 1:1-3');

    expect(find.text('Juan 1:1-3'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });

  testWidgets('una lista con varias comas se reconoce como una sola cita',
      (tester) async {
    await openReference(tester, 'Juan 14:16-17,26,28-29');

    expect(find.text('Juan 14:16-17,26,28-29'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });

  testWidgets('Cantar de los Cantares abre el diálogo contextual',
      (tester) async {
    await openReference(tester, 'Cantar de los Cantares 2:1');

    expect(find.text('Cantar de los Cantares 2:1'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });
}
