import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/main.dart' show dictionaryTerms, dictionaryCategoryFor;
import 'package:la_sana_doctrina/dictionary_extra.dart';
import 'package:la_sana_doctrina/dictionary_tranche_02.dart';
import 'package:la_sana_doctrina/dictionary_tranche_03.dart';
import 'package:la_sana_doctrina/dictionary_tranche_04.dart';
import 'package:la_sana_doctrina/dictionary_tranche_05.dart';
import 'package:la_sana_doctrina/dictionary_tranche_06.dart';
import 'package:la_sana_doctrina/dictionary_tranche_07.dart';
import 'package:la_sana_doctrina/dictionary_tranche_08.dart';

String normalizeTerm(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'[áàä]'), 'a')
      .replaceAll(RegExp(r'[éèë]'), 'e')
      .replaceAll(RegExp(r'[íìï]'), 'i')
      .replaceAll(RegExp(r'[óòö]'), 'o')
      .replaceAll(RegExp(r'[úùü]'), 'u');
}

void main() {
  final entries = <Map<String, String>>[
    ...additionalDictionaryEntries,
    ...dictionaryTranche02,
    ...dictionaryTranche03,
    ...dictionaryTranche04,
    ...dictionaryTranche05,
    ...dictionaryTranche06,
    ...dictionaryTranche07,
    ...dictionaryTranche08,
  ];

  test('cada entrada del diccionario contiene explicación y contexto útiles', () {
    expect(entries, isNotEmpty);
    for (final entry in entries) {
      for (final field in ['term', 'definition', 'category', 'references', 'context']) {
        expect(entry[field]?.trim().isNotEmpty, isTrue,
            reason: 'Una entrada del diccionario no contiene $field.');
      }
      expect(
        entry['context']!.contains('Este concepto se interpreta en relación con'),
        isFalse,
        reason: 'El contexto de una entrada no debe ser una plantilla genérica.',
      );
    }
    expect(baseDictionaryContexts, isNotEmpty);
    for (final context in baseDictionaryContexts.entries) {
      expect(context.key.trim(), isNotEmpty);
      expect(context.value.trim(), isNotEmpty);
    }
  });

  test('todas las entradas base visibles resuelven un contexto editorial', () {
    final baseTerms = dictionaryTerms.where((entry) => entry.context.trim().isEmpty);
    expect(baseTerms, isNotEmpty);
    for (final entry in baseTerms) {
      final context = baseDictionaryContexts[entry.term];
      expect(
        context?.trim().isNotEmpty,
        isTrue,
        reason: 'El término "${entry.term}" no tiene contexto editorial asociado.',
      );
    }
  });

  test('el diccionario visible integra sus colecciones sin duplicados', () {
    final visibleTerms = dictionaryTerms.map((entry) => normalizeTerm(entry.term)).toList();
    expect(visibleTerms, isNotEmpty);
    expect(visibleTerms.toSet().length, visibleTerms.length,
        reason: 'La lista visible contiene términos repetidos.');
  });

  test('las colecciones ampliadas no repiten términos ignorando mayúsculas y tildes', () {
    final terms = entries.map((entry) => normalizeTerm(entry['term']!)).toList();

    expect(terms.toSet().length, terms.length,
        reason: 'Hay términos repetidos entre los bloques del diccionario.');
  });

  test('todas las entradas quedan asignadas a categorías temáticas pobladas', () {
    final grouped = <String, int>{};
    for (final entry in dictionaryTerms) {
      final category = dictionaryCategoryFor(entry.category);
      expect(category.trim(), isNotEmpty,
          reason: 'El término ${entry.term} no tiene categoría.');
      grouped.update(category, (count) => count + 1, ifAbsent: () => 1);
    }
    expect(grouped.length, greaterThanOrEqualTo(10));
    expect(grouped.length, lessThanOrEqualTo(20));
    expect(grouped.values.every((count) => count > 0), isTrue);
    expect(grouped.containsKey('Trinidad'), isTrue);
    expect(grouped.containsKey('Cristología'), isTrue);
    expect(grouped.containsKey('Pneumatología'), isTrue);
    expect(grouped.containsKey('Hermenéutica y estudio bíblico'), isTrue);
    expect(grouped.containsKey('Salvación y soteriología'), isTrue);
    expect(dictionaryCategoryFor('Teología trinitaria'), 'Trinidad');
    expect(dictionaryCategoryFor('Teología bíblica'), 'Teología bíblica');
    expect(dictionaryCategoryFor('Biblia y lenguas'), 'Lenguas bíblicas');
    expect(dictionaryCategoryFor('Movimientos contemporáneos'), 'Doctrina y apologética');
    expect(dictionaryCategoryFor('Movimientos y controversias'), 'Doctrina y apologética');
    expect(dictionaryCategoryFor('Defensa de la fe'), 'Doctrina y apologética');
    expect(dictionaryCategoryFor('Polémica teológica'), 'Doctrina y apologética');
    expect(dictionaryCategoryFor('Educación cristiana'), 'Iglesia, culto y misión');
    expect(dictionaryCategoryFor('Práctica de la iglesia'), 'Iglesia, culto y misión');
    expect(dictionaryCategoryFor('Personajes bíblicos'), 'Biblia y estudio bíblico');
    expect(dictionaryCategoryFor('Pacto bíblico'), 'Teología bíblica');
    expect(dictionaryCategoryFor('Pacto y salvación'), 'Salvación y soteriología');
    expect(dictionaryCategoryFor('Enseñanza de Jesús'), 'Cristología');
  });

}
