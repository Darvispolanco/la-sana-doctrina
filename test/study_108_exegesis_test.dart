import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el corpus contiene comentarios completos para las referencias clave del Estudio 108', () async {
    final base = jsonDecode(await rootBundle.loadString('assets/exegesis/passage_commentaries.json')) as Map<String, dynamic>;
    final repairs = jsonDecode(await rootBundle.loadString('assets/exegesis/corpus_quality_repairs.json')) as Map<String, dynamic>;
    final comments = Map<String, dynamic>.from(base['commentaries'] as Map)
      ..addAll(Map<String, dynamic>.from(repairs['commentaries'] as Map));
    String normalize(String value) => value.toLowerCase().replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i').replaceAll('ó', 'o').replaceAll('ú', 'u');
    final required = <String>[
      'salmos 1:1-6',
      'salmos 23:1-6',
      'salmos 42:1-11',
      'genesis 12:1-22:24',
      '2 samuel 12:1-25',
      'levitico 19:19-37',
      'isaias 1:1-20',
      'marcos 4:1-20',
      'apocalipsis 12:1-17',
      'salmos 19:7-14',
      'job 1:1-42:17',
    ];
    for (final key in required) {
      final entry = comments.values.cast<Map<String, dynamic>>().singleWhere(
        (item) => normalize(item['scope'] as String? ?? '') == key,
        orElse: () => <String, dynamic>{},
      );
      expect(entry, isNotEmpty, reason: 'Debe existir comentario para $key.');
      expect(entry['sections'], hasLength(9));
      expect(entry['bibliography'], isNotEmpty);
      for (final item in entry['sections'] as List<dynamic>) {
        expect(item, hasLength(2));
        expect(item[0].toString().trim(), isNotEmpty);
        expect(item[1].toString().trim().length, greaterThan(120));
      }
    }
  });
}
