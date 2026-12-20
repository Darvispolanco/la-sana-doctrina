import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el Estudio 109 mantiene diez secciones desarrolladas y referencias normalizadas', () {
    final study = studyCatalog.singleWhere((item) => item.number == '109');
    expect(study.sections, hasLength(10));
    for (final section in study.sections) {
      expect(section.title.trim(), isNotEmpty);
      expect(section.content.trim().length, greaterThan(400));
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('las referencias principales del Estudio 109 resuelven comentario exegético', () async {
    final base = jsonDecode(await rootBundle.loadString('assets/exegesis/passage_commentaries.json')) as Map<String, dynamic>;
    final commentaries = Map<String, dynamic>.from(base['commentaries'] as Map);
    const addenda = <String>[
      'study_054_addendum.json', 'study_056_addendum.json', 'study_065_addendum.json',
      'study_068_addendum.json', 'study_069_addendum.json', 'study_070_addendum.json',
      'study_071_addendum.json', 'study_072_addendum.json', 'study_073_addendum.json',
      'study_074_addendum.json', 'study_075_addendum.json', 'study_076_addendum.json',
      'study_077_addendum.json', 'study_078_addendum.json', 'corpus_quality_repairs.json',
      'study_079_addendum.json', 'study_080_addendum.json', 'study_081_addendum.json',
      'study_082_addendum.json', 'study_083_addendum.json', 'study_084_addendum.json',
      'study_085_addendum.json', 'study_086_addendum.json', 'study_087_addendum.json',
      'study_088_addendum.json', 'study_089_addendum.json', 'study_090_addendum.json',
      'study_091_addendum.json', 'study_093_addendum.json', 'study_094_addendum.json',
      'study_095_addendum.json', 'study_096_addendum.json', 'study_100_addendum.json',
      'study_101_addendum.json', 'study_104_addendum.json',
    ];
    for (final file in addenda) {
      final data = jsonDecode(await rootBundle.loadString('assets/exegesis/$file')) as Map<String, dynamic>;
      commentaries.addAll(Map<String, dynamic>.from(data['commentaries'] as Map? ?? const {}));
    }

    const required = <String>[
      'Nehemías 8:8', 'Lucas 24:27', '2 Timoteo 2:15', '2 Pedro 3:15-16',
      'Romanos 3:21-31', '1 Corintios 8:1-13', '1 Corintios 9:1-27',
      '1 Corintios 10:1-33', '2 Timoteo 3:16-17', 'Lucas 1:1-4',
      'Hechos 17:1-9', '1 Corintios 11:17-34', 'Salmos 23:1-6',
      'Proverbios 26:4-5', 'Mateo 13:1-23', 'Apocalipsis 1:1-3',
      'Mateo 5:3', 'Juan 1:1', 'Romanos 3:25', 'Filipenses 2:6-11',
      'Lucas 24:25-27', 'Lucas 24:44-47', 'Hechos 17:11', 'Romanos 15:4',
      'Hebreos 1:1-3', 'Mateo 27:5', 'Hechos 1:18', 'Romanos 3:28',
      'Santiago 2:24', 'Juan 5:39', 'Juan 14:16-17', 'Juan 14:26',
      'Juan 16:13', '2 Pedro 1:20-21', 'Santiago 1:22-25',
    ];
    final unresolved = <String>[];
    for (final reference in required) {
      if (findCuratedCommentaryForReference(commentaries, reference) == null) {
        unresolved.add(reference);
      }
    }
    expect(unresolved, isEmpty, reason: 'Referencias del Estudio 109 sin comentario: ${unresolved.join('; ')}');
  });
}
