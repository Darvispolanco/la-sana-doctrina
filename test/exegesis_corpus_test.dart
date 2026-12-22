import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el corpus exegético contiene comentarios completos y documentados', () async {
    final source = await rootBundle.loadString(
      'assets/exegesis/passage_commentaries.json',
    );
    final corpus = jsonDecode(source) as Map<String, dynamic>;
    final commentaries = corpus['commentaries'] as Map<String, dynamic>;

    expect(commentaries, isNotEmpty);
    for (final entry in commentaries.entries) {
      final commentary = entry.value as Map<String, dynamic>;
      final sections = commentary['sections'] as List<dynamic>;

      expect(commentary['title'], isA<String>(), reason: entry.key);
      expect(commentary['scope'], isA<String>(), reason: entry.key);
      expect(sections, hasLength(9), reason: entry.key);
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
  test('los segmentos complementarios de exégesis están completos y documentados', () async {
    final segments = <String, int>{
      'assets/exegesis/branch_unique_merged_01.json': 313,
      'assets/exegesis/branch_unique_merged_02.json': 210,
      'assets/exegesis/supplemental_commentaries.json': 263,
    };
    for (final entry in segments.entries) {
      final source = await rootBundle.loadString(entry.key);
      final payload = jsonDecode(source) as Map<String, dynamic>;
      final commentaries = payload['commentaries'] as Map<String, dynamic>;
      expect(commentaries, hasLength(entry.value), reason: entry.key);
      for (final commentaryEntry in commentaries.entries) {
        final commentary = commentaryEntry.value as Map<String, dynamic>;
        expect(commentary['sections'], hasLength(9), reason: commentaryEntry.key);
        expect(commentary['biblicalReferences'], isNotEmpty, reason: commentaryEntry.key);
        expect(commentary['bibliography'], isA<List<dynamic>>(), reason: commentaryEntry.key);
        expect(commentary['bibliography'], isNotEmpty, reason: commentaryEntry.key);
      }
    }
  });

}
