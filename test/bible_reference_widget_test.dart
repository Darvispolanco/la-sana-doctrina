import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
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

  test('normaliza nombres ordinales de libros a la numeracion biblica', () {
    expect(normalizeBibleBookNumbering('Segunda de Timoteo 3:5'), '2 Timoteo 3:5');
    expect(normalizeBibleBookNumbering('Primera de Corintios 13:4'), '1 Corintios 13:4');
    expect(normalizeBibleBookNumbering('Tercera de Juan 1:4'), '3 Juan 1:4');
    expect(normalizeBibleBookNumbering('Segunda carta a Timoteo 3:5'), '2 Timoteo 3:5');
    expect(normalizeBibleBookNumbering('Primera epístola a los Corintios 13:4'), '1 Corintios 13:4');
    expect(normalizeBibleBookNumbering('Tercera epistola de Juan 1:4'), '3 Juan 1:4');
  });

  testWidgets('separa dos libros distintos aunque el segundo comience con numero de capitulo',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: BibleReferenceText(
              text: 'Hechos 2:2, 2 Timoteo 3:5',
              contextText: 'Hechos 2:2, 2 Timoteo 3:5',
            ),
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final root = richText.text as TextSpan;
    final spans = root.children!.whereType<TextSpan>().toList();
    final first = spans.firstWhere((span) => span.text == 'Hechos 2:2');
    final second = spans.firstWhere((span) => span.text == '2 Timoteo 3:5');
    expect(first.recognizer, isNotNull);
    expect(second.recognizer, isNotNull);

    (second.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2 Timoteo 3:5'), findsOneWidget);
    expect(find.text('Hechos 2:2'), findsNothing);
  });

  testWidgets('separadores no mezclan libros numerados con la referencia anterior',
      (tester) async {
    const source = 'Hechos 2:2, 2 Timoteo 3:5; 1 Pedro 2:9';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: BibleReferenceText(text: source, contextText: source),
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final spans = (richText.text as TextSpan).children!.whereType<TextSpan>().toList();
    for (final reference in ['Hechos 2:2', '2 Timoteo 3:5', '1 Pedro 2:9']) {
      final span = spans.firstWhere((item) => item.text == reference);
      expect(span.recognizer, isNotNull, reason: reference);
    }

    final lastReference = spans.firstWhere((item) => item.text == '1 Pedro 2:9');
    (lastReference.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1 Pedro 2:9'), findsOneWidget);
    expect(find.text('Hechos 2:2'), findsNothing);
    expect(find.text('2 Timoteo 3:5'), findsNothing);
  });

  testWidgets('una lista con varias comas se reconoce como una sola cita',
      (tester) async {
    await openReference(tester, 'Juan 14:16-17,26,28-29');

    expect(find.text('Juan 14:16-17,26,28-29'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });

  testWidgets('las abreviaturas bíblicas comunes abren el pasaje correcto',
      (tester) async {
    for (final reference in [
      'Gn 1:1',
      'Is 55:8-9',
      'Hch 17:24-25',
      '1 Co 12:4-6',
      '2 Tim 2:15',
      '2 Tim. 2:15',
      '1 Co. 12:4-6',
      '1 P. 2:9',
      '3 Jn. 1:4',
      '1 Cor 13:4-7',
      'Sal 23:1',
      'Fil 4:13',
    ]) {
      await openReference(tester, reference);
      expect(find.text(reference), findsOneWidget, reason: reference);
      expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget, reason: reference);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('reconoce capítulos completos, libros de un capítulo y rangos entre capítulos',
      (tester) async {
    for (final reference in [
      'Romanos 1-3',
      'Judas 20-21',
      '2 Juan 7-9',
      'Isaías 52:13-53:12',
      'Juan 7:53-8:11',
    ]) {
      await openReference(tester, reference);
      expect(find.text(reference), findsOneWidget, reason: reference);
      expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget,
          reason: reference);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  test('normaliza diferencias conocidas entre RVR1960 y RV1909', () {
    expect(
      normalizeRv1909Location('2 Corintios', '13:14'),
      '13:13',
    );
    expect(
      normalizeRv1909Location('2 Corintios', '13:11-14'),
      '13:11-13',
    );
    expect(
      normalizeRv1909Location('Jonás', '1:17'),
      '2:1',
    );
    expect(
      normalizeRv1909Location('Jonás', '2:1-10'),
      '2:2-10',
    );
    expect(
      normalizeRv1909Location('Juan', '3:16'),
      '3:16',
    );
  });

  testWidgets('reconoce primera de Juan sin perder el número del libro',
      (tester) async {
    await openReference(tester, '1 Juan 2:20,27');

    expect(find.text('1 Juan 2:20,27'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });

  test('expande referencias encadenadas heredando el libro y el capítulo', () {
    expect(
      expandChainedBibleReferences(
        '1 Corintios 2:10-11; 3:16-17; 12:11',
      ),
      equals([
        '1 Corintios 2:10-11',
        '1 Corintios 3:16-17',
        '1 Corintios 12:11',
      ]),
    );
    expect(
      expandChainedBibleReferences('Juan 14:16-17; 26'),
      equals(['Juan 14:16-17', 'Juan 14:26']),
    );
    expect(
      expandChainedBibleReferences(
        'Job 1:1-5; 2:1-13; 3–31; 32–37; 38–42',
        bookChapterCount: 42,
      ),
      equals([
        'Job 1:1-5',
        'Job 2:1-13',
        'Job 3–31',
        'Job 32–37',
        'Job 38–42',
      ]),
    );
  });

  testWidgets('una referencia encadenada abre el diálogo como una sola cita',
      (tester) async {
    const reference = '1 Corintios 2:10-11; 3:16-17; 12:11';
    await openReference(tester, reference);

    expect(find.text(reference), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });

  testWidgets('Cantar de los Cantares abre el diálogo contextual',
      (tester) async {
    await openReference(tester, 'Cantar de los Cantares 2:1');

    expect(find.text('Cantar de los Cantares 2:1'), findsOneWidget);
    expect(find.text('REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN'), findsOneWidget);
  });
  testWidgets('la normalización ordinal no duplica ni corta el texto visible', (tester) async {
    const source = 'Segunda de Timoteo 3:5';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BibleReferenceText(text: source, contextText: source),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    expect((richText.text as TextSpan).toPlainText(), '2 Timoteo 3:5');
  });

}
