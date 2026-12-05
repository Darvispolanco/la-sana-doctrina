import 'dart:convert';
import 'dart:io';

import 'package:la_sana_doctrina/study_data.dart' as studyData;
import 'package:la_sana_doctrina/quiz_data.dart' as quizData;
import 'package:la_sana_doctrina/dictionary_data.dart' as dictionaryData;
import 'package:la_sana_doctrina/dictionary_extra.dart' as dictionaryExtra;

/// Exporta los modelos que ya utiliza la aplicación; no duplica ni reescribe
/// el contenido editorial. Los identificadores se derivan de claves estables.
Future<void> _writeJson(Directory docsRoot, Directory assetsRoot,
    String relativePath, Object value) async {
  final encoded = '${const JsonEncoder.withIndent('  ').convert(value)}\n';
  for (final root in [docsRoot, assetsRoot]) {
    final file = File('${root.path}/$relativePath');
    await file.parent.create(recursive: true);
    await file.writeAsString(encoded, encoding: utf8, flush: true);
  }
}

Map<String, Object?> _studyJson(studyData.Study study) => {
  'id': 'study_${study.number}',
  'number': study.number,
  'title': study.title,
  'subtitle': study.subtitle,
  'introduction': study.introduction,
  'sections': study.sections.map((section) => {
    'title': section.title,
    'content': section.content,
    'references': section.references,
  }).toList(),
  'conclusion': study.conclusion,
};

Map<String, Object?> _quizJson(quizData.QuizPack quiz) => {
  'id': 'evaluation_${quizData.quizContentSlug(quiz.title)}',
  'title': quiz.title,
  'description': quiz.description,
  'difficulty': quiz.difficulty,
  'source': quiz.source,
  'questions': quiz.questions.map((question) => {
    'question': question.question,
    'options': question.options,
    'correctIndex': question.correctIndex,
    'explanation': question.explanation,
    'references': question.references,
  }).toList(),
};

Future<void> main() async {
  final output = Directory('docs/content');
  final bundled = Directory('assets/content');
  for (final root in [output, bundled]) {
    for (final name in ['estudios', 'evaluaciones', 'diccionario']) {
      final directory = Directory('${root.path}/$name');
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }

  final studyIds = <String>{};
  for (final study in studyData.studyCatalog) {
    if (!studyIds.add(study.number)) {
      throw StateError('Identificador de estudio duplicado: ${study.number}');
    }
    await _writeJson(output, bundled, 'estudios/${study.number}.json', _studyJson(study));
  }

  final quizIds = <String>{};
  for (final quiz in quizData.quizPacks) {
    final id = quizData.quizContentSlug(quiz.title);
    if (!quizIds.add(id)) throw StateError('Identificador de evaluación duplicado: $id');
    if (quiz.questions.length != 20) {
      throw StateError('La evaluación ${quiz.title} no contiene 20 preguntas.');
    }
    await _writeJson(output, bundled, 'evaluaciones/$id.json', _quizJson(quiz));
  }

  final dictionary = dictionaryData.dictionaryTerms.map((term) => {
    'id': 'term_${quizData.quizContentSlug(term.term)}',
    'term': term.term,
    'definition': term.definition,
    'category': term.category,
    'references': term.references,
    'context': term.context.isNotEmpty
        ? term.context
        : dictionaryExtra.baseDictionaryContexts[term.term] ?? '',
  }).toList();
  final dictionaryIds = dictionary.map((entry) => entry['id']).toSet();
  if (dictionaryIds.length != dictionary.length) {
    throw StateError('El diccionario contiene identificadores duplicados.');
  }
  await _writeJson(output, bundled, 'diccionario/terminos.json', {
    'id': 'dictionary_terms',
    'terms': dictionary,
  });

  stdout.writeln(
    'Exportados ${studyIds.length} estudios, ${quizIds.length} evaluaciones '
    'y ${dictionary.length} términos del diccionario.',
  );
}
