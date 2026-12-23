import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';

Map<String, dynamic> _chapter(int number, int lastVerse) => {
  'number': number,
  'verses': [
    for (var verse = 1; verse <= lastVerse; verse++)
      {'number': verse, 'text': 'Versículo $verse'},
  ],
};

Map<String, dynamic> _book(String name, List<Map<String, dynamic>> chapters) => {
  'name': name,
  'chapters': chapters,
};

void main() {
  final books = <Map<String, dynamic>>[
    _book('Juan', [
      _chapter(1, 18),
      _chapter(2, 25),
      _chapter(17, 26),
    ]),
    _book('Hebreos', [
      _chapter(3, 19),
      _chapter(4, 16),
    ]),
    _book('Judas', [_chapter(1, 25)]),
  ];

  test('elige el comentario que cubre el rango más específico', () {
    final narrow = {'scope': 'Juan 1:1-3', 'title': 'Alcance específico'};
    final commentaries = <String, dynamic>{
      'juan 1:1-18': {'scope': 'Juan 1:1-18', 'title': 'Alcance amplio'},
      'juan 1:1-3': narrow,
    };

    expect(
      findCoveringExegesisCommentary(
        reference: 'Juan 1:2-3',
        commentaries: commentaries,
        books: books,
      ),
      same(narrow),
    );
  });

  test('resuelve rangos que cruzan capítulos', () {
    final commentary = {'scope': 'Hebreos 3:7-4:13'};
    expect(
      findCoveringExegesisCommentary(
        reference: 'Hebreos 3:8-4:12',
        commentaries: {'hebreos 3:7-4:13': commentary},
        books: books,
      ),
      same(commentary),
    );
  });

  test('interpreta versículos abreviados en libros de un capítulo', () {
    final commentary = {'scope': 'Judas 1-5'};
    expect(
      findCoveringExegesisCommentary(
        reference: 'Judas 3',
        commentaries: {'judas 1-5': commentary},
        books: books,
      ),
      same(commentary),
    );
  });

  test('interpreta una referencia de capítulo completo', () {
    final commentary = {'scope': 'Juan 17:1-26'};
    expect(
      findCoveringExegesisCommentary(
        reference: 'Juan 17',
        commentaries: {'juan 17:1-26': commentary},
        books: books,
      ),
      same(commentary),
    );
  });

  test('no devuelve comentarios que solo cubren parte del rango', () {
    expect(
      findCoveringExegesisCommentary(
        reference: 'Juan 1:2-5',
        commentaries: {
          'juan 1:1-3': {'scope': 'Juan 1:1-3'},
        },
        books: books,
      ),
      isNull,
    );
  });

  test('no confunde libros con la misma numeración', () {
    final wrong = {'scope': 'Juan 1:1-3'};
    expect(findCoveringExegesisCommentary(
      reference: 'Hebreos 3:1',
      commentaries: {'juan 1:1-3': wrong},
      books: books,
    ), isNull);
  });

  test('rechaza una clave exacta con alcance de otro pasaje', () {
    expect(findCoveringExegesisCommentary(
      reference: 'Juan 1:2',
      commentaries: {
        'juan 1:2': {'scope': 'Juan 2:2'},
      },
      books: books,
    ), isNull);
  });

  test('rechaza un comentario cuyo alcance difiere de su clave', () {
    expect(findCoveringExegesisCommentary(
      reference: 'Juan 1:2',
      commentaries: {
        'juan 1:1-3': {'scope': 'Juan 2:1-3'},
      },
      books: books,
    ), isNull);
  });

  test('no reduce referencias disjuntas al primer versículo', () {
    expect(findCoveringExegesisCommentary(
      reference: 'Juan 1:2,4',
      commentaries: {
        'juan 1:2': {'scope': 'Juan 1:2'},
      },
      books: books,
    ), isNull);
  });

  test('acepta el contexto literario ampliado del comentario original', () {
    final commentary = {
      'scope': 'Juan 1:1-18, con atención especial a 1:1-5',
      'title': 'El Verbo eterno hecho carne',
    };
    expect(findCoveringExegesisCommentary(
      reference: 'Juan 1:1-18',
      commentaries: {'juan 1:1-18': commentary},
      books: books,
    ), same(commentary));
  });

  test('acepta una cita principal dentro de su contexto ampliado', () {
    final commentary = {'scope': 'Juan 1:1-18, con atención especial al prólogo'};
    expect(findCoveringExegesisCommentary(
      reference: 'Juan 1:2',
      commentaries: {'juan 1:1-5': commentary},
      books: books,
    ), same(commentary));
  });
}
