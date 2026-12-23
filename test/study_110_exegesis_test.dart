import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';

void main() {
  test('Judas admite referencias de un solo capítulo', () {
    expect(normalizeRv1909Location('Judas', '3'), '1:3');
    expect(normalizeRv1909Location('Judas', '1:3'), '1:3');
    expect(normalizeRv1909Location('Judas', '3-4'), '1:3-4');
    expect(normalizeRv1909Location('Juan', '3'), '3');
  });

  test('Juan 1:2-3 reutiliza el comentario editorial Juan 1:1-3', () {
    final payload = jsonDecode(
      File('assets/exegesis/passage_commentaries.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final comments = payload['commentaries'] as Map<String, dynamic>;
    final resolved = findCuratedCommentaryForReference(comments, 'juan 1:2-3');
    expect(resolved, isNotNull);
    expect(resolved!['title'], 'El Verbo eterno y su relación con Dios');
    expect(resolved['sections'], hasLength(9));
  });

  test('la búsqueda por ámbito elige el comentario que mejor cubre la cita', () {
    final comments = <String, dynamic>{
      'juan 1:1-18': {'title': 'Ámbito amplio'},
      'juan 1:1-3': {'title': 'Ámbito específico'},
      'juan 2:1-5': {'title': 'Otro capítulo'},
    };
    final resolved = findCuratedCommentaryForReference(comments, 'juan 1:2-3');
    expect(resolved?['title'], 'Ámbito específico');
    expect(
      findCuratedCommentaryForReference(comments, 'juan 1:2-3; juan 2:1'),
      isNull,
    );
  });

  test('Estudio 110 dispone de los tres ámbitos independientes', () {
    final payload = jsonDecode(File('assets/exegesis/supplemental_commentaries.json').readAsStringSync()) as Map<String, dynamic>;
    final comments = payload['commentaries'] as Map<String, dynamic>;
    for (final key in ['deuteronomio 31:24-26', 'nehemias 8:1-8', 'salmos 119:89']) {
      final entry = comments[key] as Map<String, dynamic>?;
      expect(entry, isNotNull, reason: key);
      expect(entry!['sections'], hasLength(9));
      expect(entry['bibliography'], isNotEmpty);
    }
  });
}
