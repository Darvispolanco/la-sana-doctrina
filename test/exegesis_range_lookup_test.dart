import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';

void main() {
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

  test('elige el ámbito más específico que cubre toda la cita', () {
    final comments = <String, dynamic>{
      'juan 1:1-18': {'title': 'Ámbito amplio'},
      'juan 1:1-3': {'title': 'Ámbito específico'},
      'juan 2:1-5': {'title': 'Otro capítulo'},
    };
    final resolved = findCuratedCommentaryForReference(comments, 'juan 1:2-3');
    expect(resolved?['title'], 'Ámbito específico');
  });

  test('resuelve rangos que cruzan capítulos', () {
    final comments = <String, dynamic>{
      'hebreos 3:7-4:13': {'title': 'Contexto de ambos capítulos'},
      'hebreos 4:1-4:13': {'title': 'Ámbito específico del capítulo 4'},
    };
    final resolved = findCuratedCommentaryForReference(
      comments,
      'hebreos 4:1-4:13',
    );
    expect(resolved?['title'], 'Ámbito específico del capítulo 4');
    expect(
      findCuratedCommentaryForReference(
        comments,
        'hebreos 3:10-4:10',
      )?['title'],
      'Contexto de ambos capítulos',
    );
  });

  test('normaliza referencias de libros de un solo capítulo', () {
    final comments = <String, dynamic>{
      'judas 1:1-25': {'title': 'Carta de Judas'},
      '2 juan 7-11': {'title': 'Segunda carta de Juan'},
    };
    expect(
      findCuratedCommentaryForReference(comments, 'judas 3')?['title'],
      'Carta de Judas',
    );
    expect(
      findCuratedCommentaryForReference(comments, '2 juan 1:8-9')?['title'],
      'Segunda carta de Juan',
    );
  });

  test('un comentario de capítulo completo cubre versículos del capítulo', () {
    final comments = <String, dynamic>{
      'juan 17': {'title': 'Capítulo completo'},
      'juan 18:1-5': {'title': 'Otro capítulo'},
    };
    expect(
      findCuratedCommentaryForReference(comments, 'juan 17:3-5')?['title'],
      'Capítulo completo',
    );
  });

  test('no reutiliza comentarios de otro capítulo ni de un rango insuficiente', () {
    final comments = <String, dynamic>{
      'juan 1:1-3': {'title': 'Juan 1'},
      'juan 2:1-5': {'title': 'Juan 2'},
    };
    expect(findCuratedCommentaryForReference(comments, 'juan 2:2-3'), isNotNull);
    expect(findCuratedCommentaryForReference(comments, 'juan 1:2-4'), isNull);
    expect(findCuratedCommentaryForReference(comments, 'juan 3:1'), isNull);
  });

  test('un segmento suplementario no reemplaza el comentario principal', () {
    final corpus = <String, dynamic>{
      'efesios 2:8-10': {'title': 'Comentario principal'},
    };
    mergeCommentarySegmentPreservingExisting(corpus, {
      'efesios 2:8-10': {'title': 'Comentario suplementario'},
      'efesios 2:11-18': {'title': 'Referencia nueva'},
    });
    expect(corpus['efesios 2:8-10']['title'], 'Comentario principal');
    expect(corpus['efesios 2:11-18']['title'], 'Referencia nueva');
  });
}
