import 'dart:convert';

import '../lib/main.dart';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resuelve referencias contenidas dentro del alcance de un comentario', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final corpus = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = corpus['commentaries'] as Map<String, dynamic>;
    for (final reference in <String>[
      'juan 17:3',
      'salmos 19:1-4',
      'juan 14:21',
      'santiago 1:22-25',
      'juan 1:18',
      'salmos 145:3',
      'juan 14:26',
      'juan 15:26',
      'efesios 2:8-10',
    ]) {
      expect(
        findCuratedCommentaryForReference(commentaries, reference),
        isNotNull,
        reason: '$reference debe encontrar un comentario cuyo alcance lo incluya.',
      );
    }
  });

  test('el corpus exegético contiene comentarios completos y documentados', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final corpus = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = corpus['commentaries'] as Map<String, dynamic>;

    expect(commentaries, isNotEmpty);
    expect(commentaries.length, greaterThanOrEqualTo(86),
        reason: 'El corpus debe conservar los comentarios ya incorporados.');
    expect(commentaries, contains('2 timoteo 2:15'));
    for (final requiredPassage in <String>[
      'juan 1:1-18',
      'juan 14:16-26',
      'deuteronomio 6:4',
      'mateo 3:16-17',
      'hechos 5:3-4',
      'colosenses 2:9',
      'juan 15:26',
      'juan 20:28',
      'efesios 1:3-14',
      'filipenses 2:5-11',
      'colosenses 1:15-20',
      'juan 16:13-15',
      'romanos 8:1',
      'efesios 2:8-10',
      'hebreos 2:14-18',
      'hechos 17:11',
      'juan 3:16-17',
      'juan 17:24',
      'hechos 13:2',
      'efesios 2:18',
      'genesis 1:1',
      'hechos 17:24-25',
      'hebreos 9:14',
      'romanos 8:26-27',
      'juan 5:19-23',
      'romanos 5:1',
      'romanos 12:1-2',
      'galatas 5:22-23',
      'galatas 1:6-9',
      'juan 17',
      'santiago 1:17',
      'apocalipsis 21:1-5',
      'efesios 4:4-6',
      'efesios 4:11-16',
      'hebreos 1:1-12',
      'hebreos 4:14-16',
      'tito 3:4-7',
      'galatas 4:4-7',
      'hechos 1:8',
      '1 corintios 8:4-6',
      'numeros 23:19',
      '1 juan 4:1-6',
      'lucas 24:25-27',
      'mateo 4:1-11',
      'genesis 12:1-3',
      'galatas 6:1-2',
      'juan 6:38',
      'lucas 24:36-43',
      'efesios 4:30',
      'filipenses 3:20-21',
      'juan 14:28',
      'hechos 2:1-4',
      '2 timoteo 3:14-17',
      'marcos 10:42-45',
      'romanos 3:21-26',
      'romanos 8:14-17',
      'lucas 1:35',
      'judas 3',
      'hechos 17:30-31',
      'efesios 1:1-2',
      'genesis 3:1-24',
      'colosenses 3:17',
      'juan 4:23-24',
      'juan 8:58',
      'santiago 1:1',
      '1 tesalonicenses 5:19-22',
      'hechos 17:1-9',
      'lucas 24:44-49',
      '1 corintios 2:10-16',
      'jeremias 9:23-24',
      'juan 1:1-3',
      'juan 17:1-5',
      'mateo 28:16-20',
      'hebreos 1:1-4',
      '2 corintios 13:14',
      'juan 10:17-18',
      'juan 10:27-30',
      'hechos 5:1-11',
      '1 corintios 12:4-11',
      'romanos 8:1-11',
      'salmos 90:1-4',
      '1 samuel 15:10-21',
      'isaias 45:1-7',
      'jeremias 31:31-34',
      'tito 2:11-14',
      'romanos 9:5',
      'juan 4:6',
      'romanos 5:8',
      'lucas 22:39-46',
      '1 juan 2:1-2',
      'romanos 8:18-25',
      'efesios 2:1-7',
      'juan 16:7-12',
      'romanos 8:12-13',
      'romanos 5:1-11',
      'romanos 6:1-23',
      'galatas 5:16-25',
      'romanos 3:27-28',
      'tito 3:4-8',
      'genesis 1:2',
      'numeros 11:25-29',
      'jueces 6:34',
      'salmos 51:11',
      'salmos 9:10',
      'salmos 20:7',
      'salmos 105:1-3',
      'salmos 86:10',
      'exodo 6:2-8',
      'numeros 24:16',
      'salmos 7:17',
      'salmos 47:2',
      'genesis 28:3',
      'genesis 35:11',
      'exodo 15:22-26',
      'exodo 17:8-16',
      'jueces 6:11-24',
      'levitico 11:44-45',
      'levitico 20:7-8',
      '2 corintios 7:1',
      'salmos 19:14',
      '1 samuel 2:3',
      'salmos 25:8',
      'marcos 10:18',
      'salmos 36:5',
      'job 12:13',
      'salmos 94:12',
      'exodo 31:1-5',
      '2 samuel 23:2',
      'marcos 3:22-30',
      'genesis 5:1-2',
      'proverbios 30:1-4',
      'juan 3:13',
      '2 samuel 23:1',
      'ezequiel 2:1-2',
      'hechos 28:25-27',
      'isaias 48:17',
      'mateo 2:1-6',
      'marcos 14:61-62',
      'marcos 2:1-12',
      'lucas 5:17-26',
      'mateo 27:45-46',
      'marcos 15:33-34',
      'juan 9:38',
      'salmos 82:6',
    ]) {
      expect(commentaries, contains(requiredPassage));
    }
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      final sections = commentary['sections'] as List<dynamic>;

      expect(commentary['title'], isA<String>(), reason: entry.key);
      expect(commentary['scope'], isA<String>(), reason: entry.key);
      expect(sections, hasLength(9), reason: entry.key);
      const requiredHeadings = <String>[
        'Marco literario e histórico',
        'Contexto anterior',
        'Voz y destinatarios',
        'Exposición del versículo o pasaje',
        'Términos y expresiones clave',
        'Contexto posterior',
        'Alcance doctrinal y cautelas',
        'Síntesis exegética',
        'Conclusión y aplicación contextual',
      ];
      // Incluye el grupo legado normalizado en el lote de mantenimiento actual.
      const strictlyStructuredPassages = <String>{
        '1 reyes 18:17-40',
        '2 crónicas 18:1-34',
        '2 reyes 17:7-18',
        'jeremias 6:13-14',
        'miqueas 3:1-12',
        'filipenses 3:20-21',
        'juan 14:28',
        '1 samuel 15:10-21',
        'hechos 2:1-4',
        '2 timoteo 3:14-17',
        'marcos 10:42-45',
        'romanos 3:21-26',
        'romanos 8:14-17',
        'lucas 1:35',
        'judas 3',
        'hechos 17:30-31',
        'efesios 1:1-2',
        'genesis 3:1-24',
        'colosenses 3:17',
        'juan 4:23-24',
        'juan 8:58',
        'santiago 1:1',
        '1 tesalonicenses 5:19-22',
        'hechos 17:1-9',
        'lucas 24:44-49',
        '1 corintios 2:10-16',
        'jeremias 9:23-24',
        'juan 1:1-3',
        'juan 17:1-5',
        'mateo 28:16-20',
        'hebreos 1:1-4',
        '2 corintios 13:14',
        'levitico 11:44-45',
        'levitico 20:7-8',
        '2 corintios 7:1',
        'salmos 19:14',
        'salmos 9:10',
        'salmos 20:7',
        'salmos 105:1-3',
        'salmos 86:10',
        'exodo 6:2-8',
        'numeros 24:16',
        'salmos 7:17',
        'salmos 47:2',
        'genesis 28:3',
        'genesis 35:11',
        'exodo 15:22-26',
        'exodo 17:8-16',
        'jueces 6:11-24',
        '1 samuel 2:3',
        'salmos 25:8',
        'marcos 10:18',
        'salmos 36:5',
        'job 12:13',
        'salmos 94:12',
        'exodo 31:1-5',
        '2 samuel 23:2',
        'marcos 3:22-30',
        'genesis 5:1-2',
        'proverbios 30:1-4',
        'juan 3:13',
        '2 samuel 23:1',
        'ezequiel 2:1-2',
        'hechos 28:25-27',
        'isaias 48:17',
        'mateo 2:1-6',
        'marcos 14:61-62',
        'marcos 2:1-12',
        'lucas 5:17-26',
        'mateo 27:45-46',
        'marcos 15:33-34',
        'juan 9:38',
        'salmos 82:6',
      };
      if (strictlyStructuredPassages.contains(entry.key)) {
        expect(sections.map((section) => section[0]), requiredHeadings,
            reason: 'La estructura editorial debe respetar los nueve apartados requeridos.');
      }
      for (final section in sections) {
        expect(section, isA<List<dynamic>>(), reason: entry.key);
        expect(section, hasLength(2), reason: entry.key);
        expect(section[0].toString().trim(), isNotEmpty, reason: entry.key);
        expect(section[1].toString().trim().length, greaterThan(120),
            reason: 'El apartado ${section[0]} de ${entry.key} es demasiado breve.');
      }
      expect(commentary['biblicalReferences'], isNotEmpty, reason: entry.key);
      expect(commentary['bibliography'], isNotEmpty, reason: entry.key);
    }
  });
}
