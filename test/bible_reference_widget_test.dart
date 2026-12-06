import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('al pulsar una referencia se abre el pasaje bíblico correcto',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: BibleReferenceText(
              text: 'Lee Juan 1:1-3 para comprobarlo.',
              contextText: 'Juan 1:1-3 presenta al Verbo en relación con Dios.',
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.textContaining('Lee Juan 1:1-3'));
    await tester.pumpAndSettle();

    expect(find.text('Juan 1:1-3'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);

    final passageTexts = tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    );
    expect(
      passageTexts.any(
        (widget) => (widget.data ?? '').contains('En el principio'),
      ),
      isTrue,
      reason: 'La referencia Juan 1:1-3 debe mostrar el texto de Juan 1.',
    );
  });

  testWidgets('reconoce listas de versículos con varias comas',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: BibleReferenceText(
              text: 'Consulta Juan 14:16-17,26,28-29.',
              contextText: 'Juan 14:16-17,26,28-29 reúne varias promesas de Jesús.',
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.textContaining('Consulta Juan 14:16-17,26,28-29'));
    await tester.pumpAndSettle();

    expect(find.text('Juan 14:16-17,26,28-29'), findsOneWidget);
    final passageTexts = tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    );
    expect(
      passageTexts.any((widget) =>
          (widget.data ?? '').contains('Consolador') &&
          (widget.data ?? '').contains('antes que se haga')),
      isTrue,
      reason: 'Debe incluir los versículos enumerados después de cada coma.',
    );
  });


  testWidgets('Cantar de los Cantares abre también el contexto inmediato',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: BibleReferenceText(
              text: 'Consulta Cantar de los Cantares 2:1.',
              contextText: 'Cantar de los Cantares 2:1 describe una imagen poética.',
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.textContaining('Consulta Cantar de los Cantares 2:1'));
    await tester.pumpAndSettle();

    expect(find.text('Cantar de los Cantares 2:1'), findsOneWidget);
    expect(
      find.text('No se pudo completar el análisis contextual de esta cita.'),
      findsNothing,
    );
  });

}
