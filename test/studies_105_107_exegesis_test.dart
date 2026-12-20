import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:la_sana_doctrina/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('las referencias encadenadas distinguen libros numerados de capítulos', () {
    expect(
      expandChainedBibleReferences('Hechos 2:2; 2 Timoteo 3:5'),
      <String>['Hechos 2:2', '2 Timoteo 3:5'],
    );
    expect(
      expandChainedBibleReferences('Juan 1:1-14; 14:26; 15:26'),
      <String>['Juan 1:1-14', 'Juan 14:26', 'Juan 15:26'],
    );
    expect(
      expandChainedBibleReferences('2 Reyes 17:7-23; 25:1-21'),
      <String>['2 Reyes 17:7-23', '2 Reyes 25:1-21'],
    );
  });

  test('los estudios 105 a 107 conservan referencias completas y resolubles', () async {
    final baseText = await rootBundle.loadString('assets/exegesis/passage_commentaries.json');
    final base = jsonDecode(baseText) as Map<String, dynamic>;
    final repairsText = await rootBundle.loadString('assets/exegesis/corpus_quality_repairs.json');
    final repairs = jsonDecode(repairsText) as Map<String, dynamic>;
    final commentaries = Map<String, dynamic>.from(base['commentaries'] as Map)
      ..addAll(Map<String, dynamic>.from(repairs['commentaries'] as Map));

    final required = <String>[
      'deuteronomio 18:15-22',
      '1 samuel 3:19-21',
      'jeremias 1:4-10',
      '2 reyes 17:7-23',
      '2 cronicas 36:14-21',
      'exodo 3:1-12',
      'isaias 6:1-13',
      'amos 5:21-24',
      'oseas 1:1-3:5',
      'genesis 3:1-19',
      'exodo 12:1-14:31',
      'levitico 16:1-34',
      'hebreos 9:1-15',
    ];
    for (final reference in required) {
      final commentary = findCuratedCommentaryForReference(commentaries, reference);
      expect(commentary, isNotNull, reason: '$reference debe resolver una exégesis.');
      final sections = commentary!['sections'] as List<dynamic>;
      expect(sections, hasLength(9), reason: '$reference debe tener nueve apartados.');
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in sections) {
        expect(section, hasLength(2));
        expect(section[0].toString().trim(), isNotEmpty);
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }

    for (final number in <String>['105', '106', '107']) {
      final study = studyCatalog.singleWhere((item) => item.number == number);
      expect(study.sections, hasLength(10));
      for (final section in study.sections) {
        expect(section.references.trim(), isNotEmpty);
        expect(section.content.trim().length, greaterThan(400));
      }
    }
  });
}
