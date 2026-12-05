import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart';
import 'package:la_sana_doctrina/quiz_data.dart';
import 'package:la_sana_doctrina/study_data.dart';

void main() {
  test('los estudios se reconstruyen conservando sus identificadores', () {
    final source = studyCatalog.first;
    final decoded = Study.fromJson({
      'number': source.number,
      'title': source.title,
      'subtitle': source.subtitle,
      'introduction': source.introduction,
      'sections': source.sections
          .map((section) => {
                'title': section.title,
                'content': section.content,
                'references': section.references,
              })
          .toList(),
      'conclusion': source.conclusion,
    });
    expect(decoded.number, source.number);
    expect(decoded.title, source.title);
    expect(decoded.sections.length, source.sections.length);
  });

  test('las evaluaciones se reconstruyen con sus 20 preguntas', () {
    final source = quizPacks.first;
    final decoded = QuizPack.fromJson({
      'title': source.title,
      'description': source.description,
      'difficulty': source.difficulty,
      'source': source.source,
      'questions': source.questions
          .map((question) => {
                'question': question.question,
                'options': question.options,
                'correctIndex': question.correctIndex,
                'explanation': question.explanation,
                'references': question.references,
              })
          .toList(),
    });
    expect(decoded.title, source.title);
    expect(decoded.questions, hasLength(20));
    expect(uniqueQuizQuestions(decoded.questions), hasLength(20));
  });

  test('el identificador de evaluación es estable y normalizado', () {
    expect(
      quizContentSlug('Jesucristo: persona y obra'),
      'jesucristo_persona_y_obra',
    );
    expect(
      quizContentSlug('La doctrina de la Trinidad'),
      quizContentSlug('LA DOCTRINA DE LA TRINIDAD'),
    );
  });

  test('los términos del diccionario se reconstruyen con su contexto', () {
    final source = dictionaryTerms.first;
    final decoded = DictionaryTerm.fromJson({
      'term': source.term,
      'definition': source.definition,
      'category': source.category,
      'references': source.references,
      'context': source.context,
    });
    expect(decoded.term, source.term);
    expect(decoded.definition, source.definition);
    expect(decoded.context, source.context);
  });
}
