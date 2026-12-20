import 'dart:convert';

import '../lib/main.dart';
import '../lib/study_data.dart';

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

  test('Oseas 6:6 tiene nueve apartados y se resuelve desde el corpus', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final corpus = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = corpus['commentaries'] as Map<String, dynamic>;
    final direct = commentaries['oseas 6:6'];
    expect(direct, isA<Map<String, dynamic>>());
    expect(
      findCuratedCommentaryForReference(commentaries, 'oseas 6:6'),
      same(direct),
    );
    final commentary = direct as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('las seis unidades pendientes del Estudio 68 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_068_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'isaias 32:15-20',
      'zacarias 8:14-19',
      'ezequiel 37:24-28',
      'isaias 26:1-6',
      'salmos 4:1-8',
      'salmos 37:34-40',
    ]));
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    merged.addAll(commentaries);
    for (final reference in <String>[
      'isaias 32:17',
      'zacarias 8:16-19',
      'ezequiel 37:26',
      'isaias 26:3-4',
      'salmos 4:8',
      'salmos 37:37',
    ]) {
      expect(
        findCuratedCommentaryForReference(merged, reference),
        isNotNull,
        reason: 'La referencia del Estudio 68 debe resolver un comentario.',
      );
    }
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las dos unidades pendientes del Estudio 69 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_069_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'ezequiel 34:2-4',
      '1 tesalonicenses 2:3-5',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    final study68Source = await rootBundle.loadString(
      'assets/exegesis/study_068_addendum.json',
    );
    final study68 = jsonDecode(study68Source) as Map<String, dynamic>;
    merged.addAll(study68['commentaries'] as Map<String, dynamic>);
    merged.addAll(commentaries);
    expect(
      findCuratedCommentaryForReference(merged, 'ezequiel 34:2-4'),
      isNotNull,
    );
    expect(
      findCuratedCommentaryForReference(merged, '1 tesalonicenses 2:3-5'),
      isNotNull,
    );
  });

  test('las cinco unidades pendientes del Estudio 70 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_070_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      '2 samuel 24:15-17',
      'daniel 9:20-23',
      'daniel 10:13',
      'apocalipsis 12:7',
      'lucas 20:34-36',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
    ]) {
      final source = await rootBundle.loadString(asset);
      final segment = jsonDecode(source) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in <String>[
      '2 samuel 24:15-17',
      'daniel 9:20-23',
      'daniel 10:13',
      'apocalipsis 12:7',
      'lucas 20:34-36',
    ]) {
      expect(
        findCuratedCommentaryForReference(merged, reference),
        isNotNull,
      );
    }
  });

  test('la referencia pendiente del Estudio 72 tiene exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_072_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['mateo 25:14-30'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    expect(
      findCuratedCommentaryForReference(merged, 'mateo 25:14-30'),
      isNotNull,
    );
  });

  test('las diez unidades pendientes del Estudio 73 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_073_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'levitico 19:35-36',
      'lucas 14:28-30',
      'proverbios 18:9',
      'proverbios 18:15',
      'proverbios 22:7',
      'proverbios 25:16',
      'genesis 41:33-36',
      'santiago 1:10-11',
      'lucas 16:19-31',
      'tito 3:14',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las quince unidades pendientes del Estudio 74 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_074_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'genesis 1:27-28',
      'santiago 3:9',
      'malaquias 2:14',
      'santiago 1:19',
      'efesios 2:8-9',
      'proverbios 19:2',
      'salmos 127:3-5',
      'marcos 10:13-16',
      'proverbios 18:13',
      'marcos 7:9-13',
      'proverbios 21:5',
      'levitico 19:32',
      'salmos 82:3-4',
      'proverbios 4:1-7',
      '2 corintios 12:9',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las dieciocho unidades pendientes del Estudio 75 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_075_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      '1 corintios 15:20-23',
      'lucas 23:43',
      '1 corintios 15:51-54',
      '1 corintios 15:42-44',
      '1 corintios 15:21-22',
      '1 corintios 15:20-22',
      'lucas 23:39-43',
      '1 corintios 15:18',
      '1 corintios 15:35-54',
      '1 corintios 15:51-53',
      'job 19:25-27',
      '2 corintios 12:2-4',
      '1 corintios 15:12-20',
      'romanos 8:11',
      '1 corintios 15:25-26',
      '1 corintios 15:58',
      '1 corintios 15:20-26',
      '1 corintios 15:24-28',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las seis unidades pendientes del Estudio 76 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_076_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'lucas 22:7-20',
      'mateo 8:11',
      'hechos 2:41-42',
      '1 pedro 5:2-3',
      'juan 16:14',
      'efesios 2:18-22',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
    for (final reference in <String>[
      'lucas 22:14-20',
      'lucas 22:7-16',
      'lucas 22:19',
      'lucas 22:20',
      'lucas 22:16-18',
      'lucas 22:19-20',
    ]) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las ocho unidades pendientes del Estudio 77 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_077_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'filipenses 2:9-11',
      '1 juan 2:18-23',
      '2 tesalonicenses 3:6-13',
      '2 tesalonicenses 1:5-10',
      '1 corintios 15:54-57',
      '2 timoteo 4:7-8',
      '1 corintios 16:22',
      'galatas 5:5',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las quince unidades pendientes del Estudio 78 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_078_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'juan 15:18-20',
      '2 timoteo 3:12',
      'juan 3:19-21',
      '1 pedro 4:15-16',
      'isaias 53:3',
      'juan 16:1-4',
      'hechos 9:1-22',
      'hechos 11:19-21',
      '1 corintios 4:12-13',
      '1 pedro 5:1-4',
      'proverbios 29:25',
      '2 timoteo 4:6-8',
      '1 tesalonicenses 1:6-8',
      '1 tesalonicenses 2:14',
      'filipenses 1:27-28',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
      'assets/exegesis/study_077_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las veinticuatro unidades pendientes del Estudio 79 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_079_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'zacarias 3:1-5',
      'apocalipsis 12:10-11',
      'isaias 14:4-15',
      'ezequiel 28:1-19',
      '1 tesalonicenses 3:5',
      'job 2:1-10',
      'lucas 8:26-39',
      'mateo 8:28-32',
      'marcos 5:1-20',
      'salmos 103:20-21',
      'lucas 4:36',
      'lucas 11:20',
      'hebreos 2:14-15',
      'efesios 1:20-23',
      '2 corintios 10:3-5',
      '1 juan 5:4',
      'salmos 119:105',
      '1 timoteo 4:1-5',
      '2 pedro 2:1-3',
      'juan 9:1-3',
      '2 tesalonicenses 3:3',
      'romanos 8:11-17',
      '1 corintios 15:57-58',
      'judas 6',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
      'assets/exegesis/study_077_addendum.json',
      'assets/exegesis/study_078_addendum.json',
      'assets/exegesis/corpus_quality_repairs.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las quince unidades pendientes del Estudio 80 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_080_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'salmos 9:7-10',
      'isaias 6:3',
      'juan 15:22',
      'efesios 2:8-10',
      'colosenses 1:21-23',
      '2 pedro 2:4',
      'salmos 10:14-18',
      'miqueas 6:8',
      'santiago 3:1',
      '2 timoteo 4:1-5',
      '1 juan 4:17-18',
      'salmos 98:7-9',
      '1 pedro 4:5-7',
      'hebreos 4:12-13',
      'galatas 5:6',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
      'assets/exegesis/study_077_addendum.json',
      'assets/exegesis/study_078_addendum.json',
      'assets/exegesis/study_079_addendum.json',
      'assets/exegesis/corpus_quality_repairs.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las veintiséis unidades pendientes del Estudio 81 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_081_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'isaias 66:22-23',
      'zacarias 2:10-11',
      'isaias 52:1',
      'zacarias 14:20-21',
      'isaias 60:19-20',
      'juan 1:4-9',
      '2 corintios 6:16',
      'isaias 25:8',
      'isaias 35:10',
      'juan 4:10-14',
      '1 juan 5:4',
      'ezequiel 47:1-12',
      'zacarias 14:8',
      'isaias 2:2-4',
      'isaias 60:1-5',
      'apocalipsis 14:1',
      'genesis 1:26-27',
      'salmos 86:9',
      'zacarias 14:7',
      'salmos 24:1',
      '2 pedro 1:19-21',
      'romanos 8:26-27',
      'ezequiel 37:26-27',
      '1 juan 5:4-5',
      'isaias 32:16-18',
      'isaias 60:3-11',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
      'assets/exegesis/study_077_addendum.json',
      'assets/exegesis/study_078_addendum.json',
      'assets/exegesis/study_079_addendum.json',
      'assets/exegesis/study_080_addendum.json',
      'assets/exegesis/corpus_quality_repairs.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las catorce unidades pendientes del Estudio 82 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_082_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'exodo 22:21-27',
      'genesis 15:1-6',
      'deuteronomio 21:22-23',
      'ezequiel 36:26-27',
      'santiago 1:22-25',
      'miqueas 6:8',
      'amos 5:21-24',
      'proverbios 1:7-9',
      'salmos 119:97-105',
      'filipenses 2:8',
      'romanos 7:4-6',
      'levitico 11:1-15:33',
      'miqueas 6:6-8',
      'galatas 5:1-6',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
      'assets/exegesis/study_077_addendum.json',
      'assets/exegesis/study_078_addendum.json',
      'assets/exegesis/study_079_addendum.json',
      'assets/exegesis/study_080_addendum.json',
      'assets/exegesis/study_081_addendum.json',
      'assets/exegesis/corpus_quality_repairs.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      merged.addAll(segment['commentaries'] as Map<String, dynamic>);
    }
    merged.addAll(commentaries);
    for (final reference in commentaries.keys) {
      expect(findCuratedCommentaryForReference(merged, reference), isNotNull);
    }
  });

  test('las tres unidades pendientes del Estudio 83 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_083_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'salmos 19:1-6',
      'efesios 1:17-18',
      'hebreos 4:2',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las seis unidades pendientes del Estudio 84 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_084_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'lucas 8:1',
      'hechos 13:1-3',
      'hechos 13:16-41',
      '1 tesalonicenses 2:7-8',
      'filipenses 1:15-18',
      'filemon 8-9',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las ocho unidades pendientes del Estudio 85 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_085_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'mateo 4:19',
      'lucas 14:25-33',
      'lucas 11:1-4',
      'proverbios 9:9',
      '1 pedro 5:5',
      '1 timoteo 4:7-8',
      'santiago 3:1-12',
      '1 tesalonicenses 2:7-12',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las cuatro unidades pendientes del Estudio 86 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_086_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'efesios 1:16-19',
      '1 corintios 4:6',
      'santiago 1:19-21',
      'salmos 19:12-14',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las cinco unidades pendientes del Estudio 87 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_087_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'santiago 1:17-18',
      '1 juan 2:3-6',
      '1 juan 2:29',
      '1 juan 3:9-10',
      '2 pedro 1:5-10',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las tres unidades pendientes del Estudio 88 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_088_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      '1 juan 2:24-28',
      'filipenses 1:29',
      '1 pedro 4:13',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las nueve unidades pendientes del Estudio 89 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_089_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'salmos 10:16',
      'deuteronomio 33:5',
      '1 samuel 8:7',
      'salmos 47:6-8',
      'zacarias 14:9',
      'daniel 2:44',
      'mateo 4:17',
      'mateo 21:1-9',
      'lucas 17:20-21',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('las once unidades pendientes del Estudio 90 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_090_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'genesis 11:27-32',
      'genesis 13:14-17',
      'jeremias 34:18-20',
      'genesis 21:8-21',
      'genesis 26:1-11',
      'genesis 26:24',
      'genesis 28:10-15',
      'genesis 20:1-18',
      'genesis 32:24-30',
      'genesis 23:3-4',
      'salmos 105:8-11',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('la unidad pendiente del Estudio 91 tiene exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_091_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, contains('2 pedro 2:4-9'));
    final commentary = commentaries['2 pedro 2:4-9'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('las cinco unidades pendientes del Estudio 93 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_093_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      'salmos 89:3-4',
      'salmos 89:19-37',
      '2 samuel 5:1-12',
      '2 samuel 6:1-19',
      '2 reyes 24:10-17',
      '2 reyes 25:1-12',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('la unidad pendiente del Estudio 94 tiene exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_094_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, contains('romanos 3:31'));
    final commentary = commentaries['romanos 3:31'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('la unidad pendiente del Estudio 95 tiene exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_095_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, contains('exodo 40:1-38'));
    final commentary = commentaries['exodo 40:1-38'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('las seis unidades pendientes del Estudio 96 tienen exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_096_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll(<String>[
      '1 reyes 5:1-18',
      '1 reyes 6:1-38',
      '1 reyes 7:13-51',
      'esdras 3:1-13',
      'esdras 6:13-18',
      'hageo 2:1-9',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });

  test('la unidad pendiente del Estudio 100 tiene exégesis completa', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_100_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, contains('numeros 6:22-27'));
    final commentary = commentaries['numeros 6:22-27'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el corpus exegético contiene comentarios completos y documentados', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final corpus = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = corpus['commentaries'] as Map<String, dynamic>;
    for (final asset in <String>[
      'assets/exegesis/study_068_addendum.json',
      'assets/exegesis/study_069_addendum.json',
      'assets/exegesis/study_070_addendum.json',
      'assets/exegesis/study_072_addendum.json',
      'assets/exegesis/study_073_addendum.json',
      'assets/exegesis/study_074_addendum.json',
      'assets/exegesis/study_075_addendum.json',
      'assets/exegesis/study_076_addendum.json',
      'assets/exegesis/study_077_addendum.json',
      'assets/exegesis/study_078_addendum.json',
      'assets/exegesis/corpus_quality_repairs.json',
      'assets/exegesis/study_079_addendum.json',
      'assets/exegesis/study_080_addendum.json',
      'assets/exegesis/study_081_addendum.json',
      'assets/exegesis/study_082_addendum.json',
      'assets/exegesis/study_083_addendum.json',
      'assets/exegesis/study_084_addendum.json',
      'assets/exegesis/study_085_addendum.json',
      'assets/exegesis/study_086_addendum.json',
      'assets/exegesis/study_087_addendum.json',
      'assets/exegesis/study_088_addendum.json',
      'assets/exegesis/study_089_addendum.json',
      'assets/exegesis/study_090_addendum.json',
      'assets/exegesis/study_091_addendum.json',
      'assets/exegesis/study_093_addendum.json',
      'assets/exegesis/study_094_addendum.json',
      'assets/exegesis/study_095_addendum.json',
      'assets/exegesis/study_096_addendum.json',
      'assets/exegesis/study_100_addendum.json',
    ]) {
      final segmentSource = await rootBundle.loadString(asset);
      final segment = jsonDecode(segmentSource) as Map<String, dynamic>;
      commentaries.addAll(segment['commentaries'] as Map<String, dynamic>);
    }

    expect(commentaries, isNotEmpty);
    expect(commentaries.length, greaterThanOrEqualTo(86),
        reason: 'El corpus debe conservar los comentarios ya incorporados.');
    expect(
      findCuratedCommentaryForReference(commentaries, '2 timoteo 2:15'),
      isNotNull,
    );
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
      'exodo 17:1-7',
      'numeros 20:1-13',
      'salmos 45:6-7',
      'deuteronomio 32:43',
      'daniel 9:25-26',
      'marcos 8:31',
      'apocalipsis 17:14',
      'ezequiel 34:11-16',
      'isaias 10:20-21',
      'numeros 24:17',
      'juan 3:10-12',
      'jueces 13:17-22',
      'marcos 3:5',
      'levitico 22:19-21',
      'mateo 15:1-9',
      'juan 7:16-18',
      'zacarias 12:10',
      'mateo 27:47-51',
      'marcos 15:35-39',
      'juan 18:4-8',
      '1 corintios 2:1-5',
      'mateo 17:22-23',
      'mateo 20:17-19',
      'hechos 13:34-37',
      '1 reyes 17:17-24',
      'juan 7:37-39',
      'levitico 8:1-13',
      'numeros 3:5-10',
      'malaquias 2:7',
      'exodo 26:31-33',
      'deuteronomio 5:1-22',
      'ezequiel 11:19-20',
      'jeremias 24:7',
      'marcos 14:22-25',
      'salmos 40:8',
      'romanos 7:22',
      '2 corintios 3:7-11',
      '2 timoteo 1:7',
      '2 timoteo 1:9',
      'salmos 5:1-3',
      'lucas 5:16',
      'salmos 95:1-7',
      'lucas 18:1-8',
      'hechos 1:14',
      'salmos 62:8',
      '1 pedro 5:7',
      'eclesiastes 5:1-2',
      '2 tesalonicenses 3:1-2',
      'daniel 6:10',
      'salmos 150:1-6',
      '1 timoteo 4:13-16',
      'salmos 97:7',
      'juan 9:35-37',
      'isaias 44:9-20',
      '1 tesalonicenses 1:9-10',
      'salmos 37:5',
      'salmos 42:5-11',
      'salmos 65:9-13',
      'josue 10:12-14',
      'proverbios 21:1',
      'isaias 14:24-27',
      'ester 4:13-14',
      'ester 7:3-6',
      'ester 9:1',
      'josue 21:45',
      'proverbios 10:4',
      '2 tesalonicenses 3:10-12',
      'salmos 121:1-8',
      'salmos 107:1',
      'proverbios 27:1',
      '1 pedro 5:6',
      'salmos 148:2-5',
      'proverbios 25:2',
      'proverbios 12:10',
      'salmos 42:1-2',
      'zacarias 12:1',
      'proverbios 4:23',
      'mateo 15:18-19',
      'salmos 6:2-3',
      '3 juan 1:2',
      'hebreos 9:15-22',
      '2 corintios 3:4-18',
      'galatas 5:13-16',
      'efesios 2:21-22',
      'genesis 14:17-20',
      'juan 4:21-24',
      'hebreos 9:22-28',
      'efesios 2:11-18',
      'juan 4:7',
      'juan 3:14-15',
      'juan 4:25-26',
      'juan 4:42',
      'hebreos 9:15',
      'efesios 2:19-20',
      'colosenses 2:11-15',
      'efesios 1:19',
      'hebreos 9:11-13',
      'juan 4:34',
      'juan 3:16-18',
      'juan 17:1-26',
      'genesis 1:28',
      'santiago 3:9',
      'salmos 110:2-4',
      'isaias 6:8-10',
      'juan 15:26-27',
      'lucas 4:14-21',
      'lucas 4:14',
      'filipenses 2:1-5',
      'salmos 139:1-6',
      'salmos 139:7-12',
      'jeremias 32:27',
      'juan 17:6',
      'genesis 1:1-3',
      'genesis 1:26-27',
      'juan 17:20-24',
      'romanos 3:29-30',
      'marcos 7:14-23',
      'santiago 1:26-27',
      'santiago 1:13-15',
    ]) {
      expect(
        findCuratedCommentaryForReference(commentaries, requiredPassage),
        isNotNull,
        reason: requiredPassage,
      );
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
        'exodo 17:1-7',
        'numeros 20:1-13',
        'salmos 45:6-7',
        'deuteronomio 32:43',
        'daniel 9:25-26',
        'marcos 8:31',
        'apocalipsis 17:14',
        'ezequiel 34:11-16',
        'isaias 10:20-21',
        'numeros 24:17',
        'juan 3:10-12',
        'jueces 13:17-22',
        'marcos 3:5',
        'levitico 22:19-21',
        'mateo 15:1-9',
        'juan 7:16-18',
        'zacarias 12:10',
        'mateo 27:47-51',
        'marcos 15:35-39',
        'juan 18:4-8',
        '1 corintios 2:1-5',
        'mateo 17:22-23',
        'mateo 20:17-19',
        'hechos 13:34-37',
        '1 reyes 17:17-24',
        'juan 7:37-39',
        'levitico 8:1-13',
        'numeros 3:5-10',
        'malaquias 2:7',
        'exodo 26:31-33',
        'deuteronomio 5:1-22',
        'ezequiel 11:19-20',
        'jeremias 24:7',
        'marcos 14:22-25',
        'salmos 40:8',
        'romanos 7:22',
        '2 corintios 3:7-11',
        '2 timoteo 1:7',
        '2 timoteo 1:9',
        'salmos 5:1-3',
        'lucas 5:16',
        'salmos 95:1-7',
        'lucas 18:1-8',
        'hechos 1:14',
        'salmos 62:8',
        '1 pedro 5:7',
        'eclesiastes 5:1-2',
        '2 tesalonicenses 3:1-2',
        'daniel 6:10',
        'salmos 150:1-6',
        '1 timoteo 4:13-16',
        'salmos 97:7',
        'juan 9:35-37',
        'isaias 44:9-20',
        '1 tesalonicenses 1:9-10',
        'salmos 37:5',
        'salmos 42:5-11',
        'salmos 65:9-13',
        'josue 10:12-14',
        'proverbios 21:1',
        'isaias 14:24-27',
        'ester 4:13-14',
        'ester 7:3-6',
        'ester 9:1',
        'josue 21:45',
        'proverbios 10:4',
        '2 tesalonicenses 3:10-12',
        'salmos 121:1-8',
        'salmos 107:1',
        'proverbios 27:1',
        '1 pedro 5:6',
        'salmos 148:2-5',
        'proverbios 25:2',
        'proverbios 12:10',
        'salmos 42:1-2',
        'zacarias 12:1',
        'proverbios 4:23',
        'mateo 15:18-19',
        'salmos 6:2-3',
        '3 juan 1:2',
        'hebreos 9:15-22',
        '2 corintios 3:4-18',
        'galatas 5:13-16',
        'efesios 2:21-22',
        'genesis 14:17-20',
        'juan 4:21-24',
        'hebreos 9:22-28',
        'efesios 2:11-18',
        'juan 4:7',
        'juan 3:14-15',
        'juan 4:25-26',
        'juan 4:42',
        'hebreos 9:15',
        'efesios 2:19-20',
        'colosenses 2:11-15',
        'efesios 1:19',
        'hebreos 9:11-13',
        'juan 4:34',
        'juan 3:16-18',
        'juan 17:1-26',
        'genesis 1:28',
        'santiago 3:9',
        'salmos 110:2-4',
        'isaias 6:8-10',
        'juan 15:26-27',
        'lucas 4:14-21',
        'lucas 4:14',
        'filipenses 2:1-5',
        'salmos 139:1-6',
        'salmos 139:7-12',
        'jeremias 32:27',
        'juan 17:6',
        'genesis 1:1-3',
        'genesis 1:26-27',
        'juan 17:20-24',
        'romanos 3:29-30',
        'marcos 7:14-23',
        'santiago 1:26-27',
        'santiago 1:13-15',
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
  test('el Estudio 54 incluye exégesis completa de Lucas 23:39-43', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_054_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['lucas 23:39-43'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });
  test('el Estudio 56 incluye exégesis completa de Lucas 23:33-34', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_056_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['lucas 23:33-34'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 63 conserva sus 50 apartados desarrollados y diferenciados', () {
    final study = studyCatalog.singleWhere((item) => item.number == '63');
    expect(study.sections, hasLength(50));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 64 desarrolla la gloria de Dios sin apartados de plantilla', () {
    final study = studyCatalog.singleWhere((item) => item.number == '64');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 65 desarrolla la bienaventuranza divina con apartados completos', () {
    final study = studyCatalog.singleWhere((item) => item.number == '65');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 67 contiene únicamente contenido pertinente sobre la belleza de Dios', () {
    final study = studyCatalog.singleWhere((item) => item.number == '67');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
      expect(section.content.toLowerCase(), isNot(contains('la ley no puede justificar ni regenerar')));
    }
  });

  test('el Estudio 83 conserva el tema de inspiración y autoridad de las Escrituras', () {
    final study = studyCatalog.singleWhere((item) => item.number == '83');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
      expect(section.content.toLowerCase(), isNot(contains('ministerio profético')));
    }
  });

  test('el Estudio 65 incluye exégesis completa de Sofonías 3:17', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_065_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['sofonias 3:17'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 83 incluye exégesis completa de 1 Tesalonicenses 2:13', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_083_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['1 tesalonicenses 2:13'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 62 desarrolla la trascendencia e inmanencia de Dios', () {
    final study = studyCatalog.singleWhere((item) => item.number == '62');
    expect(study.sections, hasLength(15));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400));
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 66 desarrolla la voluntad de Dios y la unidad trinitaria', () {
    final study = studyCatalog.singleWhere((item) => item.number == '66');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 68 desarrolla la paz de Dios con verdad y reconciliación', () {
    final study = studyCatalog.singleWhere((item) => item.number == '68');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 69 desarrolla la identidad y misión de la Iglesia', () {
    final study = studyCatalog.singleWhere((item) => item.number == '69');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 70 presenta a los ángeles como criaturas bajo la autoridad de Dios', () {
    final study = studyCatalog.singleWhere((item) => item.number == '70');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 71 desarrolla el bautismo desde el mandato trinitario de Cristo', () {
    final study = studyCatalog.singleWhere((item) => item.number == '71');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 71 incluye exégesis completa de Hechos 22:16', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_071_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['hechos 22:16'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 72 desarrolla los dones espirituales para la edificación de la Iglesia', () {
    final study = studyCatalog.singleWhere((item) => item.number == '72');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 73 desarrolla la mayordomía de todos los recursos recibidos', () {
    final study = studyCatalog.singleWhere((item) => item.number == '73');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 73 incluye exégesis completa de Amós 8:4-6', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_073_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['amos 8:4-6'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 74 desarrolla el diseño bíblico de la familia con cuidado pastoral', () {
    final study = studyCatalog.singleWhere((item) => item.number == '74');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 74 incluye exégesis completa de Rut 1:16-17', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_074_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['rut 1:16-17'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 75 distingue el estado intermedio de la resurrección final', () {
    final study = studyCatalog.singleWhere((item) => item.number == '75');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 76 desarrolla la Cena del Señor y su esperanza futura', () {
    final study = studyCatalog.singleWhere((item) => item.number == '76');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 77 desarrolla la segunda venida sin fijar fechas', () {
    final study = studyCatalog.singleWhere((item) => item.number == '77');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 78 enseña fidelidad ante la persecución sin glorificar el sufrimiento', () {
    final study = studyCatalog.singleWhere((item) => item.number == '78');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 78 incluye exégesis completa de Hechos 22:25-29', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_078_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['hechos 22:25-29'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 79 mantiene la supremacía de Cristo sobre Satanás y los demonios', () {
    final study = studyCatalog.singleWhere((item) => item.number == '79');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 80 desarrolla el juicio final con justicia y salvación por gracia', () {
    final study = studyCatalog.singleWhere((item) => item.number == '80');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 81 desarrolla la nueva creación y la esperanza de resurrección', () {
    final study = studyCatalog.singleWhere((item) => item.number == '81');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 82 explica el cumplimiento de la ley en Cristo y la vida bajo la gracia', () {
    final study = studyCatalog.singleWhere((item) => item.number == '82');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 84 desarrolla la evangelización centrada en Cristo y guiada por el Espíritu', () {
    final study = studyCatalog.singleWhere((item) => item.number == '84');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 84 incluye exégesis completa de 2 Corintios 10:3-5', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_084_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['2 corintios 10:3-5'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 85 desarrolla el discipulado como seguimiento y obediencia a Cristo', () {
    final study = studyCatalog.singleWhere((item) => item.number == '85');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 86 distingue iluminación e inspiración y mantiene la autoridad bíblica', () {
    final study = studyCatalog.singleWhere((item) => item.number == '86');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 87 desarrolla la regeneración como obra del Dios trino', () {
    final study = studyCatalog.singleWhere((item) => item.number == '87');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 88 desarrolla la unión con Cristo y sus beneficios salvíficos', () {
    final study = studyCatalog.singleWhere((item) => item.number == '88');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 89 desarrolla el Reino de Dios desde la promesa hasta su consumación', () {
    final study = studyCatalog.singleWhere((item) => item.number == '89');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el Estudio 89 incluye exégesis completa de Isaías 2:2-4', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_089_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final commentary = commentaries['isaias 2:2-4'] as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], isNotEmpty);
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

  test('el Estudio 90 desarrolla el pacto abrahámico y su cumplimiento en Cristo', () {
    final study = studyCatalog.singleWhere((item) => item.number == '90');
    expect(study.sections, hasLength(15));
    expect(study.introduction.length, greaterThan(300));
    expect(study.conclusion.length, greaterThan(200));
    final contents = study.sections.map((section) => section.content).toList();
    expect(contents.toSet(), hasLength(contents.length));
    for (final section in study.sections) {
      expect(section.content.trim().length, greaterThan(400),
          reason: 'El apartado ${section.title} requiere desarrollo suficiente.');
      expect(section.references.trim(), isNotEmpty);
    }
  });

  test('el addendum del Estudio 101 contiene fichas sapienciales completas', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/study_101_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    expect(commentaries.keys, containsAll([
      'salmos 37:1-40',
      'job 29:1-31:40',
      'job 32:1-37:24',
      'job 4:1-14:22',
      'job 15:1-21:34',
      'job 22:1-27:23',
    ]));
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      expect(commentary['sections'], hasLength(9));
      expect(commentary['bibliography'], isNotEmpty);
      for (final section in commentary['sections'] as List<dynamic>) {
        expect(section, hasLength(2));
        expect(section[0].toString().trim(), isNotEmpty);
        expect(section[1].toString().trim().length, greaterThan(120));
      }
    }
  });


  test('Eclesiastés 6:1-12 tiene comentario completo y se resuelve desde el corpus', () async {
    final baseSource = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final base = jsonDecode(baseSource) as Map<String, dynamic>;
    final merged = base['commentaries'] as Map<String, dynamic>;
    expect(merged.containsKey('eclesiastes 6:1-12'), isFalse);
    final source = await rootBundle.loadString(
      'assets/exegesis/study_104_addendum.json',
    );
    final addendum = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = addendum['commentaries'] as Map<String, dynamic>;
    final direct = commentaries['eclesiastes 6:1-12'];
    expect(direct, isA<Map<String, dynamic>>());
    merged.addAll(commentaries);
    expect(
      findCuratedCommentaryForReference(merged, 'eclesiastes 6:7'),
      same(direct),
    );
    final commentary = direct as Map<String, dynamic>;
    expect(commentary['sections'], hasLength(9));
    expect(commentary['biblicalReferences'], isNotEmpty);
    expect(commentary['bibliography'], hasLength(3));
    for (final section in commentary['sections'] as List<dynamic>) {
      expect(section, hasLength(2));
      expect(section[0].toString().trim(), isNotEmpty);
      expect(section[1].toString().trim().length, greaterThan(120));
    }
  });

}
