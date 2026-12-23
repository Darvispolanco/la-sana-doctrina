import 'dart:core';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'tts_reader.dart';
import 'update_service.dart';
import 'content_update_service.dart';
import 'content_updates_tile.dart';
import 'donations_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dictionary_extra.dart';
import 'dictionary_data.dart';
import 'quiz_data.dart';
import 'study_data.dart';
export 'study_data.dart';
export 'dictionary_data.dart';
export 'quiz_data.dart';
const bool contentUpdatesEnabled = bool.fromEnvironment('ENABLE_CONTENT_UPDATES', defaultValue: true);

/// Convierte las referencias bíblicas reconocidas en enlaces accesibles.
/// La lectura bíblica se consulta desde la traducción RV1909 integrada en el APK.
class BibleReferenceText extends StatefulWidget {
  const BibleReferenceText({
    super.key,
    required this.text,
    this.style,
    this.contextText = '',
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle? style;
  final String contextText;
  final TextAlign textAlign;

  @override
  State<BibleReferenceText> createState() => _BibleReferenceTextState();
}

String normalizeBibleBookNumbering(String value) {
  const numberedBooks =
      r'(Samuel|Reyes|Crónicas|Corintios|Tesalonicenses|Timoteo|Pedro|Juan)';
  final pattern = RegExp(
    r'\b(primera|primero|segunda|segundo|tercera|tercero|1ª|1a|2ª|2a|3ª|3a)'
    r'(?:\s+(?:carta|epístola|epistola))?'
    r'\s+(?:(?:de|a)\s+(?:los?\s+)?)?' +
        numberedBooks +
        r'\b',
    caseSensitive: false,
  );
  return value.replaceAllMapped(pattern, (match) {
    final ordinal = match.group(1)!.toLowerCase();
    final number = (ordinal.startsWith('1') || ordinal.startsWith('prim'))
        ? '1'
        : (ordinal.startsWith('2') || ordinal.startsWith('seg'))
            ? '2'
            : '3';
    final book = match.group(2)!;
    final canonicalBook =
        '${book[0].toUpperCase()}${book.substring(1).toLowerCase()}';
    return '$number $canonicalBook';
  });
}

class _BibleReferenceTextState extends State<BibleReferenceText> {
  static final RegExp _referencePattern = RegExp(
    r'(^|[^A-Za-zÁÉÍÓÚÜÑ])((?:[1-3]\s+)?(?:Génesis|Éxodo|Levítico|Números|Deuteronomio|Josué|Jueces|Rut|'
    r'1\s*Samuel|2\s*Samuel|1\s*Reyes|2\s*Reyes|1\s*Crónicas|2\s*Crónicas|Esdras|Nehemías|Ester|Job|Salmos?|Proverbios|'
    r'Eclesiastés|Cantar de los Cantares|Cantares|Isaías|Jeremías|Lamentaciones|Ezequiel|Daniel|Oseas|Joel|Amós|Abdías|Jonás|'
    r'Miqueas|Nahúm|Habacuc|Sofonías|Hageo|Zacarías|Malaquías|Mateo|Marcos|Lucas|Juan|Hechos|Romanos|'
    r'Gn|Gen|Gé|Ex|Exo|Lv|Lev|Nm|Num|Dt|Deut|Jos|Jue|Juec|Rt|1\s*S(?:am)?|2\s*S(?:am)?|1\s*R(?:ey)?|2\s*R(?:ey)?|1\s*Cr(?:o)?|2\s*Cr(?:o)?|Esd|Neh|Ne|Est|Sal|Salmo|Pr|Prov|Ec|Ecl|Cnt|Can|Is|Isa|Jer|Lam|Ez|Eze|Dn|Dan|Os|Ose|Jl|Joel|Am|Amos|Abd|Jon|Mi|Mique|Nah|Hab|Sof|So|Hag|Zac|Mal|Mt|Mat|Mr|Mc|Mar|Lc|Luc|Jn|Jua|Hch|Hech|Ro|Rom|1\s*Co|2\s*Co|1\s*Cor|2\s*Cor|Ga|Gal|Gá|Ef|Efe|Fil|Flp|Fp|Col|1\s*Ts|2\s*Ts|1\s*Tes|2\s*Tes|1\s*Ti|2\s*Ti|1\s*Tim|2\s*Tim|Tit|Flm|File|He|Heb|Stg|Sant|1\s*P|2\s*P|1\s*Pe|2\s*Pe|1\s*Jn|2\s*Jn|3\s*Jn|1\s*Ju|2\s*Ju|3\s*Ju|Jud|Ap|Apoc|'
    r'1\s*Corintios|2\s*Corintios|Gálatas|Efesios|Filipenses|Colosenses|1\s*Tesalonicenses|2\s*Tesalonicenses|'
    r'1\s*Timoteo|2\s*Timoteo|Tito|Filemón|Hebreos|Santiago|1\s*Pedro|2\s*Pedro|1\s*Juan|2\s*Juan|3\s*Juan|Judas|Apocalipsis)'
    r'(?:\.)?\s+(?:\d{1,3}:\d{1,3}(?:\s*[-–]\s*(?:\d{1,3}:)?\d{1,3})?(?:,\s*(?![1-3]\s+[A-Za-zÁÉÍÓÚÜÑ])\d{1,3}(?!\s+[A-Za-zÁÉÍÓÚÜÑ][A-Za-zÁÉÍÓÚÜÑ]+\s+\d)(?:\s*[-–]\s*\d{1,3})?)*|\d{1,3}(?:\s*[-–]\s*\d{1,3})?)'
    r'(?:\s*;\s*(?![1-3]\s+[A-Za-zÁÉÍÓÚÜÑ])(?:\d{1,3}:)?\d{1,3}(?!\s+[A-Za-zÁÉÍÓÚÜÑ][A-Za-zÁÉÍÓÚÜÑ]+\s+\d)(?:\s*[-–]\s*(?:\d{1,3}:)?\d{1,3})?(?:,\s*(?![1-3]\s+[A-Za-zÁÉÍÓÚÜÑ])\d{1,3}(?!\s+[A-Za-zÁÉÍÓÚÜÑ][A-Za-zÁÉÍÓÚÜÑ]+\s+\d)(?:\s*[-–]\s*\d{1,3})?)*)*)(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  final List<TapGestureRecognizer> _recognizers = [];

  // Recupera el párrafo que contiene exactamente la referencia pulsada.
  // Si el contenido no tiene párrafos separados, amplía la selección a varias
  // oraciones anteriores y posteriores sin mezclar otra referencia.
  String _contextForReference(String reference) {
    final source = widget.contextText.trim();
    if (source.isEmpty) return '';

    final normalizedSource = normalizeBibleBookNumbering(source);
    final normalizedReference = normalizeBibleBookNumbering(reference);
    final index = normalizedSource.toLowerCase().indexOf(
      normalizedReference.toLowerCase(),
    );
    if (index < 0) return '';

    final paragraphBreak = RegExp(r'\n\s*\n');
    var start = 0;
    var end = normalizedSource.length;
    for (final match in paragraphBreak.allMatches(normalizedSource)) {
      if (match.end <= index) {
        start = match.end;
      } else if (match.start > index) {
        end = match.start;
        break;
      }
    }

    var context = normalizedSource.substring(start, end).trim();
    if (context.length < 180) {
      final boundaries = RegExp(r'[.!?](?=\s|$)');
      final sentenceStarts = <int>[0];
      for (final match in boundaries.allMatches(normalizedSource)) {
        sentenceStarts.add(match.end);
      }
      var sentenceIndex = sentenceStarts.lastIndexWhere((value) => value <= index);
      if (sentenceIndex < 0) sentenceIndex = 0;
      final firstSentence = (sentenceIndex - 2).clamp(0, sentenceStarts.length - 1);
      final lastSentence = (sentenceIndex + 3).clamp(0, sentenceStarts.length - 1);
      final expandedStart = sentenceStarts[firstSentence];
      final expandedEnd = lastSentence + 1 < sentenceStarts.length
          ? sentenceStarts[lastSentence + 1]
          : normalizedSource.length;
      context = normalizedSource.substring(expandedStart, expandedEnd).trim();
    }

    if (context.length > 2200) {
      final localIndex = index - start;
      final windowStart = (localIndex - 900).clamp(0, context.length);
      final windowEnd = (localIndex + 1300).clamp(0, context.length);
      context = context.substring(windowStart, windowEnd).trim();
      context = '…$context…';
    }
    return context;
  }

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();

    final spans = <TextSpan>[];
    var cursor = 0;
    final normalizedText = normalizeBibleBookNumbering(widget.text);
    for (final match in _referencePattern.allMatches(normalizedText)) {
      final prefix = match.group(1)!;
      final referenceStart = match.start + prefix.length;
      if (referenceStart > cursor) {
        spans.add(TextSpan(text: normalizedText.substring(cursor, referenceStart)));
      }
      final reference = match.group(2)!;
      final recognizer = TapGestureRecognizer()
        ..onTap = () => showDialog<void>(
          context: context,
          builder: (_) => BiblePassageDialog(
            reference: reference,
            contextText: _contextForReference(reference),
          ),
        );
      _recognizers.add(recognizer);
      spans.add(TextSpan(
        text: reference,
        style: const TextStyle(
          color: Color(0xFF8A6725),
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          fontWeight: FontWeight.w700,
        ),
        recognizer: recognizer,
      ));
      cursor = match.end;
    }
    if (cursor < normalizedText.length) {
      spans.add(TextSpan(text: normalizedText.substring(cursor)));
    }

    return RichText(
      textAlign: widget.textAlign,
      text: TextSpan(
        style: widget.style ?? const TextStyle(color: Color(0xFF263445)),
        children: spans,
      ),
    );
  }
}

/// Ajusta diferencias conocidas de numeración entre RVR1960 y RV1909.
String normalizeRv1909Location(String bookName, String location) {
  final book = bookName.toLowerCase().replaceAll('á', 'a');
  final normalized = location.trim().replaceAll('–', '-');
  if (book == 'judas') {
    final judasParts = normalized.split('-');
    final isValidJudasLocation = judasParts.length <= 2 && judasParts.every((part) {
      final verse = int.tryParse(part);
      return verse != null && verse >= 1 && verse <= 25;
    });
    if (isValidJudasLocation) return '1:$normalized';
  }
  if (book == '2 corintios') {
    final match = RegExp(r'^13:(\d+)(?:-(\d+))?$').firstMatch(normalized);
    if (match != null) {
      final first = int.parse(match.group(1)!);
      final last = int.tryParse(match.group(2) ?? '') ?? first;
      if (first <= 14 && last >= 14) {
        return first == 14 && last == 14 ? '13:13' : '13:$first-13';
      }
    }
  }
  if (book == 'jonas' && normalized == '1:17') return '2:1';
  if (book == 'jonas') {
    final jonahChapterTwo =
        RegExp(r'^2:1(?:-(\d+))?$').firstMatch(normalized);
    if (jonahChapterTwo != null) {
      final last = int.tryParse(jonahChapterTwo.group(1) ?? '') ?? 1;
      return last == 1 ? '2:2' : '2:2-$last';
    }
  }
  return normalized;
}

/// Busca primero una coincidencia exacta y, después, el comentario más específico
/// cuyo ámbito cubra completamente la referencia solicitada.
Map<String, dynamic>? findCuratedCommentaryForReference(
  Map<String, dynamic> commentaries,
  String normalizedReference,
) {
  final exact = commentaries[normalizedReference];
  if (exact is Map<String, dynamic>) return exact;

  String normalizeBook(String value) => value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  final requested = RegExp(r'^(.*?)\s+(\d{1,3}):(\d+)(?:-(\d+))?
List<String> expandChainedBibleReferences(
  String reference, {
  int? bookChapterCount,
}) {
  final parts = reference.split(';').map((part) => part.trim()).toList();
  if (parts.length == 1) return parts;
  final first =
      RegExp(r'^(.*?)\s+(\d{1,3}(?::|$).*)$').firstMatch(parts.first);
  if (first == null) {
    throw const FormatException(
      'La referencia encadenada no tiene un libro o capítulo inicial válido.',
    );
  }
  final book = first.group(1)!.trim();
  final initialLocation = first.group(2)!.trim();
  var currentChapter =
      int.tryParse(RegExp(r'^(\d{1,3}):').firstMatch(initialLocation)?.group(1) ?? '');
  final expanded = <String>[parts.first];
  for (final part in parts.skip(1)) {
    if (part.isEmpty) {
      throw const FormatException(
        'La referencia contiene un tramo vacío después del punto y coma.',
      );
    }
    if (!RegExp(r'^\d').hasMatch(part)) {
      expanded.add(part);
      continue;
    }
    if (part.contains(':')) {
      expanded.add('$book $part');
      currentChapter = int.tryParse(part.split(':').first);
      continue;
    }
    final chapterRange =
        RegExp(r'^(\d+)\s*[-–]\s*(\d+)$').firstMatch(part);
    if (chapterRange != null && currentChapter != null) {
      final firstChapter = int.parse(chapterRange.group(1)!);
      final lastChapter = int.parse(chapterRange.group(2)!);
      if (firstChapter > currentChapter &&
          bookChapterCount != null &&
          lastChapter <= bookChapterCount) {
        expanded.add('$book $part');
        currentChapter = lastChapter;
        continue;
      }
    }
    expanded.add(currentChapter == null
        ? '$book $part'
        : '$book $currentChapter:$part');
  }
  return expanded;
}
class BiblePassageDialog extends StatefulWidget {
  const BiblePassageDialog({
    super.key,
    required this.reference,
    required this.contextText,
  });

  final String reference;
  final String contextText;

  @override
  State<BiblePassageDialog> createState() => _BiblePassageDialogState();
}

class _BiblePassageDialogState extends State<BiblePassageDialog> {
  late final Future<Map<String, dynamic>> _offlineBible;

  @override
  void initState() {
    super.initState();
    _offlineBible = _loadBible();
  }

  Future<Map<String, dynamic>> _loadBible() async {
    final source = await ContentUpdateService.loadText(
      'biblia/rv1909.json',
      fallbackAssetPath: 'assets/bible/rv1909.json',
    );
    return jsonDecode(source) as Map<String, dynamic>;
  }

  String _normalizeBook(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll('ü', 'u')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  String _canonicalBookAlias(String value) {
    final key = _normalizeBook(value);
    const aliases = <String, String>{
      'gn': 'Génesis', 'gen': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico',
      'nm': 'Números', 'num': 'Números', 'dt': 'Deuteronomio', 'jos': 'Josué',
      'jue': 'Jueces', 'rt': 'Rut', '1 s': '1 Samuel', '2 s': '2 Samuel',
      '1 r': '1 Reyes', '2 r': '2 Reyes', '1 cr': '1 Crónicas', '2 cr': '2 Crónicas',
      'neh': 'Nehemías', 'est': 'Ester', 'sal': 'Salmos', 'pr': 'Proverbios',
      'prov': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares', 'is': 'Isaías',
      'jer': 'Jeremías', 'ez': 'Ezequiel', 'dn': 'Daniel', 'os': 'Oseas', 'jl': 'Joel',
      'am': 'Amós', 'abd': 'Abdías', 'jon': 'Jonás', 'mi': 'Miqueas', 'nah': 'Nahúm',
      'hab': 'Habacuc', 'sof': 'Sofonías', 'hag': 'Hageo', 'zac': 'Zacarías',
      'mal': 'Malaquías', 'mt': 'Mateo', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
      'hch': 'Hechos', 'ro': 'Romanos', '1 co': '1 Corintios', '2 co': '2 Corintios',
      'ga': 'Gálatas', 'gá': 'Gálatas', 'ef': 'Efesios', 'fil': 'Filipenses',
      'flp': 'Filipenses', 'col': 'Colosenses', '1 ts': '1 Tesalonicenses',
      '2 ts': '2 Tesalonicenses', '1 ti': '1 Timoteo', '2 ti': '2 Timoteo',
      'tit': 'Tito', 'flm': 'Filemón', 'he': 'Hebreos', 'stg': 'Santiago',
      '1 p': '1 Pedro', '2 p': '2 Pedro', '1 jn': '1 Juan', '2 jn': '2 Juan',
      '3 jn': '3 Juan', 'jud': 'Judas', 'ap': 'Apocalipsis',
    };
    return aliases[key] ?? value;
  }

  Future<String> _readOfflinePassage(String reference) async {
    final bible = await _offlineBible;
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final firstReference =
        RegExp(r'^(.*?)\s+(\d{1,3}(?::|$).*)$').firstMatch(reference.trim());
    int? bookChapterCount;
    if (firstReference != null) {
      final canonical = _normalizeBook(
        _canonicalBookAlias(firstReference.group(1)!.trim()),
      );
      for (final book in books) {
        if (_normalizeBook(book['name'] as String) == canonical) {
          bookChapterCount = (book['chapters'] as List<dynamic>).length;
          break;
        }
      }
    }
    final List<String> expanded;
    try {
      expanded = expandChainedBibleReferences(
        reference,
        bookChapterCount: bookChapterCount,
      );
    } on FormatException catch (error) {
      return error.message;
    }
    if (expanded.length > 1) {
      final passages = <String>[];
      for (final item in expanded) {
        final passage = await _readOfflinePassage(item);
        if (passage.startsWith('No se pudo ') ||
            passage.startsWith('No se encontró ') ||
            passage.startsWith('El rango ') ||
            passage.startsWith('La referencia ') ||
            passage.startsWith('La selección ')) {
          return passage;
        }
        passages.add(passage);
      }
      return passages.join('\n\n──────────\n\n');
    }

    final normalized = _normalizeBook(reference);
    Map<String, dynamic>? selectedBook;
    String? passagePart;
    final aliases = <String, String>{
      'salmo': 'Salmos',
      'salmos': 'Salmos',
      'cantar de los cantares': 'Cantares',
      'cantares': 'Cantares',
      ...<String, String>{
        'gn': 'Génesis', 'gen': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico',
        'nm': 'Números', 'num': 'Números', 'dt': 'Deuteronomio', 'jos': 'Josué',
        'jue': 'Jueces', 'rt': 'Rut', '1 s': '1 Samuel', '2 s': '2 Samuel',
        '1 r': '1 Reyes', '2 r': '2 Reyes', '1 cr': '1 Crónicas', '2 cr': '2 Crónicas',
        'neh': 'Nehemías', 'est': 'Ester', 'sal': 'Salmos', 'pr': 'Proverbios',
        'prov': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares', 'is': 'Isaías',
        'jer': 'Jeremías', 'ez': 'Ezequiel', 'dn': 'Daniel', 'os': 'Oseas', 'jl': 'Joel',
        'am': 'Amós', 'abd': 'Abdías', 'jon': 'Jonás', 'mi': 'Miqueas', 'nah': 'Nahúm',
        'hab': 'Habacuc', 'sof': 'Sofonías', 'hag': 'Hageo', 'zac': 'Zacarías',
        'mal': 'Malaquías', 'mt': 'Mateo', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
        'hch': 'Hechos', 'ro': 'Romanos', '1 co': '1 Corintios', '2 co': '2 Corintios',
        'ga': 'Gálatas', 'gá': 'Gálatas', 'ef': 'Efesios', 'fil': 'Filipenses',
        'flp': 'Filipenses', 'col': 'Colosenses', '1 ts': '1 Tesalonicenses',
        '2 ts': '2 Tesalonicenses', '1 ti': '1 Timoteo', '2 ti': '2 Timoteo',
        'tit': 'Tito', 'flm': 'Filemón', 'he': 'Hebreos', 'stg': 'Santiago',
        '1 p': '1 Pedro', '2 p': '2 Pedro', '1 jn': '1 Juan', '2 jn': '2 Juan',
        '3 jn': '3 Juan', 'jud': 'Judas', 'ap': 'Apocalipsis',
      },
    };

    for (final book in books) {
      final name = book['name'] as String;
      if (normalized.startsWith(_normalizeBook(name) + ' ')) {
        if (selectedBook == null ||
            name.length > (selectedBook['name'] as String).length) {
          selectedBook = book;
          passagePart = reference.substring(name.length).trim();
        }
      }
    }

    if (selectedBook == null) {
      final separator = reference.lastIndexOf(' ');
      final rawBook = separator < 0 ? reference : reference.substring(0, separator);
      final canonical = _canonicalBookAlias(rawBook);
      if (canonical != rawBook) {
        selectedBook = books.firstWhere((book) => _normalizeBook(book['name'] as String) == _normalizeBook(canonical));
        passagePart = reference.substring(separator + 1).trim();
      }
    }

    if (selectedBook == null) {
      for (final entry in aliases.entries) {
        if (normalized.startsWith(entry.key + ' ')) {
          selectedBook = books.firstWhere((book) => book['name'] == entry.value);
          passagePart = reference.substring(entry.key.length).trim();
          break;
        }
      }
    }

    if (selectedBook == null || passagePart == null) {
      return 'No se pudo identificar el libro de esta referencia.';
    }
    passagePart = normalizeRv1909Location(
      selectedBook['name'] as String,
      passagePart,
    );

    final chapters =
        (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? findChapter(int number) {
      for (final item in chapters) {
        if (item['number'] == number) return item;
      }
      return null;
    }
    final selectedByChapter = <int, Set<int>>{};
    final location = RegExp(r'^(\d{1,3}):(.+)$').firstMatch(passagePart);
    if (location != null) {
      final firstChapter = int.parse(location.group(1)!);
      final detail = location.group(2)!.replaceAll('–', '-').trim();
      final cross = RegExp(r'^(\d+)\s*-\s*(?:(\d+):)?(\d+)$').firstMatch(detail);
      if (cross != null) {
        final firstVerse = int.parse(cross.group(1)!);
        final lastChapter = int.tryParse(cross.group(2) ?? '') ?? firstChapter;
        final lastVerse = int.parse(cross.group(3)!);
        if (lastChapter < firstChapter || lastChapter - firstChapter > 10 ||
            (lastChapter == firstChapter && lastVerse < firstVerse)) {
          return 'El rango de capítulos o versículos no es válido.';
        }
        for (var n = firstChapter; n <= lastChapter; n++) {
          final chapter = findChapter(n);
          if (chapter == null) return 'No se encontró el capítulo $n en la RV1909.';
          final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
          final from = n == firstChapter ? firstVerse : 1;
          final to = n == lastChapter ? lastVerse :
              verses.map((v) => (v['endNumber'] as int?) ?? (v['number'] as int)).fold<int>(0, (x, y) => x > y ? x : y);
          selectedByChapter[n] = {for (var v = from; v <= to; v++) v};
        }
      } else {
        if (findChapter(firstChapter) == null) return 'No se encontró el capítulo $firstChapter en la RV1909.';
        final wanted = <int>{};
        var invalid = false;
        for (final part in detail.split(',')) {
          final range = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
          if (range == null) { invalid = true; continue; }
          final from = int.parse(range.group(1)!);
          final to = int.tryParse(range.group(2) ?? '') ?? from;
          if (to < from || to - from > 100) { invalid = true; continue; }
          for (var v = from; v <= to; v++) { wanted.add(v); }
        }
        if (invalid || wanted.isEmpty) return 'La referencia contiene un tramo de versículos no válido.';
        selectedByChapter[firstChapter] = wanted;
      }
    } else {
      final range = RegExp(r'^(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?$').firstMatch(passagePart);
      if (range == null) return 'La referencia no tiene un formato válido.';
      final from = int.parse(range.group(1)!);
      final to = int.tryParse(range.group(2) ?? '') ?? from;
      if (to < from || to - from > 10) return 'El rango de capítulos no es válido.';
      if (chapters.length == 1) {
        final chapter = findChapter(1);
        if (chapter == null) return 'No se encontró el capítulo del libro en la RV1909.';
        final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
        final maxVerse = verses.map((v) => v['number'] as int).fold<int>(0, (x, y) => x > y ? x : y);
        if (to > maxVerse) return 'La referencia contiene versículos inexistentes.';
        selectedByChapter[1] = {for (var v = from; v <= to; v++) v};
      } else {
        for (var n = from; n <= to; n++) {
          final chapter = findChapter(n);
          if (chapter == null) return 'No se encontró el capítulo $n en la RV1909.';
          final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
          selectedByChapter[n] = verses.map((v) => v['number'] as int).toSet();
        }
      }
    }
    final output = <String>[];
    for (final entry in selectedByChapter.entries) {
      final chapter = findChapter(entry.key);
      if (chapter == null) return 'No se encontró el capítulo ' + entry.key.toString() + ' en la RV1909.';
      final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
      final selected = verses.where((v) {
        final first = v['number'] as int;
        final last = (v['endNumber'] as int?) ?? first;
        return entry.value.any((number) => number >= first && number <= last);
      }).toList();
      final covered = <int>{};
      for (final verse in selected) {
        final first = verse['number'] as int;
        final last = (verse['endNumber'] as int?) ?? first;
        for (var number = first; number <= last; number++) {
          if (entry.value.contains(number)) covered.add(number);
        }
      }
      if (selected.isEmpty || covered.length != entry.value.length) {
        return 'La referencia contiene versículos inexistentes o incompletos en la RV1909.';
      }
      if (selectedByChapter.length > 1 || (location == null && chapters.length > 1)) {
        output.add('Capítulo ' + entry.key.toString());
      }
      output.add(selected.map((v) => v['text'] as String).join('\n\n'));
    }
    if (output.isEmpty) return 'No se encontró el pasaje solicitado en la RV1909.';
    return output.join('\n\n');
  }

  Future<String> _readContextualPassage(String reference) async {
    final bible = await _offlineBible;
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final match = RegExp(r'^(.*?)\s+(\d{1,3}):(.+)$').firstMatch(reference.trim());
    if (match == null) throw FormatException('Referencia no válida: $reference');
    final rawBook = _normalizeBook(_canonicalBookAlias(match.group(1)!));
    final mappedLocation = normalizeRv1909Location(
      _canonicalBookAlias(match.group(1)!),
      '${match.group(2)}:${match.group(3)}',
    );
    final mappedMatch =
        RegExp(r'^(\d{1,3}):(.+)$').firstMatch(mappedLocation)!;
    final chapterNo = int.parse(mappedMatch.group(1)!);
    Map<String, dynamic>? selectedBook;
    for (final book in books) {
      final name = _normalizeBook(book['name'] as String);
      if (rawBook == name ||
          (rawBook == 'salmo' && name == 'salmos') ||
          (rawBook == 'cantar de los cantares' && name == 'cantares')) {
        selectedBook = book;
        break;
      }
    }
    if (selectedBook == null) throw FormatException('No se identificó el libro: ${match.group(1)}');
    final chapters = (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? chapter;
    for (final item in chapters) {
      if (item['number'] == chapterNo) chapter = item;
    }
    if (chapter == null) throw FormatException('No se encontró el capítulo $chapterNo.');
    final wanted = <int>{};
    for (final part in mappedMatch.group(2)!.replaceAll('–', '-').split(',')) {
      final range = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
      if (range == null) throw FormatException('Tramo de versículos no válido: $part');
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last < first || last - first > 100) throw FormatException('Rango de versículos no válido.');
      for (var n = first; n <= last; n++) { wanted.add(n); }
    }
    final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected = verses.where((v) {
      final first = v['number'] as int;
      final last = (v['endNumber'] as int?) ?? first;
      return wanted.any((number) => number >= first && number <= last);
    }).toList();
    final covered = <int>{};
    for (final verse in selected) {
      final first = verse['number'] as int;
      final last = (verse['endNumber'] as int?) ?? first;
      for (var number = first; number <= last; number++) {
        if (wanted.contains(number)) covered.add(number);
      }
    }
    if (selected.isEmpty || covered.length != wanted.length) {
      throw FormatException('La referencia contiene versículos inexistentes o incompletos en la RV1909.');
    }
    final normalizedReference = _normalizeBook(reference)
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('–', '-')
        .trim();
    Map<String, dynamic>? curatedCommentary;
    try {
      final commentarySource = await ContentUpdateService.loadTextLatest(
        'exegesis/passage_commentaries.json',
        fallbackAssetPath: 'assets/exegesis/passage_commentaries.json',
      );
      final corpus = jsonDecode(commentarySource) as Map<String, dynamic>;
      final commentaries = corpus['commentaries'] as Map<String, dynamic>;
      for (final segment in const <String>[
        'branch_unique_merged_01.json',
        'branch_unique_merged_02.json',
        'supplemental_commentaries.json',
      ]) {
        final path = 'exegesis/$segment';
        try {
          final segmentSource = await ContentUpdateService.loadTextLatest(
            path,
            fallbackAssetPath: 'assets/$path',
          );
          final payload = jsonDecode(segmentSource) as Map<String, dynamic>;
          final additions =
              payload['commentaries'] as Map<String, dynamic>? ?? {};
          commentaries.addAll(additions);
        } catch (error) {
          debugPrint('No se pudo cargar el segmento exegético $segment: $error');
        }
      }
      curatedCommentary = findCuratedCommentaryForReference(
        commentaries,
        normalizedReference,
      );
    } catch (error) {
      debugPrint('No se pudo cargar el corpus exegético: $error');
    }
    final firstNo = wanted.reduce((a, b) => a < b ? a : b);
    final lastNo = wanted.reduce((a, b) => a > b ? a : b);
    final before = verses.where((v) {
      final end = (v['endNumber'] as int?) ?? (v['number'] as int);
      return end < firstNo && end >= firstNo - 3;
    }).toList();
    final after = verses.where((v) =>
        (v['number'] as int) > lastNo &&
        (v['number'] as int) <= lastNo + 3).toList();
    String serialize(List<Map<String, dynamic>> items) => items.map((v) {
      final first = v['number'] as int;
      final end = (v['endNumber'] as int?) ?? first;
      final label = end > first ? '$first-$end' : '$first';
      return '$label: ${v['text']}';
    }).join('\n');
    return jsonEncode({'book': selectedBook['name'], 'chapter': chapterNo,
      'before': serialize(before), 'selected': serialize(selected), 'after': serialize(after),
      'commentary': curatedCommentary});
  }


  Widget _buildExegesisContent(String contextualData) {
    final data = jsonDecode(contextualData) as Map<String, dynamic>;
    final curated = data['commentary'];
    if (curated is! Map<String, dynamic>) {
      return SelectableText(
        _appliedContext(contextualData),
        style: const TextStyle(color: Color(0xFF263445), fontSize: 13, height: 1.6),
      );
    }

    final sections = curated['sections'] as List<dynamic>? ?? [];
    final related = curated['biblicalReferences'] as List<dynamic>? ?? [];
    final bibliography = curated['bibliography'] as List<dynamic>? ?? [];
    final title = curated['title']?.toString() ?? widget.reference;
    final genre = curated['genre']?.toString() ?? 'Comentario bíblico';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFECE6D8),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD9CBAE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'COMENTARIO EXEGÉTICO DOCUMENTADO',
                style: TextStyle(
                  color: Color(0xFF806126),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .65,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${curated['scope'] ?? widget.reference} · $genre',
                style: const TextStyle(
                  color: Color(0xFF526174),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final rawSection in sections)
          if (rawSection is List && rawSection.length >= 2)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFEFB),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFE3D9C5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rawSection[0].toString(),
                    style: const TextStyle(
                      color: Color(0xFF14243A),
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  SelectableText(
                    rawSection[1].toString(),
                    style: const TextStyle(
                      color: Color(0xFF344255),
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 5),
          const Text(
            'PASAJES BÍBLICOS RELACIONADOS',
            style: TextStyle(
              color: Color(0xFF14243A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            related.join(' · '),
            style: const TextStyle(color: Color(0xFF526174), fontSize: 12, height: 1.5),
          ),
        ],
        if (bibliography.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFE3D9C5)),
          const Text(
            'BIBLIOGRAFÍA DE CONSULTA',
            style: TextStyle(
              color: Color(0xFF14243A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in bibliography)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: SelectableText(
                '• ${item.toString()}',
                style: const TextStyle(color: Color(0xFF526174), fontSize: 11, height: 1.45),
              ),
            ),
        ],
      ],
    );
  }

  String _appliedContext(String contextualData) {
    final data = jsonDecode(contextualData) as Map<String, dynamic>;
    final book = data['book'] as String;
    final chapter = data['chapter'];
    final before = (data['before'] as String).trim();
    final selected = (data['selected'] as String).trim();
    final after = (data['after'] as String).trim();
    final curated = data['commentary'];
    if (curated is Map<String, dynamic>) {
      final sections = curated['sections'] as List<dynamic>;
      final output = StringBuffer()
        ..writeln('EXÉGESIS ESPECIALIZADA · COMENTARIO DOCUMENTADO')
        ..writeln(curated['title'] ?? widget.reference)
        ..writeln('Pasaje: ${curated['scope'] ?? widget.reference}')
        ..writeln('Género: ${curated['genre'] ?? 'No especificado'}')
        ..writeln();
      for (var index = 0; index < sections.length; index++) {
        final section = sections[index] as List<dynamic>;
        if (section.length < 2) continue;
        output
          ..writeln('${index + 1}. ${section[0]}')
          ..writeln()
          ..writeln(section[1])
          ..writeln();
      }
      final biblicalReferences = curated['biblicalReferences'] as List<dynamic>? ?? [];
      final bibliography = curated['bibliography'] as List<dynamic>? ?? [];
      if (biblicalReferences.isNotEmpty) {
        output
          ..writeln('PASAJES RELACIONADOS')
          ..writeln(biblicalReferences.join(' · '))
          ..writeln();
      }
      if (bibliography.isNotEmpty) {
        output
          ..writeln('BIBLIOGRAFÍA DE CONSULTA')
          ..writeln(bibliography.map((item) => '• $item').join('\n'));
      }
      return output.toString().trim();
    }

    final sourceContext = widget.contextText.trim();
    String plainText(String value) => value
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^\d+:\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .join(' ');
    final previousText = plainText(before);
    final selectedText = plainText(selected);
    final followingText = plainText(after);
    final output = StringBuffer()
      ..writeln('ANÁLISIS EXEGÉTICO Y CONTEXTUAL')
      ..writeln()
      ..writeln('Referencia examinada: ${widget.reference}')
      ..writeln('Ubicación: ${book}, capítulo ${chapter}')
      ..writeln('Texto bíblico consultado: Reina-Valera 1909')
      ..writeln()
      ..writeln('1. DELIMITACIÓN DEL PASAJE')
      ..writeln('La unidad examinada corresponde a la referencia seleccionada. La delimitación debe respetar sus conexiones sintácticas y argumentales; no se debe separar una frase de la oración, párrafo o discurso al que pertenece.')
      ..writeln()
      ..writeln('TEXTO DE LA UNIDAD')
      ..writeln(selectedText);
    if (previousText.isNotEmpty) {
      output
        ..writeln()
        ..writeln('2. CONTEXTO LITERARIO ANTERIOR')
        ..writeln('Los versículos precedentes aportan el punto de partida del argumento. Deben leerse como parte de la misma unidad cuando exista continuidad temática o gramatical.')
        ..writeln(previousText);
    }
    if (followingText.isNotEmpty) {
      output
        ..writeln()
        ..writeln('3. CONTEXTO LITERARIO POSTERIOR')
        ..writeln('Los versículos siguientes permiten comprobar cómo continúa, se desarrolla o concluye la idea. Este contexto evita convertir una expresión aislada en una afirmación distinta de la intención del pasaje.')
        ..writeln(followingText);
    }
    if (sourceContext.isNotEmpty) {
      output
        ..writeln()
        ..writeln('4. RELACIÓN CON EL ARGUMENTO DEL ESTUDIO')
        ..writeln('El párrafo desde el que se abrió la referencia muestra la afirmación doctrinal para la que se cita el texto. Esa afirmación debe comprobarse con el sentido propio del pasaje, sin hacer que la cita diga más de lo que su contexto permite.')
        ..writeln(sourceContext);
    }
    output
      ..writeln()
      ..writeln('5. OBSERVACIÓN TEXTUAL')
      ..writeln('La lectura debe identificar quién habla, a quién se dirige, qué afirma o pregunta, qué acción describe y qué conectores relacionan las ideas. Las palabras repetidas, contrastes, mandatos, razones y conclusiones deben observarse dentro de la unidad completa.')
      ..writeln()
      ..writeln('6. MARCO DEL CAPÍTULO Y DEL LIBRO')
      ..writeln('El pasaje pertenece a un capítulo y a una obra con un desarrollo propio. Su interpretación requiere revisar el propósito de esa sección, el género literario y la situación comunicativa que el mismo libro permite establecer. Los datos históricos no documentados no se presentan como hechos.')
      ..writeln()
      ..writeln('7. SÍNTESIS EXEGÉTICA')
      ..writeln('La conclusión debe surgir primero del texto y de su contexto inmediato. Después puede relacionarse con la enseñanza general de la Escritura. Una doctrina no debe establecerse a partir de una frase separada ni atribuir al autor una intención que el pasaje no demuestra.')
      ..writeln()
      ..writeln('8. ALCANCE DOCTRINAL Y APLICACIÓN')
      ..writeln('La aplicación doctrinal debe distinguir entre lo que el pasaje afirma directamente, lo que se deduce necesariamente de su argumento y lo que requiere confirmación mediante otros textos. Las referencias paralelas deben estudiarse en su propio contexto antes de armonizarlas.')
      ..writeln()
      ..writeln('9. CONTROL DE INTERPRETACIÓN')
      ..writeln('Esta guía se construye con el texto RV1909 y el contexto inmediato disponible. No inventa autoría, fecha, destinatarios, trasfondo histórico ni definiciones del hebreo o del griego. Cuando exista un comentario editorial documentado para esta referencia, se mostrará en lugar de esta guía general.');
    return output.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    const ink = Color(0xFF263445);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      title: Row(
        children: [
          const Icon(Icons.menu_book_rounded, color: Color(0xFF14243A)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.reference,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: height * 0.74,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: height * 0.22,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE3D9C5)),
                ),
                child: FutureBuilder<String>(
                  future: _readOfflinePassage(widget.reference),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'No se pudo abrir la Biblia sin conexión. Comprueba que el APK incluya los recursos bíblicos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: ink),
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      child: SelectableText(
                        snapshot.data ?? 'Pasaje no disponible.',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F0),
                  border: Border.all(color: const Color(0xFFE3D9C5)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ANÁLISIS EXEGÉTICO Y CONTEXTUAL',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .25,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Los comentarios documentados desarrollan el pasaje en su contexto literario, histórico y doctrinal. Si aún no existe una entrada especializada, se ofrece una guía contextual general basada en el texto y el contexto inmediato, sin atribuir datos históricos o lingüísticos no documentados.',
                        style: TextStyle(
                          color: Color(0xFF526174),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (widget.contextText.trim().isNotEmpty &&
                          !widget.reference.contains(';') &&
                          RegExp(r'^.+\s+\d{1,3}:\d{1,3}(?:\s*[-–]\s*\d{1,3})?(?:,\s*\d{1,3}(?:\s*[-–]\s*\d{1,3})?)*$')
                              .hasMatch(widget.reference.trim())) ...[
                        FutureBuilder<String>(
                          future: _readContextualPassage(widget.reference),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState != ConnectionState.done) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            if (snapshot.hasError) {
                              return const Text(
                                'No se pudo completar el análisis contextual de esta cita.',
                                style: TextStyle(color: ink, fontSize: 13, height: 1.5),
                              );
                            }
                            return _buildExegesisContent(
                              snapshot.data ?? 'Pasaje no disponible.',
                            );
                          },
                        ),
                      ] else
                        Text(
                          widget.reference.contains(';')
                              ? 'Esta cita reúne varios pasajes. Se muestran todos los textos solicitados, pero el análisis contextual debe consultarse por separado para cada pasaje.'
                              : 'Para este formato de referencia no se atribuye un comentario contextual automático. Se muestra el texto bíblico de la RV1909 sin mezclarlo con el análisis de otra cita.',
                          style: const TextStyle(color: ink, fontSize: 13, height: 1.5),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  unawaited(ShorebirdPatchService.checkAndDownload());
  runApp(const SanaDoctrinaApp());

  try {
    await SavedStudyStore.load();
  } catch (error, stackTrace) {
    debugPrint('No se pudieron recuperar los estudios guardados: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

class SanaDoctrinaApp extends StatelessWidget {
const SanaDoctrinaApp({super.key});

@override
Widget build(BuildContext context) {
const navy = Color(0xFF14243A);
const gold = Color(0xFFD5B46A);

return MaterialApp(
debugShowCheckedModeBanner: false,
title: 'La Sana Doctrina',
theme: ThemeData(
useMaterial3: true,
colorScheme: ColorScheme.fromSeed(
seedColor: navy,
primary: navy,
secondary: gold,
surface: const Color(0xFFF7F5F0),
),
scaffoldBackgroundColor: const Color(0xFFF7F5F0),
textTheme: ThemeData.light().textTheme.apply(
  bodyColor: const Color(0xFF263445),
  displayColor: navy,
),
appBarTheme: const AppBarTheme(
backgroundColor: navy,
foregroundColor: Colors.white,
centerTitle: false,
),
),
home: const HomeScreen(),
);
}
}

class HomeScreen extends StatefulWidget {
const HomeScreen({super.key});

@override
State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
int selectedIndex = 0;

List<Widget> get pages => <Widget>[
  _animatedPage(0, InicioTab(onNavigate: (i) { if (mounted) setState(() => selectedIndex = i); })),
  _animatedPage(1, const EstudiosTab()),
  _animatedPage(2, const DiccionarioTab()),
  _animatedPage(3, const CuestionariosTab()),
  _animatedPage(4, const GuardadosTab()),
];

Widget _animatedPage(int index, Widget child) => IgnorePointer(
  ignoring: selectedIndex != index,
  child: AnimatedOpacity(
    opacity: selectedIndex == index ? 1 : 0,
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOut,
    child: AnimatedSlide(
      offset: selectedIndex == index ? Offset.zero : const Offset(0.018, 0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: child,
    ),
  ),
);

static const titles = [
'La Sana Doctrina',
'Estudios bíblicos',
'Diccionario teológico',
'Cuestionarios',
'Mis guardados',
];

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: Text(
titles[selectedIndex],
style: const TextStyle(fontWeight: FontWeight.w700),
),
actions: [
IconButton(
tooltip: 'Apoyar el proyecto',
icon: const Icon(Icons.volunteer_activism_outlined),
onPressed: () => Navigator.push(
context,
MaterialPageRoute(builder: (_) => const DonationsPage()),
),
),
IconButton(
tooltip: 'Acerca de y privacidad',
icon: const Icon(Icons.info_outline),
onPressed: () => Navigator.push(
context,
MaterialPageRoute(builder: (_) => const AboutPage()),
),
),
],
),
body: IndexedStack(index: selectedIndex, children: pages),
bottomNavigationBar: NavigationBar(
selectedIndex: selectedIndex,
onDestinationSelected: (value) =>
setState(() => selectedIndex = value),
destinations: const [
NavigationDestination(
icon: Icon(Icons.home_outlined),
selectedIcon: Icon(Icons.home),
label: 'Inicio',
),
NavigationDestination(
icon: Icon(Icons.menu_book_outlined),
selectedIcon: Icon(Icons.menu_book),
label: 'Estudios',
),
NavigationDestination(
icon: Icon(Icons.auto_stories_outlined),
selectedIcon: Icon(Icons.auto_stories),
label: 'Diccionario',
),
NavigationDestination(
icon: Icon(Icons.quiz_outlined),
selectedIcon: Icon(Icons.quiz),
label: 'Pruebas',
),
NavigationDestination(
icon: Icon(Icons.bookmark_border),
selectedIcon: Icon(Icons.bookmark),
label: 'Guardados',
),
],
),
);
}
}

class InicioTab extends StatelessWidget {
  const InicioTab({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.965, end: 1),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) => Opacity(
          opacity: ((scale - 0.965) / 0.035).clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14243A), Color(0xFF243F5D)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2414243A),
                blurRadius: 22,
                offset: Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              BrandArtwork(),
              SizedBox(height: 18),
              Text(
                'CONOCIENDO MÁS DE DIOS',
                style: TextStyle(
                  color: Color(0xFFD5B46A),
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Crecer en la verdad de las Escrituras.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 14),
              Text(
                '“Pero tú habla lo que está de acuerdo con la sana doctrina”.',
                style: TextStyle(
                  color: Colors.white70,
                  height: 1.45,
                  fontStyle: FontStyle.italic,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Tito 2:1',
                style: TextStyle(
                  color: Color(0xFFD5B46A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 26),
      const SectionHeading('Explora la aplicación'),
      const SizedBox(height: 8),
      FeatureTile(
        icon: Icons.menu_book_rounded,
        title: 'Estudios bíblicos',
        subtitle: 'Explora los 150 estudios y profundiza en cada tema.',
        onTap: () => onNavigate(1),
      ),
      FeatureTile(
        icon: Icons.shield_outlined,
        title: 'Defensa de la doctrina',
        subtitle: 'Consulta los 100 estudios de defensa bíblica e histórica.',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DefensaDoctrinalPage()),
        ),
      ),
      FeatureTile(
        icon: Icons.search_rounded,
        title: 'Diccionario teológico',
        subtitle: 'Busca conceptos y términos de la sana doctrina.',
        onTap: () => onNavigate(2),
      ),
      FeatureTile(
        icon: Icons.quiz_rounded,
        title: 'Evaluaciones bíblicas',
        subtitle: 'Comprueba lo aprendido con preguntas explicadas.',
        onTap: () => onNavigate(3),
      ),
      FeatureTile(
        icon: Icons.bookmark_rounded,
        title: 'Mis guardados',
        subtitle: 'Vuelve rápidamente a tus estudios favoritos.',
        onTap: () => onNavigate(4),
      ),
      FeatureTile(
        icon: Icons.volunteer_activism_outlined,
        title: 'Apoyar el proyecto',
        subtitle: 'Contribuciones voluntarias mediante LAFISE o remesa.',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DonationsPage()),
        ),
      ),
      const SizedBox(height: 12),
      const SizedBox(height: 14),
      const Text(
        'Contenido de estudio fundamentado en las Escrituras.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.black54, fontSize: 12),
      ),
    ],
  );
}
class StudyCatalogStore {
  static List<Study> current = List<Study>.of(studyCatalog);

  static Future<List<Study>> loadUpdated() async {
    final loaded = await Future.wait(studyCatalog.map((fallback) async {
      try {
        final raw = await ContentUpdateService.loadText(
          'estudios/${fallback.number}.json',
          fallbackAssetPath: 'assets/content/estudios/${fallback.number}.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return fallback;
        final updated = Study.fromJson(decoded);
        return updated.number == fallback.number &&
                updated.title.trim().isNotEmpty &&
                updated.sections.isNotEmpty
            ? updated
            : fallback;
      } catch (error) {
        debugPrint('Se conserva el estudio ${fallback.number}: $error');
        return fallback;
      }
    }));
    current = loaded;
    return loaded;
  }
}

class EstudiosTab extends StatefulWidget {
const EstudiosTab({super.key});

static const studies = studyCatalog;
@override
State<EstudiosTab> createState() => _EstudiosTabState();
}

class _EstudiosTabState extends State<EstudiosTab> {
  String query = '';
  List<Study> _studies = StudyCatalogStore.current;

  @override
  void initState() {
    super.initState();
    _loadStudies();
  }

  Future<void> _loadStudies() async {
    final updated = await StudyCatalogStore.loadUpdated();
    if (mounted) setState(() => _studies = updated);
  }

  @override
  Widget build(BuildContext context) {
final normalizedQuery = _dictionarySortKey(query.trim());
final filteredStudies = _studies.where((study) {
  final searchableText = _dictionarySortKey([
    study.number,
    study.title,
    study.subtitle,
    study.introduction,
    study.conclusion,
    ...study.sections.expand((section) => [
      section.title,
      section.content,
      section.references,
    ]),
  ].join(' '));
  return normalizedQuery.isEmpty || searchableText.contains(normalizedQuery);
}).toList();

return ListView(
padding: const EdgeInsets.all(16),
children: [
const Text(
'Biblioteca de formación bíblica',
style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
const Text(
'Estudia las Escrituras tema por tema y fortalece tus fundamentos.',
),
const SizedBox(height: 14),
TextField(
onChanged: (value) => setState(() => query = value),
decoration: InputDecoration(
hintText: 'Buscar estudio por título o tema...',
prefixIcon: const Icon(Icons.search),
suffixIcon: query.isEmpty ? null : IconButton(onPressed: () => setState(() => query = ''), icon: const Icon(Icons.clear)),
border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
),
),
const SizedBox(height: 12),
Text(
  '${filteredStudies.length} de ${_studies.length} estudios',
  style: const TextStyle(color: Colors.black54),
),
const SizedBox(height: 8),
if (filteredStudies.isEmpty)
const Padding(padding: EdgeInsets.all(24), child: Text('No se encontraron estudios con esa búsqueda.'))
else
for (final study in filteredStudies)
Card(
clipBehavior: Clip.antiAlias,
child: ListTile(
contentPadding: const EdgeInsets.all(12),
leading: const CircleAvatar(
backgroundColor: Color(0xFFE9DFC8),
child: Icon(Icons.menu_book_outlined, color: Color(0xFF14243A)),
),
title: Text(
study.title,
style: const TextStyle(fontWeight: FontWeight.bold),
),
subtitle: Padding(
padding: const EdgeInsets.only(top: 5),
child: Text(study.subtitle),
),
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    ValueListenableBuilder<Set<String>>(
      valueListenable: SavedStudyStore.saved,
      builder: (context, saved, _) {
        final isSaved = saved.contains(study.number);
        return IconButton(
          tooltip: isSaved ? 'Quitar de guardados' : 'Guardar estudio',
          icon: Icon(
            isSaved ? Icons.bookmark : Icons.bookmark_border,
            color: const Color(0xFF14243A),
          ),
          onPressed: () => SavedStudyStore.toggle(study.number),
        );
      },
    ),
    const Icon(Icons.chevron_right),
  ],
),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => StudyDetailPage(study: study),
),
);
},
),
),
],
);
}
}

class SavedStudyStore {
static final ValueNotifier<Set<String>> saved = ValueNotifier<Set<String>>({});

static Future<void> load() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    saved.value = preferences.getStringList('saved_study_numbers')?.toSet() ?? <String>{};
  } catch (error, stackTrace) {
    debugPrint('No se pudieron cargar los estudios guardados: $error');
    debugPrintStack(stackTrace: stackTrace);
    saved.value = <String>{};
  }
}

static Future<void> toggle(String number) async {
  final next = Set<String>.from(saved.value);
  if (!next.add(number)) next.remove(number);
  saved.value = next;

  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList('saved_study_numbers', next.toList());
  } catch (error, stackTrace) {
    debugPrint('No se pudieron guardar los cambios localmente: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
}



class StudyDetailPage extends StatelessWidget {
final Study study;

const StudyDetailPage({super.key, required this.study});

@override
Widget build(BuildContext context) {
const navy = Color(0xFF14243A);
const gold = Color(0xFFD5B46A);

return Scaffold(
appBar: AppBar(
title: Text(study.title),
actions: [
ValueListenableBuilder<Set<String>>(
valueListenable: SavedStudyStore.saved,
builder: (context, saved, _) {
final isSaved = saved.contains(study.number);
return IconButton(
tooltip: isSaved ? 'Quitar de guardados' : 'Guardar estudio',
icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
onPressed: () => SavedStudyStore.toggle(study.number),
);
},
),
],
),
body: ListView(
padding: const EdgeInsets.all(20),
children: [
Container(
padding: const EdgeInsets.all(20),
decoration: BoxDecoration(
color: navy,
borderRadius: BorderRadius.circular(18),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'ESTUDIO SÓLIDO',
style: const TextStyle(
color: gold,
fontWeight: FontWeight.bold,
letterSpacing: 1.2,
),
),
const SizedBox(height: 10),
Text(
study.title,
style: const TextStyle(
color: Colors.white,
fontSize: 25,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 8),
Text(
study.subtitle,
style: const TextStyle(color: Colors.white70),
),
],
),
),
const SizedBox(height: 18),
TtsReaderControls(text: [
  study.title,
  study.subtitle,
  'Introducción. ${study.introduction}',
  ...study.sections.expand((section) => [section.title, section.content, 'Referencias bíblicas: ${section.references}']),
  'Conclusión. ${study.conclusion}',
].join('\n\n')),
const SizedBox(height: 4),
const Text(
'INTRODUCCIÓN',
style: TextStyle(
color: navy,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
const SizedBox(height: 8),
BibleReferenceText(
text: study.introduction,
contextText: study.introduction,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 24),
for (final section in study.sections) ...[
Text(
section.title,
style: const TextStyle(
color: navy,
fontSize: 19,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 9),
BibleReferenceText(
text: section.content,
contextText: section.content,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 12),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: const Color(0xFFEFE9DC),
borderRadius: BorderRadius.circular(10),
),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Icon(Icons.menu_book, color: navy),
const SizedBox(width: 9),
Expanded(
child: BibleReferenceText(
text: 'Referencias bíblicas: ${section.references}',
contextText: '${section.content}\n${section.references}',
style: const TextStyle(
color: navy,
fontWeight: FontWeight.w600,
),
),
),
],
),
),
const SizedBox(height: 24),
],
const Divider(),
const Text(
'CONCLUSIÓN',
style: TextStyle(
color: navy,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
const SizedBox(height: 8),
BibleReferenceText(
text: study.conclusion,
contextText: study.conclusion,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 30),
const Center(
child: Text(
'LA SANA DOCTRINA · CONOCIENDO MÁS DE DIOS',
textAlign: TextAlign.center,
style: TextStyle(
color: Colors.black54,
fontSize: 11,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
),const SizedBox(height: 20),
],
),
);
}
}

/// Agrupa las etiquetas históricas en categorías temáticas consistentes.
String dictionaryCategoryFor(String rawCategory) {
  final value = rawCategory.toLowerCase();

  if (value.contains('trinidad') || value.contains('trinitaria') ||
      value.contains('teología trinitaria')) return 'Trinidad';
  if (value.contains('cristolog') || value.contains('enseñanza de jesús')) return 'Cristología';
  if (value.contains('pneumatolog') || value.contains('espíritu santo')) return 'Pneumatología';
  if (value.contains('escatolog') || value.contains('profecía')) return 'Escatología';
  if (value.contains('pacto bíblico')) return 'Teología bíblica';
  if (value.contains('soteriolog') || value.contains('salvación') ||
      value.contains('redención') || value.contains('pacto')) return 'Salvación y soteriología';
  if (value.contains('hermenéut') || value.contains('interpretación') ||
      value.contains('estudio bíblico')) return 'Hermenéutica y estudio bíblico';
  if (value.contains('lenguas bíblicas') || value.contains('biblia y lenguas')) return 'Lenguas bíblicas';
  if (value.contains('historia')) return 'Historia bíblica y doctrinal';
  if (value.contains('eclesiolog') || value.contains('iglesia') ||
      value.contains('ministerio') || value.contains('misión') ||
      value.contains('culto') || value.contains('educación cristiana') ||
      value.contains('práctica de la iglesia')) return 'Iglesia, culto y misión';
  if (value.contains('antropolog')) return 'Antropología bíblica';
  if (value.contains('ética')) return 'Ética cristiana';
  if (value.contains('adoración') || value.contains('oración') ||
      value.contains('espiritualidad') || value.contains('vida cristiana')) return 'Vida cristiana y espiritualidad';
  if (value.contains('canon') || value.contains('escritura') ||
      value.contains('revelación') || value.contains('transmisión bíblica')) return 'Escritura, revelación y canon';
  if (value.contains('atributos') || value.contains('providencia') ||
      value.contains('teología propia') || value.contains('teología sistemática')) return 'Teología propia y atributos divinos';
  if (value.contains('apologética') || value.contains('errores doctrinales') ||
      value.contains('defensa') || value.contains('movimientos') ||
      value.contains('controversias') || value.contains('discernimiento') ||
      value.contains('polémica')) return 'Doctrina y apologética';
  // Debe evaluarse antes de la regla general «biblia».
  if (value.contains('teología bíblica')) return 'Teología bíblica';
  if (value.contains('biblia') || value.contains('personajes bíblicos')) return 'Biblia y estudio bíblico';
  return 'Doctrina y teología';
}

String _dictionarySortKey(String value) => value.toLowerCase().replaceAll(RegExp('[áàä]'), 'a').replaceAll(RegExp('[éèë]'), 'e').replaceAll(RegExp('[íìï]'), 'i').replaceAll(RegExp('[óòö]'), 'o').replaceAll(RegExp('[úùü]'), 'u').replaceAll('ñ', 'n~');

class DiccionarioTab extends StatefulWidget {
  const DiccionarioTab({super.key});

  @override
  State<DiccionarioTab> createState() => _DiccionarioTabState();
}

class _DiccionarioTabState extends State<DiccionarioTab> {
  String query = '';
  String category = 'Todas';
  List<DictionaryTerm> _terms = dictionaryTerms;

  @override
  void initState() {
    super.initState();
    _loadDictionary();
  }

  Future<void> _loadDictionary() async {
    try {
      final raw = await ContentUpdateService.loadText(
        'diccionario/terminos.json',
        fallbackAssetPath: 'assets/content/diccionario/terminos.json',
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entries = (decoded['terms'] as List<dynamic>)
          .map((entry) => DictionaryTerm.fromJson(
                Map<String, dynamic>.from(entry as Map),
              ))
          .toList(growable: false);
      if (entries.length < 600) throw const FormatException('Diccionario incompleto.');
      if (mounted) setState(() => _terms = entries);
    } catch (error) {
      debugPrint('Se conserva el diccionario integrado: $error');
    }
  }

  List<String> get categories {
    final values = _terms
        .map((term) => dictionaryCategoryFor(term.category))
        .toSet()
        .toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || dictionaryCategoryFor(term.category) == category;
      final searchableText = _dictionarySortKey([
        term.term,
        term.definition,
        term.references,
        term.context,
        baseDictionaryContexts[term.term] ?? '',
      ].join(' '));
      final matchesQuery = normalized.isEmpty || searchableText.contains(normalized);
      return matchesCategory && matchesQuery;
    }).toList()
      ..sort((a, b) => _dictionarySortKey(a.term).compareTo(_dictionarySortKey(b.term)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Diccionario teológico',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          normalized.isEmpty
              ? '${_terms.length} términos disponibles'
              : '${filtered.length} resultados de ${_terms.length} términos',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            hintText: 'Buscar término, concepto o referencia...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpiar búsqueda',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => query = ''),
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, index) {
              final item = categories[index];
              return ChoiceChip(
                label: Text(item),
                selected: category == item,
                onSelected: (_) => setState(() => category = item),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('No se encontraron términos.')),
          )
        else
          for (final term in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ExpansionTile(
                // Contraste explícito: los términos no dependen del color heredado del tema.
                title: Text(
                  term.term,
                  style: const TextStyle(
                    color: Color(0xFF14243A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  dictionaryCategoryFor(term.category),
                  style: const TextStyle(
                    color: Color(0xFF526174),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.definition, style: const TextStyle(color: Color(0xFF14243A), fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(color: Color(0xFF14243A), fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, style: const TextStyle(color: Color(0xFF14243A), fontSize: 14, height: 1.55)),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: '${term.definition}\n${term.context}\n${term.references}',
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

// Banco de evaluaciones separado para mantener este archivo principal modular.
class DefensaDoc {
  final String id;
  final String title;
  final String file;
  final String content;
  const DefensaDoc({required this.id, required this.title, required this.file, required this.content});
}

class DefensaRepository {
  static Future<List<DefensaDoc>>? _cached;
  static Future<List<DefensaDoc>> loadAll() => _cached ??= _loadAll();

  static Future<List<DefensaDoc>> _loadAll() async {
    final raw = await rootBundle.loadString('assets/defensa_doctrinal/indice.json');
    final entries = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    if (entries.length != 100) {
      throw StateError('Se esperaban 100 estudios de Defensa y se encontraron ${entries.length}.');
    }
    final docs = await Future.wait(entries.map((entry) async {
      final file = entry['file'] as String;
      final id = entry['id'] as String;
      final content = await ContentUpdateService.loadText(
        'defensa/$file',
        fallbackAssetPath: 'assets/defensa_doctrinal/$file',
      );
      final firstLine = content.split('\n').first.trim();
      final title = firstLine.replaceFirst(RegExp(r'^#\s*(?:Estudio\s+\d+[.:]?\s*|D-\d{3}[.:]?\s*)', caseSensitive: false), '').trim();
      return DefensaDoc(id: id, title: title.isEmpty ? file : title, file: file, content: content);
    }));
    docs.sort((a,b) => a.id.compareTo(b.id));
    return docs;
  }
}

class DefensaDoctrinalPage extends StatefulWidget {
  const DefensaDoctrinalPage({super.key});
  @override
  State<DefensaDoctrinalPage> createState() => _DefensaDoctrinalPageState();
}

class _DefensaDoctrinalPageState extends State<DefensaDoctrinalPage> {
  final _search = TextEditingController();
  late final Future<List<DefensaDoc>> _docs = DefensaRepository.loadAll();
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Defensa de la doctrina')),
    body: FutureBuilder<List<DefensaDoc>>(
      future: _docs,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Padding(
          padding: EdgeInsets.all(24), child: Text('No se pudieron cargar los estudios. Comprueba los recursos de la aplicación.')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final all = snapshot.data!;
        final q = _dictionarySortKey(_search.text.trim());
        final results = all.where((doc) => q.isEmpty ||
          _dictionarySortKey(doc.id).contains(q) ||
          _dictionarySortKey(doc.title).contains(q) ||
          _dictionarySortKey(doc.content).contains(q)).toList();
        return Column(children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16,16,16,12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(18)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.shield_outlined, color: Color(0xFFD5B46A), size: 32),
              SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('100 ESTUDIOS DE DEFENSA', style: TextStyle(color: Color(0xFFD5B46A), fontWeight: FontWeight.bold, letterSpacing: .7)),
                SizedBox(height: 6),
                Text('Investigación bíblica, histórica y respuesta doctrinal.', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ])),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16,0,16,10), child: TextField(
            controller: _search, onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: 'Buscar en los 100 estudios...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty ? null : IconButton(
                onPressed: () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
          )),
          Padding(padding: const EdgeInsets.fromLTRB(18,0,18,8), child: Align(
            alignment: Alignment.centerLeft, child: Text(results.length.toString() + ' de 100 estudios',
              style: const TextStyle(color: Color(0xFF526174), fontWeight: FontWeight.w600)))),
          Expanded(child: results.isEmpty
            ? const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No encontramos ese estudio. Prueba con otra palabra o número.',
                textAlign: TextAlign.center),
            ))
            : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16,0,16,20), itemCount: results.length,
              separatorBuilder: (_,__) => const SizedBox(height: 7),
              itemBuilder: (context,i) {
                final doc = results[i];
                return Card(child: ListTile(
                  leading: CircleAvatar(backgroundColor: const Color(0xFFE9DFC8),
                    foregroundColor: const Color(0xFF14243A),
                    child: Text(doc.id.substring(2))),
                  title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Estudio de Defensa de la doctrina'),
                  trailing: ValueListenableBuilder<Set<String>>(
                    valueListenable: SavedStudyStore.saved,
                    builder: (context,saved,_) {
                      final active = saved.contains(doc.id);
                      return IconButton(
                        tooltip: active ? 'Quitar de guardados' : 'Guardar estudio',
                        onPressed: () => SavedStudyStore.toggle(doc.id),
                        icon: Icon(active ? Icons.bookmark : Icons.bookmark_border,
                          color: active ? const Color(0xFF14243A) : Colors.black54));
                    }),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DefensaStudyDetailPage(doc: doc))),
                ));
              },
            )),
        ]);
      },
    ),
  );
}

class DefensaStudyDetailPage extends StatelessWidget {
  final DefensaDoc doc;
  const DefensaStudyDetailPage({super.key, required this.doc});

  List<Widget> _renderContent() {
    final lines = doc.content.split('\n');
    final widgets = <Widget>[];
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) { widgets.add(const SizedBox(height: 7)); continue; }
      if (line.startsWith('#')) {
        final heading = line.replaceFirst(RegExp(r'^#+\s*'), '').replaceAll('**','');
        widgets.add(Padding(padding: const EdgeInsets.only(top: 12,bottom: 5),
          child: Text(heading, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
            color: Color(0xFF14243A)))));
      } else {
        final paragraph = line.replaceAll('**','').replaceAll(RegExp(r'^[-*]\s+'), '• ');
        widgets.add(BibleReferenceText(text: paragraph, contextText: paragraph, style: const TextStyle(color: Color(0xFF263445), fontSize: 15, height: 1.6)));
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [ValueListenableBuilder<Set<String>>(
        valueListenable: SavedStudyStore.saved,
        builder: (context,saved,_) {
          final active = saved.contains(doc.id);
          return IconButton(tooltip: active ? 'Quitar de guardados' : 'Guardar estudio',
            onPressed: () => SavedStudyStore.toggle(doc.id),
            icon: Icon(active ? Icons.bookmark : Icons.bookmark_border,
              color: active ? const Color(0xFFD5B46A) : null));
        })]),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('DEFENSA DOCTRINAL · ESTUDIO ' + doc.id.substring(2),
            style: const TextStyle(color: Color(0xFFD5B46A), fontWeight: FontWeight.bold, letterSpacing: .6)),
          const SizedBox(height: 8),
          Text(doc.title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        ])),
      const SizedBox(height: 14),
      TtsReaderControls(text: doc.content),
      ..._renderContent(),
    ]),
  );
}

class CuestionariosTab extends StatefulWidget {
  const CuestionariosTab({super.key});

  @override
  State<CuestionariosTab> createState() => _CuestionariosTabState();
}

class _CuestionariosTabState extends State<CuestionariosTab> {
  List<QuizPack> _packs = quizPacks;

  @override
  void initState() {
    super.initState();
    _loadEvaluations();
  }

  Future<void> _loadEvaluations() async {
    final loaded = await Future.wait(quizPacks.map((fallback) async {
      final slug = quizContentSlug(fallback.title);
      try {
        final raw = await ContentUpdateService.loadText(
          'evaluaciones/$slug.json',
          fallbackAssetPath: 'assets/content/evaluaciones/$slug.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return fallback;
        final updated = QuizPack.fromJson(decoded);
        final unique = uniqueQuizQuestions(updated.questions);
        if (updated.title != fallback.title ||
            updated.questions.length != 20 ||
            unique.length != 20) {
          return fallback;
        }
        return updated;
      } catch (error) {
        debugPrint('Se conserva la evaluación ${fallback.title}: $error');
        return fallback;
      }
    }));
    if (mounted) setState(() => _packs = loaded);
  }

  QuizPack? selectedPack;
  int questionIndex = 0;
  int? selectedAnswer;
  int correctAnswers = 0;
  bool answered = false;
  bool showReview = false;
  List<int?> answerHistory = [];

  void _start(QuizPack pack) {
    // Segunda barrera en tiempo de ejecución: ninguna evaluación puede
    // presentar dos veces la misma pregunta, aunque el origen tenga duplicados.
    final questions = uniqueQuizQuestions(pack.questions);
    final safePack = QuizPack(
      title: pack.title,
      description: pack.description,
      questions: questions,
      difficulty: pack.difficulty,
      source: pack.source,
    );

    setState(() {
      selectedPack = safePack;
      questionIndex = 0;
      selectedAnswer = null;
      correctAnswers = 0;
      answered = false;
      showReview = false;
      answerHistory = List<int?>.filled(questions.length, null);
    });
  }

  void _choose(int index) {
    if (answered) return;
    setState(() {
      selectedAnswer = index;
      answered = true;
      answerHistory[questionIndex] = index;
      if (index == selectedPack!.questions[questionIndex].correctIndex) {
        correctAnswers++;
      }
    });
  }

  void _next() {
    if (questionIndex + 1 >= selectedPack!.questions.length) {
      setState(() {
        questionIndex = selectedPack!.questions.length;
      });
    } else {
      setState(() {
        questionIndex++;
        selectedAnswer = null;
        answered = false;
      });
    }
  }

  Widget _buildReviewCard(QuizPack pack, int index) {
    final question = pack.questions[index];
    final selected = answerHistory[index];
    final selectedText = selected == null
        ? 'Sin responder'
        : question.options[selected];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pregunta ${index + 1}: ${question.question}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Tu respuesta: $selectedText'),
            Text('Respuesta correcta: ${question.options[question.correctIndex]}'),
            const SizedBox(height: 8),
            BibleReferenceText(text: question.explanation, contextText: question.explanation),
            const SizedBox(height: 6),
            BibleReferenceText(
              text: 'Lee: ${question.references}',
              contextText: '${question.explanation}\n${question.references}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF14243A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pack = selectedPack;
    if (pack == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Evaluaciones bíblicas', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Selecciona una evaluación. Cada respuesta incluye explicación y referencias bíblicas.'),
          const SizedBox(height: 16),
          for (final item in _packs)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE9DFC8),
                  child: Icon(Icons.quiz, color: Color(0xFF14243A)),
                ),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(item.description + '\n' + item.questions.length.toString() + ' preguntas · ' + item.difficulty + '\n' + item.source),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _start(item),
              ),
            ),
        ],
      );
    }

    if (questionIndex >= pack.questions.length) {
      final percent = (correctAnswers / pack.questions.length * 100).round();
      return ListView(
        key: PageStorageKey<String>('quiz-result-${pack.title}'),
        primary: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          const SizedBox(height: 12),
          const Icon(Icons.emoji_events_outlined, size: 64, color: Color(0xFFD5B46A)),
          const SizedBox(height: 12),
          const Text(
            'Evaluación completada',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(pack.title, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(
            correctAnswers.toString() + ' de ' + pack.questions.length.toString() + ' respuestas correctas',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          Center(child: Text('Resultado: ' + percent.toString() + '%')),
          Center(
            child: TextButton(
              onPressed: () => setState(() => showReview = !showReview),
              child: Text(showReview ? 'Ocultar respuestas' : 'Ver respuestas'),
            ),
          ),
          if (showReview) ...[
            const SizedBox(height: 8),
            for (var index = 0; index < pack.questions.length; index++)
              _buildReviewCard(pack, index),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _start(pack),
            child: const Text('Repetir evaluación'),
          ),
          Center(
            child: TextButton(
              onPressed: () => setState(() => selectedPack = null),
              child: const Text('Volver a evaluaciones'),
            ),
          ),
        ],
      );
    }

    final question = pack.questions[questionIndex];
    final isCorrect = selectedAnswer == question.correctIndex;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(pack.title, style: const TextStyle(fontWeight: FontWeight.bold))),
            Text((questionIndex + 1).toString() + '/' + pack.questions.length.toString()),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: (questionIndex + 1) / pack.questions.length),
        const SizedBox(height: 20),
        Text('Pregunta ' + (questionIndex + 1).toString(), style: const TextStyle(color: Color(0xFF8A6B32), fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(question.question, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        for (var i = 0; i < question.options.length; i++)
          Card(
            color: answered && i == question.correctIndex
                ? const Color(0xFFE3F2E5)
                : answered && i == selectedAnswer && !isCorrect
                    ? const Color(0xFFFCE8E6)
                    : null,
            child: ListTile(
              leading: CircleAvatar(child: Text(String.fromCharCode(65 + i))),
              title: Text(question.options[i]),
              trailing: answered && i == question.correctIndex
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : answered && i == selectedAnswer
                      ? const Icon(Icons.cancel, color: Colors.red)
                      : null,
              onTap: answered ? null : () => _choose(i),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFEFE9DC),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isCorrect ? '¡Respuesta correcta!' : 'Respuesta incorrecta', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  BibleReferenceText(text: question.explanation, contextText: question.explanation),
                  const SizedBox(height: 8),
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: '${question.explanation}\n${question.references}', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _next,
            child: Text(questionIndex + 1 == pack.questions.length ? 'Ver resultado' : 'Siguiente pregunta'),
          ),
        ],
        TextButton(onPressed: () => setState(() => selectedPack = null), child: const Text('Salir de la evaluación')),
      ],
    );
  }
}

class GuardadosTab extends StatelessWidget {
  const GuardadosTab({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
    valueListenable: SavedStudyStore.saved,
    builder: (context, saved, _) {
      final mainItems = StudyCatalogStore.current
          .where((study) => saved.contains(study.number))
          .toList();
      final defenseIds = saved.where((id) => id.startsWith('D-')).toSet();

      if (saved.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.bookmark_border, size: 58, color: Color(0xFF14243A)),
              SizedBox(height: 14),
              Text('Todavía no tienes estudios guardados',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text('Abre cualquier estudio y pulsa el marcador para añadirlo aquí.',
                textAlign: TextAlign.center),
            ]),
          ),
        );
      }

      final defenseFuture = defenseIds.isEmpty
          ? Future<List<DefensaDoc>>.value(<DefensaDoc>[])
          : DefensaRepository.loadAll();

      return FutureBuilder<List<DefensaDoc>>(
        future: defenseFuture,
        builder: (context, snapshot) {
          final defenseItems = snapshot.data
                  ?.where((doc) => defenseIds.contains(doc.id))
                  .toList() ??
              <DefensaDoc>[];
          final loadingDefense = defenseIds.isNotEmpty &&
              !snapshot.hasData && !snapshot.hasError;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (mainItems.isNotEmpty) ...[
                const Text('ESTUDIOS BÍBLICOS',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14243A))),
                const SizedBox(height: 8),
                for (final study in mainItems)
                  Card(child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
                    title: Text(study.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(study.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => StudyDetailPage(study: study))),
                    trailing: IconButton(
                      tooltip: 'Quitar de guardados',
                      onPressed: () => SavedStudyStore.toggle(study.number),
                      icon: const Icon(Icons.bookmark_remove_outlined)),
                  )),
              ],
              if (defenseIds.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('DEFENSA DE LA DOCTRINA',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14243A))),
                const SizedBox(height: 8),
                if (loadingDefense)
                  const Padding(padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator())),
                if (snapshot.hasError)
                  const Padding(padding: EdgeInsets.all(12),
                    child: Text('No se pudieron cargar los estudios guardados de Defensa.')),
                for (final doc in defenseItems)
                  Card(child: ListTile(
                    leading: CircleAvatar(child: Text(doc.id.substring(2))),
                    title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: const Text('Estudio de Defensa de la doctrina'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => DefensaStudyDetailPage(doc: doc))),
                    trailing: IconButton(
                      tooltip: 'Quitar de guardados',
                      onPressed: () => SavedStudyStore.toggle(doc.id),
                      icon: const Icon(Icons.bookmark_remove_outlined)),
                  )),
              ],
              if (mainItems.isEmpty && defenseItems.isEmpty && !loadingDefense &&
                  !snapshot.hasError)
                const Padding(padding: EdgeInsets.all(20),
                  child: Text('No hay estudios disponibles en esta lista.')),
            ],
          );
        },
      );
    },
  );
}

class FeatureTile extends StatefulWidget {
  const FeatureTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<FeatureTile> createState() => _FeatureTileState();
}

class _FeatureTileState extends State<FeatureTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _pressed ? 0.985 : 1,
    duration: const Duration(milliseconds: 130),
    curve: Curves.easeOut,
    child: Card(
      clipBehavior: Clip.antiAlias,
      elevation: _pressed ? 1 : 2,
      child: InkWell(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE9DFC8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              widget.icon,
              color: const Color(0xFF14243A),
              size: 25,
            ),
          ),
          title: Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(widget.subtitle),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 15,
            color: Color(0xFF526174),
          ),
        ),
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
const SectionHeading(this.title, {super.key});

final String title;

@override
Widget build(BuildContext context) => Text(
title,
style: const TextStyle(
fontSize: 19,
fontWeight: FontWeight.bold,
),
);
}

class BrandArtwork extends StatefulWidget {
  const BrandArtwork({super.key});

  @override
  State<BrandArtwork> createState() => _BrandArtworkState();
}

class _BrandArtworkState extends State<BrandArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motionController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat(reverse: true);

  late final Future<Uint8List> _cover = ContentUpdateService.loadBytes(
    'perfil/la-sana-doctrina-portada.png',
    fallbackAssetPath: 'assets/content/perfil/la-sana-doctrina-portada.png',
  );

  late final Future<Uint8List> _profile = ContentUpdateService.loadBytes(
    'perfil/perfil-la-sana-doctrina.png',
    fallbackAssetPath: 'assets/content/perfil/perfil-la-sana-doctrina.png',
  );

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motionController,
    builder: (context, child) {
      final reduceMotion = MediaQuery.of(context).disableAnimations;
      final phase = reduceMotion ? 0.5 : _motionController.value;
      return Transform.translate(
        offset: Offset(0, (phase - 0.5) * 3),
        child: Transform.scale(
          scale: 1 + (phase - 0.5).abs() * 0.018,
          child: child,
        ),
      );
    },
    child: SizedBox(
      width: double.infinity,
      height: 176,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Uint8List>(
              future: _cover,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  );
                }
                return const ColoredBox(
                  color: Color(0xFF081629),
                  child: Center(
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: Color(0xFFD5B46A),
                      size: 48,
                    ),
                  ),
                );
              },
            ),
            Positioned(
              left: 12,
              bottom: 10,
              child: Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Color(0xFFD5B46A),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: FutureBuilder<Uint8List>(
                    future: _profile,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                        );
                      }
                      return const ColoredBox(
                        color: Color(0xFF14243A),
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: Color(0xFFD5B46A),
                          size: 36,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const Color _navy = Color(0xFF14243A);
  static const Color _gold = Color(0xFFD5B46A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandArtwork(),
                SizedBox(height: 14),
                Text(
                  'LA SANA DOCTRINA',
                  style: TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Conociendo más de Dios',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Una herramienta de formación bíblica para estudiar las Escrituras, consultar conceptos teológicos y examinar las enseñanzas a la luz de la Biblia.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const ListTile(
            leading: Icon(Icons.menu_book_outlined, color: _navy),
            title: Text('Contenido'),
            subtitle: Text(
              'Estudios bíblicos, defensa de la doctrina, diccionario teológico y evaluaciones.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.auto_stories_outlined, color: _navy),
            title: Text('Enfoque doctrinal'),
            subtitle: Text(
              'Formación bíblica centrada en la enseñanza de un solo Dios: Padre, Hijo y Espíritu Santo.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.person_outline, color: _navy),
            title: Text('Proyecto y desarrollo'),
            subtitle: Text('La Sana Doctrina · Darvis Polanco'),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism_outlined, color: _navy),
            title: const Text('Apoyar el proyecto'),
            subtitle: const Text('Contribuciones voluntarias mediante LAFISE o remesa.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DonationsPage()),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.4'),
          ),
          const SizedBox(height: 8),
          const AppUpdateTile(),
          const SizedBox(height: 10),
          if (contentUpdatesEnabled)
            const ContentUpdatesTile(
              startNumber: 2,
            ),
          const Divider(height: 28),
          Card(
            child: ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: _navy),
              title: const Text(
                'Política de privacidad',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Consulta qué información utiliza la aplicación y cómo se gestiona.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PrivacyPolicyPage(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Repositorio y canal de consultas:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SelectableText(
            'https://github.com/Darvispolanco/la-sana-doctrina',
            style: TextStyle(color: _navy),
          ),
        ],
      ),
    );
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const Color _navy = Color(0xFF14243A);

  Widget _section(String heading, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(height: 1.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Política de privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'LA SANA DOCTRINA',
            style: TextStyle(
              color: _navy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Última actualización: 6 de diciembre de 2026',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 18),
          _section(
            '1. Responsable y contacto',
            'Esta política corresponde a la aplicación La Sana Doctrina, un proyecto educativo de formación bíblica desarrollado por Darvis Polanco. Para consultas relacionadas con privacidad, puede utilizarse el canal de incidencias del repositorio público del proyecto: https://github.com/Darvispolanco/la-sana-doctrina/issues. Las consultas publicadas allí pueden ser visibles para otras personas; no incluya contraseñas ni información personal sensible.',
          ),
          _section(
            '2. Cuentas y registro',
            'La versión actual de La Sana Doctrina no ofrece creación de cuentas, inicio de sesión ni perfiles de usuario. La aplicación no solicita nombre, correo electrónico ni número telefónico para utilizar sus funciones principales.',
          ),
          _section(
            '3. Información guardada en el dispositivo',
            'La función Guardados almacena localmente identificadores de los estudios y documentos que el usuario marca como favoritos. Esta información se conserva en el almacenamiento privado de la aplicación mediante SharedPreferences y se utiliza para mostrar la lista de elementos guardados. El código de la aplicación no envía esa lista a un servidor. Los datos locales pueden eliminarse borrando los datos de la aplicación desde los ajustes de Android o desinstalándola.',
          ),
          _section(
            '4. Publicidad y contribuciones voluntarias',
            'La versión actual de La Sana Doctrina no integra publicidad, SDK publicitarios ni seguimiento publicitario. La sección «Apoyar el proyecto» ofrece un enlace externo a LAFISE Digital y un acceso a WhatsApp para coordinar contribuciones mediante remesa. La aplicación no procesa ni almacena pagos, credenciales, datos bancarios o códigos de retiro. Al abrir LAFISE o WhatsApp, el usuario pasa a servicios externos sujetos a sus propios términos y políticas. El número de WhatsApp de contacto se muestra públicamente en la aplicación; al pulsar el botón, WhatsApp recibe el mensaje que el usuario decida enviar. Las contribuciones son voluntarias y nunca son requisito para utilizar las funciones educativas.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de servicios externos para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. La aplicación no conserva información de pagos, donaciones ni códigos de retiro porque no procesa transacciones.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Las conexiones a servicios externos se realizan mediante HTTPS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. No incorpora formularios publicitarios ni herramientas de seguimiento de anuncios. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de GitHub: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los servicios y datos que utilice la aplicación.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
})
      .firstMatch(normalizedReference.trim());
  if (requested == null) return null;

  final requestedBook = normalizeBook(requested.group(1)!);
  final requestedChapter = int.parse(requested.group(2)!);
  final requestedStart = int.parse(requested.group(3)!);
  final requestedEnd = int.tryParse(requested.group(4) ?? '') ?? requestedStart;
  if (requestedStart > requestedEnd) return null;

  Map<String, dynamic>? best;
  var bestWidth = 1 << 30;
  for (final entry in commentaries.entries) {
    final candidate = entry.value;
    if (candidate is! Map<String, dynamic>) continue;
    final parsed = RegExp(r'^(.*?)\s+(\d{1,3}):(\d+)(?:-(\d+))?
List<String> expandChainedBibleReferences(
  String reference, {
  int? bookChapterCount,
}) {
  final parts = reference.split(';').map((part) => part.trim()).toList();
  if (parts.length == 1) return parts;
  final first =
      RegExp(r'^(.*?)\s+(\d{1,3}(?::|$).*)$').firstMatch(parts.first);
  if (first == null) {
    throw const FormatException(
      'La referencia encadenada no tiene un libro o capítulo inicial válido.',
    );
  }
  final book = first.group(1)!.trim();
  final initialLocation = first.group(2)!.trim();
  var currentChapter =
      int.tryParse(RegExp(r'^(\d{1,3}):').firstMatch(initialLocation)?.group(1) ?? '');
  final expanded = <String>[parts.first];
  for (final part in parts.skip(1)) {
    if (part.isEmpty) {
      throw const FormatException(
        'La referencia contiene un tramo vacío después del punto y coma.',
      );
    }
    if (!RegExp(r'^\d').hasMatch(part)) {
      expanded.add(part);
      continue;
    }
    if (part.contains(':')) {
      expanded.add('$book $part');
      currentChapter = int.tryParse(part.split(':').first);
      continue;
    }
    final chapterRange =
        RegExp(r'^(\d+)\s*[-–]\s*(\d+)$').firstMatch(part);
    if (chapterRange != null && currentChapter != null) {
      final firstChapter = int.parse(chapterRange.group(1)!);
      final lastChapter = int.parse(chapterRange.group(2)!);
      if (firstChapter > currentChapter &&
          bookChapterCount != null &&
          lastChapter <= bookChapterCount) {
        expanded.add('$book $part');
        currentChapter = lastChapter;
        continue;
      }
    }
    expanded.add(currentChapter == null
        ? '$book $part'
        : '$book $currentChapter:$part');
  }
  return expanded;
}
class BiblePassageDialog extends StatefulWidget {
  const BiblePassageDialog({
    super.key,
    required this.reference,
    required this.contextText,
  });

  final String reference;
  final String contextText;

  @override
  State<BiblePassageDialog> createState() => _BiblePassageDialogState();
}

class _BiblePassageDialogState extends State<BiblePassageDialog> {
  late final Future<Map<String, dynamic>> _offlineBible;

  @override
  void initState() {
    super.initState();
    _offlineBible = _loadBible();
  }

  Future<Map<String, dynamic>> _loadBible() async {
    final source = await ContentUpdateService.loadText(
      'biblia/rv1909.json',
      fallbackAssetPath: 'assets/bible/rv1909.json',
    );
    return jsonDecode(source) as Map<String, dynamic>;
  }

  String _normalizeBook(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll('ü', 'u')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  String _canonicalBookAlias(String value) {
    final key = _normalizeBook(value);
    const aliases = <String, String>{
      'gn': 'Génesis', 'gen': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico',
      'nm': 'Números', 'num': 'Números', 'dt': 'Deuteronomio', 'jos': 'Josué',
      'jue': 'Jueces', 'rt': 'Rut', '1 s': '1 Samuel', '2 s': '2 Samuel',
      '1 r': '1 Reyes', '2 r': '2 Reyes', '1 cr': '1 Crónicas', '2 cr': '2 Crónicas',
      'neh': 'Nehemías', 'est': 'Ester', 'sal': 'Salmos', 'pr': 'Proverbios',
      'prov': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares', 'is': 'Isaías',
      'jer': 'Jeremías', 'ez': 'Ezequiel', 'dn': 'Daniel', 'os': 'Oseas', 'jl': 'Joel',
      'am': 'Amós', 'abd': 'Abdías', 'jon': 'Jonás', 'mi': 'Miqueas', 'nah': 'Nahúm',
      'hab': 'Habacuc', 'sof': 'Sofonías', 'hag': 'Hageo', 'zac': 'Zacarías',
      'mal': 'Malaquías', 'mt': 'Mateo', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
      'hch': 'Hechos', 'ro': 'Romanos', '1 co': '1 Corintios', '2 co': '2 Corintios',
      'ga': 'Gálatas', 'gá': 'Gálatas', 'ef': 'Efesios', 'fil': 'Filipenses',
      'flp': 'Filipenses', 'col': 'Colosenses', '1 ts': '1 Tesalonicenses',
      '2 ts': '2 Tesalonicenses', '1 ti': '1 Timoteo', '2 ti': '2 Timoteo',
      'tit': 'Tito', 'flm': 'Filemón', 'he': 'Hebreos', 'stg': 'Santiago',
      '1 p': '1 Pedro', '2 p': '2 Pedro', '1 jn': '1 Juan', '2 jn': '2 Juan',
      '3 jn': '3 Juan', 'jud': 'Judas', 'ap': 'Apocalipsis',
    };
    return aliases[key] ?? value;
  }

  Future<String> _readOfflinePassage(String reference) async {
    final bible = await _offlineBible;
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final firstReference =
        RegExp(r'^(.*?)\s+(\d{1,3}(?::|$).*)$').firstMatch(reference.trim());
    int? bookChapterCount;
    if (firstReference != null) {
      final canonical = _normalizeBook(
        _canonicalBookAlias(firstReference.group(1)!.trim()),
      );
      for (final book in books) {
        if (_normalizeBook(book['name'] as String) == canonical) {
          bookChapterCount = (book['chapters'] as List<dynamic>).length;
          break;
        }
      }
    }
    final List<String> expanded;
    try {
      expanded = expandChainedBibleReferences(
        reference,
        bookChapterCount: bookChapterCount,
      );
    } on FormatException catch (error) {
      return error.message;
    }
    if (expanded.length > 1) {
      final passages = <String>[];
      for (final item in expanded) {
        final passage = await _readOfflinePassage(item);
        if (passage.startsWith('No se pudo ') ||
            passage.startsWith('No se encontró ') ||
            passage.startsWith('El rango ') ||
            passage.startsWith('La referencia ') ||
            passage.startsWith('La selección ')) {
          return passage;
        }
        passages.add(passage);
      }
      return passages.join('\n\n──────────\n\n');
    }

    final normalized = _normalizeBook(reference);
    Map<String, dynamic>? selectedBook;
    String? passagePart;
    final aliases = <String, String>{
      'salmo': 'Salmos',
      'salmos': 'Salmos',
      'cantar de los cantares': 'Cantares',
      'cantares': 'Cantares',
      ...<String, String>{
        'gn': 'Génesis', 'gen': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico',
        'nm': 'Números', 'num': 'Números', 'dt': 'Deuteronomio', 'jos': 'Josué',
        'jue': 'Jueces', 'rt': 'Rut', '1 s': '1 Samuel', '2 s': '2 Samuel',
        '1 r': '1 Reyes', '2 r': '2 Reyes', '1 cr': '1 Crónicas', '2 cr': '2 Crónicas',
        'neh': 'Nehemías', 'est': 'Ester', 'sal': 'Salmos', 'pr': 'Proverbios',
        'prov': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares', 'is': 'Isaías',
        'jer': 'Jeremías', 'ez': 'Ezequiel', 'dn': 'Daniel', 'os': 'Oseas', 'jl': 'Joel',
        'am': 'Amós', 'abd': 'Abdías', 'jon': 'Jonás', 'mi': 'Miqueas', 'nah': 'Nahúm',
        'hab': 'Habacuc', 'sof': 'Sofonías', 'hag': 'Hageo', 'zac': 'Zacarías',
        'mal': 'Malaquías', 'mt': 'Mateo', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
        'hch': 'Hechos', 'ro': 'Romanos', '1 co': '1 Corintios', '2 co': '2 Corintios',
        'ga': 'Gálatas', 'gá': 'Gálatas', 'ef': 'Efesios', 'fil': 'Filipenses',
        'flp': 'Filipenses', 'col': 'Colosenses', '1 ts': '1 Tesalonicenses',
        '2 ts': '2 Tesalonicenses', '1 ti': '1 Timoteo', '2 ti': '2 Timoteo',
        'tit': 'Tito', 'flm': 'Filemón', 'he': 'Hebreos', 'stg': 'Santiago',
        '1 p': '1 Pedro', '2 p': '2 Pedro', '1 jn': '1 Juan', '2 jn': '2 Juan',
        '3 jn': '3 Juan', 'jud': 'Judas', 'ap': 'Apocalipsis',
      },
    };

    for (final book in books) {
      final name = book['name'] as String;
      if (normalized.startsWith(_normalizeBook(name) + ' ')) {
        if (selectedBook == null ||
            name.length > (selectedBook['name'] as String).length) {
          selectedBook = book;
          passagePart = reference.substring(name.length).trim();
        }
      }
    }

    if (selectedBook == null) {
      final separator = reference.lastIndexOf(' ');
      final rawBook = separator < 0 ? reference : reference.substring(0, separator);
      final canonical = _canonicalBookAlias(rawBook);
      if (canonical != rawBook) {
        selectedBook = books.firstWhere((book) => _normalizeBook(book['name'] as String) == _normalizeBook(canonical));
        passagePart = reference.substring(separator + 1).trim();
      }
    }

    if (selectedBook == null) {
      for (final entry in aliases.entries) {
        if (normalized.startsWith(entry.key + ' ')) {
          selectedBook = books.firstWhere((book) => book['name'] == entry.value);
          passagePart = reference.substring(entry.key.length).trim();
          break;
        }
      }
    }

    if (selectedBook == null || passagePart == null) {
      return 'No se pudo identificar el libro de esta referencia.';
    }
    passagePart = normalizeRv1909Location(
      selectedBook['name'] as String,
      passagePart,
    );

    final chapters =
        (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? findChapter(int number) {
      for (final item in chapters) {
        if (item['number'] == number) return item;
      }
      return null;
    }
    final selectedByChapter = <int, Set<int>>{};
    final location = RegExp(r'^(\d{1,3}):(.+)$').firstMatch(passagePart);
    if (location != null) {
      final firstChapter = int.parse(location.group(1)!);
      final detail = location.group(2)!.replaceAll('–', '-').trim();
      final cross = RegExp(r'^(\d+)\s*-\s*(?:(\d+):)?(\d+)$').firstMatch(detail);
      if (cross != null) {
        final firstVerse = int.parse(cross.group(1)!);
        final lastChapter = int.tryParse(cross.group(2) ?? '') ?? firstChapter;
        final lastVerse = int.parse(cross.group(3)!);
        if (lastChapter < firstChapter || lastChapter - firstChapter > 10 ||
            (lastChapter == firstChapter && lastVerse < firstVerse)) {
          return 'El rango de capítulos o versículos no es válido.';
        }
        for (var n = firstChapter; n <= lastChapter; n++) {
          final chapter = findChapter(n);
          if (chapter == null) return 'No se encontró el capítulo $n en la RV1909.';
          final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
          final from = n == firstChapter ? firstVerse : 1;
          final to = n == lastChapter ? lastVerse :
              verses.map((v) => (v['endNumber'] as int?) ?? (v['number'] as int)).fold<int>(0, (x, y) => x > y ? x : y);
          selectedByChapter[n] = {for (var v = from; v <= to; v++) v};
        }
      } else {
        if (findChapter(firstChapter) == null) return 'No se encontró el capítulo $firstChapter en la RV1909.';
        final wanted = <int>{};
        var invalid = false;
        for (final part in detail.split(',')) {
          final range = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
          if (range == null) { invalid = true; continue; }
          final from = int.parse(range.group(1)!);
          final to = int.tryParse(range.group(2) ?? '') ?? from;
          if (to < from || to - from > 100) { invalid = true; continue; }
          for (var v = from; v <= to; v++) { wanted.add(v); }
        }
        if (invalid || wanted.isEmpty) return 'La referencia contiene un tramo de versículos no válido.';
        selectedByChapter[firstChapter] = wanted;
      }
    } else {
      final range = RegExp(r'^(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?$').firstMatch(passagePart);
      if (range == null) return 'La referencia no tiene un formato válido.';
      final from = int.parse(range.group(1)!);
      final to = int.tryParse(range.group(2) ?? '') ?? from;
      if (to < from || to - from > 10) return 'El rango de capítulos no es válido.';
      if (chapters.length == 1) {
        final chapter = findChapter(1);
        if (chapter == null) return 'No se encontró el capítulo del libro en la RV1909.';
        final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
        final maxVerse = verses.map((v) => v['number'] as int).fold<int>(0, (x, y) => x > y ? x : y);
        if (to > maxVerse) return 'La referencia contiene versículos inexistentes.';
        selectedByChapter[1] = {for (var v = from; v <= to; v++) v};
      } else {
        for (var n = from; n <= to; n++) {
          final chapter = findChapter(n);
          if (chapter == null) return 'No se encontró el capítulo $n en la RV1909.';
          final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
          selectedByChapter[n] = verses.map((v) => v['number'] as int).toSet();
        }
      }
    }
    final output = <String>[];
    for (final entry in selectedByChapter.entries) {
      final chapter = findChapter(entry.key);
      if (chapter == null) return 'No se encontró el capítulo ' + entry.key.toString() + ' en la RV1909.';
      final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
      final selected = verses.where((v) {
        final first = v['number'] as int;
        final last = (v['endNumber'] as int?) ?? first;
        return entry.value.any((number) => number >= first && number <= last);
      }).toList();
      final covered = <int>{};
      for (final verse in selected) {
        final first = verse['number'] as int;
        final last = (verse['endNumber'] as int?) ?? first;
        for (var number = first; number <= last; number++) {
          if (entry.value.contains(number)) covered.add(number);
        }
      }
      if (selected.isEmpty || covered.length != entry.value.length) {
        return 'La referencia contiene versículos inexistentes o incompletos en la RV1909.';
      }
      if (selectedByChapter.length > 1 || (location == null && chapters.length > 1)) {
        output.add('Capítulo ' + entry.key.toString());
      }
      output.add(selected.map((v) => v['text'] as String).join('\n\n'));
    }
    if (output.isEmpty) return 'No se encontró el pasaje solicitado en la RV1909.';
    return output.join('\n\n');
  }

  Future<String> _readContextualPassage(String reference) async {
    final bible = await _offlineBible;
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final match = RegExp(r'^(.*?)\s+(\d{1,3}):(.+)$').firstMatch(reference.trim());
    if (match == null) throw FormatException('Referencia no válida: $reference');
    final rawBook = _normalizeBook(_canonicalBookAlias(match.group(1)!));
    final mappedLocation = normalizeRv1909Location(
      _canonicalBookAlias(match.group(1)!),
      '${match.group(2)}:${match.group(3)}',
    );
    final mappedMatch =
        RegExp(r'^(\d{1,3}):(.+)$').firstMatch(mappedLocation)!;
    final chapterNo = int.parse(mappedMatch.group(1)!);
    Map<String, dynamic>? selectedBook;
    for (final book in books) {
      final name = _normalizeBook(book['name'] as String);
      if (rawBook == name ||
          (rawBook == 'salmo' && name == 'salmos') ||
          (rawBook == 'cantar de los cantares' && name == 'cantares')) {
        selectedBook = book;
        break;
      }
    }
    if (selectedBook == null) throw FormatException('No se identificó el libro: ${match.group(1)}');
    final chapters = (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? chapter;
    for (final item in chapters) {
      if (item['number'] == chapterNo) chapter = item;
    }
    if (chapter == null) throw FormatException('No se encontró el capítulo $chapterNo.');
    final wanted = <int>{};
    for (final part in mappedMatch.group(2)!.replaceAll('–', '-').split(',')) {
      final range = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
      if (range == null) throw FormatException('Tramo de versículos no válido: $part');
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last < first || last - first > 100) throw FormatException('Rango de versículos no válido.');
      for (var n = first; n <= last; n++) { wanted.add(n); }
    }
    final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected = verses.where((v) {
      final first = v['number'] as int;
      final last = (v['endNumber'] as int?) ?? first;
      return wanted.any((number) => number >= first && number <= last);
    }).toList();
    final covered = <int>{};
    for (final verse in selected) {
      final first = verse['number'] as int;
      final last = (verse['endNumber'] as int?) ?? first;
      for (var number = first; number <= last; number++) {
        if (wanted.contains(number)) covered.add(number);
      }
    }
    if (selected.isEmpty || covered.length != wanted.length) {
      throw FormatException('La referencia contiene versículos inexistentes o incompletos en la RV1909.');
    }
    final normalizedReference = _normalizeBook(reference)
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('–', '-')
        .trim();
    Map<String, dynamic>? curatedCommentary;
    try {
      final commentarySource = await ContentUpdateService.loadTextLatest(
        'exegesis/passage_commentaries.json',
        fallbackAssetPath: 'assets/exegesis/passage_commentaries.json',
      );
      final corpus = jsonDecode(commentarySource) as Map<String, dynamic>;
      final commentaries = corpus['commentaries'] as Map<String, dynamic>;
      for (final segment in const <String>[
        'branch_unique_merged_01.json',
        'branch_unique_merged_02.json',
        'supplemental_commentaries.json',
      ]) {
        final path = 'exegesis/$segment';
        try {
          final segmentSource = await ContentUpdateService.loadTextLatest(
            path,
            fallbackAssetPath: 'assets/$path',
          );
          final payload = jsonDecode(segmentSource) as Map<String, dynamic>;
          final additions =
              payload['commentaries'] as Map<String, dynamic>? ?? {};
          commentaries.addAll(additions);
        } catch (error) {
          debugPrint('No se pudo cargar el segmento exegético $segment: $error');
        }
      }
      final value = commentaries[normalizedReference];
      if (value is Map<String, dynamic>) curatedCommentary = value;
    } catch (error) {
      debugPrint('No se pudo cargar el corpus exegético: $error');
    }
    final firstNo = wanted.reduce((a, b) => a < b ? a : b);
    final lastNo = wanted.reduce((a, b) => a > b ? a : b);
    final before = verses.where((v) {
      final end = (v['endNumber'] as int?) ?? (v['number'] as int);
      return end < firstNo && end >= firstNo - 3;
    }).toList();
    final after = verses.where((v) =>
        (v['number'] as int) > lastNo &&
        (v['number'] as int) <= lastNo + 3).toList();
    String serialize(List<Map<String, dynamic>> items) => items.map((v) {
      final first = v['number'] as int;
      final end = (v['endNumber'] as int?) ?? first;
      final label = end > first ? '$first-$end' : '$first';
      return '$label: ${v['text']}';
    }).join('\n');
    return jsonEncode({'book': selectedBook['name'], 'chapter': chapterNo,
      'before': serialize(before), 'selected': serialize(selected), 'after': serialize(after),
      'commentary': curatedCommentary});
  }


  Widget _buildExegesisContent(String contextualData) {
    final data = jsonDecode(contextualData) as Map<String, dynamic>;
    final curated = data['commentary'];
    if (curated is! Map<String, dynamic>) {
      return SelectableText(
        _appliedContext(contextualData),
        style: const TextStyle(color: Color(0xFF263445), fontSize: 13, height: 1.6),
      );
    }

    final sections = curated['sections'] as List<dynamic>? ?? [];
    final related = curated['biblicalReferences'] as List<dynamic>? ?? [];
    final bibliography = curated['bibliography'] as List<dynamic>? ?? [];
    final title = curated['title']?.toString() ?? widget.reference;
    final genre = curated['genre']?.toString() ?? 'Comentario bíblico';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFECE6D8),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD9CBAE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'COMENTARIO EXEGÉTICO DOCUMENTADO',
                style: TextStyle(
                  color: Color(0xFF806126),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .65,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${curated['scope'] ?? widget.reference} · $genre',
                style: const TextStyle(
                  color: Color(0xFF526174),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final rawSection in sections)
          if (rawSection is List && rawSection.length >= 2)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFEFB),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFE3D9C5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rawSection[0].toString(),
                    style: const TextStyle(
                      color: Color(0xFF14243A),
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  SelectableText(
                    rawSection[1].toString(),
                    style: const TextStyle(
                      color: Color(0xFF344255),
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 5),
          const Text(
            'PASAJES BÍBLICOS RELACIONADOS',
            style: TextStyle(
              color: Color(0xFF14243A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            related.join(' · '),
            style: const TextStyle(color: Color(0xFF526174), fontSize: 12, height: 1.5),
          ),
        ],
        if (bibliography.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFE3D9C5)),
          const Text(
            'BIBLIOGRAFÍA DE CONSULTA',
            style: TextStyle(
              color: Color(0xFF14243A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in bibliography)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: SelectableText(
                '• ${item.toString()}',
                style: const TextStyle(color: Color(0xFF526174), fontSize: 11, height: 1.45),
              ),
            ),
        ],
      ],
    );
  }

  String _appliedContext(String contextualData) {
    final data = jsonDecode(contextualData) as Map<String, dynamic>;
    final book = data['book'] as String;
    final chapter = data['chapter'];
    final before = (data['before'] as String).trim();
    final selected = (data['selected'] as String).trim();
    final after = (data['after'] as String).trim();
    final curated = data['commentary'];
    if (curated is Map<String, dynamic>) {
      final sections = curated['sections'] as List<dynamic>;
      final output = StringBuffer()
        ..writeln('EXÉGESIS ESPECIALIZADA · COMENTARIO DOCUMENTADO')
        ..writeln(curated['title'] ?? widget.reference)
        ..writeln('Pasaje: ${curated['scope'] ?? widget.reference}')
        ..writeln('Género: ${curated['genre'] ?? 'No especificado'}')
        ..writeln();
      for (var index = 0; index < sections.length; index++) {
        final section = sections[index] as List<dynamic>;
        if (section.length < 2) continue;
        output
          ..writeln('${index + 1}. ${section[0]}')
          ..writeln()
          ..writeln(section[1])
          ..writeln();
      }
      final biblicalReferences = curated['biblicalReferences'] as List<dynamic>? ?? [];
      final bibliography = curated['bibliography'] as List<dynamic>? ?? [];
      if (biblicalReferences.isNotEmpty) {
        output
          ..writeln('PASAJES RELACIONADOS')
          ..writeln(biblicalReferences.join(' · '))
          ..writeln();
      }
      if (bibliography.isNotEmpty) {
        output
          ..writeln('BIBLIOGRAFÍA DE CONSULTA')
          ..writeln(bibliography.map((item) => '• $item').join('\n'));
      }
      return output.toString().trim();
    }

    final sourceContext = widget.contextText.trim();
    String plainText(String value) => value
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^\d+:\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .join(' ');
    final previousText = plainText(before);
    final selectedText = plainText(selected);
    final followingText = plainText(after);
    final output = StringBuffer()
      ..writeln('ANÁLISIS EXEGÉTICO Y CONTEXTUAL')
      ..writeln()
      ..writeln('Referencia examinada: ${widget.reference}')
      ..writeln('Ubicación: ${book}, capítulo ${chapter}')
      ..writeln('Texto bíblico consultado: Reina-Valera 1909')
      ..writeln()
      ..writeln('1. DELIMITACIÓN DEL PASAJE')
      ..writeln('La unidad examinada corresponde a la referencia seleccionada. La delimitación debe respetar sus conexiones sintácticas y argumentales; no se debe separar una frase de la oración, párrafo o discurso al que pertenece.')
      ..writeln()
      ..writeln('TEXTO DE LA UNIDAD')
      ..writeln(selectedText);
    if (previousText.isNotEmpty) {
      output
        ..writeln()
        ..writeln('2. CONTEXTO LITERARIO ANTERIOR')
        ..writeln('Los versículos precedentes aportan el punto de partida del argumento. Deben leerse como parte de la misma unidad cuando exista continuidad temática o gramatical.')
        ..writeln(previousText);
    }
    if (followingText.isNotEmpty) {
      output
        ..writeln()
        ..writeln('3. CONTEXTO LITERARIO POSTERIOR')
        ..writeln('Los versículos siguientes permiten comprobar cómo continúa, se desarrolla o concluye la idea. Este contexto evita convertir una expresión aislada en una afirmación distinta de la intención del pasaje.')
        ..writeln(followingText);
    }
    if (sourceContext.isNotEmpty) {
      output
        ..writeln()
        ..writeln('4. RELACIÓN CON EL ARGUMENTO DEL ESTUDIO')
        ..writeln('El párrafo desde el que se abrió la referencia muestra la afirmación doctrinal para la que se cita el texto. Esa afirmación debe comprobarse con el sentido propio del pasaje, sin hacer que la cita diga más de lo que su contexto permite.')
        ..writeln(sourceContext);
    }
    output
      ..writeln()
      ..writeln('5. OBSERVACIÓN TEXTUAL')
      ..writeln('La lectura debe identificar quién habla, a quién se dirige, qué afirma o pregunta, qué acción describe y qué conectores relacionan las ideas. Las palabras repetidas, contrastes, mandatos, razones y conclusiones deben observarse dentro de la unidad completa.')
      ..writeln()
      ..writeln('6. MARCO DEL CAPÍTULO Y DEL LIBRO')
      ..writeln('El pasaje pertenece a un capítulo y a una obra con un desarrollo propio. Su interpretación requiere revisar el propósito de esa sección, el género literario y la situación comunicativa que el mismo libro permite establecer. Los datos históricos no documentados no se presentan como hechos.')
      ..writeln()
      ..writeln('7. SÍNTESIS EXEGÉTICA')
      ..writeln('La conclusión debe surgir primero del texto y de su contexto inmediato. Después puede relacionarse con la enseñanza general de la Escritura. Una doctrina no debe establecerse a partir de una frase separada ni atribuir al autor una intención que el pasaje no demuestra.')
      ..writeln()
      ..writeln('8. ALCANCE DOCTRINAL Y APLICACIÓN')
      ..writeln('La aplicación doctrinal debe distinguir entre lo que el pasaje afirma directamente, lo que se deduce necesariamente de su argumento y lo que requiere confirmación mediante otros textos. Las referencias paralelas deben estudiarse en su propio contexto antes de armonizarlas.')
      ..writeln()
      ..writeln('9. CONTROL DE INTERPRETACIÓN')
      ..writeln('Esta guía se construye con el texto RV1909 y el contexto inmediato disponible. No inventa autoría, fecha, destinatarios, trasfondo histórico ni definiciones del hebreo o del griego. Cuando exista un comentario editorial documentado para esta referencia, se mostrará en lugar de esta guía general.');
    return output.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    const ink = Color(0xFF263445);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      title: Row(
        children: [
          const Icon(Icons.menu_book_rounded, color: Color(0xFF14243A)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.reference,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: height * 0.74,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: height * 0.22,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE3D9C5)),
                ),
                child: FutureBuilder<String>(
                  future: _readOfflinePassage(widget.reference),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'No se pudo abrir la Biblia sin conexión. Comprueba que el APK incluya los recursos bíblicos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: ink),
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      child: SelectableText(
                        snapshot.data ?? 'Pasaje no disponible.',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F0),
                  border: Border.all(color: const Color(0xFFE3D9C5)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ANÁLISIS EXEGÉTICO Y CONTEXTUAL',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .25,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Los comentarios documentados desarrollan el pasaje en su contexto literario, histórico y doctrinal. Si aún no existe una entrada especializada, se ofrece una guía contextual general basada en el texto y el contexto inmediato, sin atribuir datos históricos o lingüísticos no documentados.',
                        style: TextStyle(
                          color: Color(0xFF526174),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (widget.contextText.trim().isNotEmpty &&
                          !widget.reference.contains(';') &&
                          RegExp(r'^.+\s+\d{1,3}:\d{1,3}(?:\s*[-–]\s*\d{1,3})?(?:,\s*\d{1,3}(?:\s*[-–]\s*\d{1,3})?)*$')
                              .hasMatch(widget.reference.trim())) ...[
                        FutureBuilder<String>(
                          future: _readContextualPassage(widget.reference),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState != ConnectionState.done) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            if (snapshot.hasError) {
                              return const Text(
                                'No se pudo completar el análisis contextual de esta cita.',
                                style: TextStyle(color: ink, fontSize: 13, height: 1.5),
                              );
                            }
                            return _buildExegesisContent(
                              snapshot.data ?? 'Pasaje no disponible.',
                            );
                          },
                        ),
                      ] else
                        Text(
                          widget.reference.contains(';')
                              ? 'Esta cita reúne varios pasajes. Se muestran todos los textos solicitados, pero el análisis contextual debe consultarse por separado para cada pasaje.'
                              : 'Para este formato de referencia no se atribuye un comentario contextual automático. Se muestra el texto bíblico de la RV1909 sin mezclarlo con el análisis de otra cita.',
                          style: const TextStyle(color: ink, fontSize: 13, height: 1.5),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  unawaited(ShorebirdPatchService.checkAndDownload());
  runApp(const SanaDoctrinaApp());

  try {
    await SavedStudyStore.load();
  } catch (error, stackTrace) {
    debugPrint('No se pudieron recuperar los estudios guardados: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

class SanaDoctrinaApp extends StatelessWidget {
const SanaDoctrinaApp({super.key});

@override
Widget build(BuildContext context) {
const navy = Color(0xFF14243A);
const gold = Color(0xFFD5B46A);

return MaterialApp(
debugShowCheckedModeBanner: false,
title: 'La Sana Doctrina',
theme: ThemeData(
useMaterial3: true,
colorScheme: ColorScheme.fromSeed(
seedColor: navy,
primary: navy,
secondary: gold,
surface: const Color(0xFFF7F5F0),
),
scaffoldBackgroundColor: const Color(0xFFF7F5F0),
textTheme: ThemeData.light().textTheme.apply(
  bodyColor: const Color(0xFF263445),
  displayColor: navy,
),
appBarTheme: const AppBarTheme(
backgroundColor: navy,
foregroundColor: Colors.white,
centerTitle: false,
),
),
home: const HomeScreen(),
);
}
}

class HomeScreen extends StatefulWidget {
const HomeScreen({super.key});

@override
State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
int selectedIndex = 0;

List<Widget> get pages => <Widget>[
  _animatedPage(0, InicioTab(onNavigate: (i) { if (mounted) setState(() => selectedIndex = i); })),
  _animatedPage(1, const EstudiosTab()),
  _animatedPage(2, const DiccionarioTab()),
  _animatedPage(3, const CuestionariosTab()),
  _animatedPage(4, const GuardadosTab()),
];

Widget _animatedPage(int index, Widget child) => IgnorePointer(
  ignoring: selectedIndex != index,
  child: AnimatedOpacity(
    opacity: selectedIndex == index ? 1 : 0,
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOut,
    child: AnimatedSlide(
      offset: selectedIndex == index ? Offset.zero : const Offset(0.018, 0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: child,
    ),
  ),
);

static const titles = [
'La Sana Doctrina',
'Estudios bíblicos',
'Diccionario teológico',
'Cuestionarios',
'Mis guardados',
];

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: Text(
titles[selectedIndex],
style: const TextStyle(fontWeight: FontWeight.w700),
),
actions: [
IconButton(
tooltip: 'Apoyar el proyecto',
icon: const Icon(Icons.volunteer_activism_outlined),
onPressed: () => Navigator.push(
context,
MaterialPageRoute(builder: (_) => const DonationsPage()),
),
),
IconButton(
tooltip: 'Acerca de y privacidad',
icon: const Icon(Icons.info_outline),
onPressed: () => Navigator.push(
context,
MaterialPageRoute(builder: (_) => const AboutPage()),
),
),
],
),
body: IndexedStack(index: selectedIndex, children: pages),
bottomNavigationBar: NavigationBar(
selectedIndex: selectedIndex,
onDestinationSelected: (value) =>
setState(() => selectedIndex = value),
destinations: const [
NavigationDestination(
icon: Icon(Icons.home_outlined),
selectedIcon: Icon(Icons.home),
label: 'Inicio',
),
NavigationDestination(
icon: Icon(Icons.menu_book_outlined),
selectedIcon: Icon(Icons.menu_book),
label: 'Estudios',
),
NavigationDestination(
icon: Icon(Icons.auto_stories_outlined),
selectedIcon: Icon(Icons.auto_stories),
label: 'Diccionario',
),
NavigationDestination(
icon: Icon(Icons.quiz_outlined),
selectedIcon: Icon(Icons.quiz),
label: 'Pruebas',
),
NavigationDestination(
icon: Icon(Icons.bookmark_border),
selectedIcon: Icon(Icons.bookmark),
label: 'Guardados',
),
],
),
);
}
}

class InicioTab extends StatelessWidget {
  const InicioTab({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.965, end: 1),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) => Opacity(
          opacity: ((scale - 0.965) / 0.035).clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14243A), Color(0xFF243F5D)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2414243A),
                blurRadius: 22,
                offset: Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              BrandArtwork(),
              SizedBox(height: 18),
              Text(
                'CONOCIENDO MÁS DE DIOS',
                style: TextStyle(
                  color: Color(0xFFD5B46A),
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Crecer en la verdad de las Escrituras.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 14),
              Text(
                '“Pero tú habla lo que está de acuerdo con la sana doctrina”.',
                style: TextStyle(
                  color: Colors.white70,
                  height: 1.45,
                  fontStyle: FontStyle.italic,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Tito 2:1',
                style: TextStyle(
                  color: Color(0xFFD5B46A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 26),
      const SectionHeading('Explora la aplicación'),
      const SizedBox(height: 8),
      FeatureTile(
        icon: Icons.menu_book_rounded,
        title: 'Estudios bíblicos',
        subtitle: 'Explora los 150 estudios y profundiza en cada tema.',
        onTap: () => onNavigate(1),
      ),
      FeatureTile(
        icon: Icons.shield_outlined,
        title: 'Defensa de la doctrina',
        subtitle: 'Consulta los 100 estudios de defensa bíblica e histórica.',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DefensaDoctrinalPage()),
        ),
      ),
      FeatureTile(
        icon: Icons.search_rounded,
        title: 'Diccionario teológico',
        subtitle: 'Busca conceptos y términos de la sana doctrina.',
        onTap: () => onNavigate(2),
      ),
      FeatureTile(
        icon: Icons.quiz_rounded,
        title: 'Evaluaciones bíblicas',
        subtitle: 'Comprueba lo aprendido con preguntas explicadas.',
        onTap: () => onNavigate(3),
      ),
      FeatureTile(
        icon: Icons.bookmark_rounded,
        title: 'Mis guardados',
        subtitle: 'Vuelve rápidamente a tus estudios favoritos.',
        onTap: () => onNavigate(4),
      ),
      FeatureTile(
        icon: Icons.volunteer_activism_outlined,
        title: 'Apoyar el proyecto',
        subtitle: 'Contribuciones voluntarias mediante LAFISE o remesa.',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DonationsPage()),
        ),
      ),
      const SizedBox(height: 12),
      const SizedBox(height: 14),
      const Text(
        'Contenido de estudio fundamentado en las Escrituras.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.black54, fontSize: 12),
      ),
    ],
  );
}
class StudyCatalogStore {
  static List<Study> current = List<Study>.of(studyCatalog);

  static Future<List<Study>> loadUpdated() async {
    final loaded = await Future.wait(studyCatalog.map((fallback) async {
      try {
        final raw = await ContentUpdateService.loadText(
          'estudios/${fallback.number}.json',
          fallbackAssetPath: 'assets/content/estudios/${fallback.number}.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return fallback;
        final updated = Study.fromJson(decoded);
        return updated.number == fallback.number &&
                updated.title.trim().isNotEmpty &&
                updated.sections.isNotEmpty
            ? updated
            : fallback;
      } catch (error) {
        debugPrint('Se conserva el estudio ${fallback.number}: $error');
        return fallback;
      }
    }));
    current = loaded;
    return loaded;
  }
}

class EstudiosTab extends StatefulWidget {
const EstudiosTab({super.key});

static const studies = studyCatalog;
@override
State<EstudiosTab> createState() => _EstudiosTabState();
}

class _EstudiosTabState extends State<EstudiosTab> {
  String query = '';
  List<Study> _studies = StudyCatalogStore.current;

  @override
  void initState() {
    super.initState();
    _loadStudies();
  }

  Future<void> _loadStudies() async {
    final updated = await StudyCatalogStore.loadUpdated();
    if (mounted) setState(() => _studies = updated);
  }

  @override
  Widget build(BuildContext context) {
final normalizedQuery = _dictionarySortKey(query.trim());
final filteredStudies = _studies.where((study) {
  final searchableText = _dictionarySortKey([
    study.number,
    study.title,
    study.subtitle,
    study.introduction,
    study.conclusion,
    ...study.sections.expand((section) => [
      section.title,
      section.content,
      section.references,
    ]),
  ].join(' '));
  return normalizedQuery.isEmpty || searchableText.contains(normalizedQuery);
}).toList();

return ListView(
padding: const EdgeInsets.all(16),
children: [
const Text(
'Biblioteca de formación bíblica',
style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
const Text(
'Estudia las Escrituras tema por tema y fortalece tus fundamentos.',
),
const SizedBox(height: 14),
TextField(
onChanged: (value) => setState(() => query = value),
decoration: InputDecoration(
hintText: 'Buscar estudio por título o tema...',
prefixIcon: const Icon(Icons.search),
suffixIcon: query.isEmpty ? null : IconButton(onPressed: () => setState(() => query = ''), icon: const Icon(Icons.clear)),
border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
),
),
const SizedBox(height: 12),
Text(
  '${filteredStudies.length} de ${_studies.length} estudios',
  style: const TextStyle(color: Colors.black54),
),
const SizedBox(height: 8),
if (filteredStudies.isEmpty)
const Padding(padding: EdgeInsets.all(24), child: Text('No se encontraron estudios con esa búsqueda.'))
else
for (final study in filteredStudies)
Card(
clipBehavior: Clip.antiAlias,
child: ListTile(
contentPadding: const EdgeInsets.all(12),
leading: const CircleAvatar(
backgroundColor: Color(0xFFE9DFC8),
child: Icon(Icons.menu_book_outlined, color: Color(0xFF14243A)),
),
title: Text(
study.title,
style: const TextStyle(fontWeight: FontWeight.bold),
),
subtitle: Padding(
padding: const EdgeInsets.only(top: 5),
child: Text(study.subtitle),
),
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    ValueListenableBuilder<Set<String>>(
      valueListenable: SavedStudyStore.saved,
      builder: (context, saved, _) {
        final isSaved = saved.contains(study.number);
        return IconButton(
          tooltip: isSaved ? 'Quitar de guardados' : 'Guardar estudio',
          icon: Icon(
            isSaved ? Icons.bookmark : Icons.bookmark_border,
            color: const Color(0xFF14243A),
          ),
          onPressed: () => SavedStudyStore.toggle(study.number),
        );
      },
    ),
    const Icon(Icons.chevron_right),
  ],
),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => StudyDetailPage(study: study),
),
);
},
),
),
],
);
}
}

class SavedStudyStore {
static final ValueNotifier<Set<String>> saved = ValueNotifier<Set<String>>({});

static Future<void> load() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    saved.value = preferences.getStringList('saved_study_numbers')?.toSet() ?? <String>{};
  } catch (error, stackTrace) {
    debugPrint('No se pudieron cargar los estudios guardados: $error');
    debugPrintStack(stackTrace: stackTrace);
    saved.value = <String>{};
  }
}

static Future<void> toggle(String number) async {
  final next = Set<String>.from(saved.value);
  if (!next.add(number)) next.remove(number);
  saved.value = next;

  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList('saved_study_numbers', next.toList());
  } catch (error, stackTrace) {
    debugPrint('No se pudieron guardar los cambios localmente: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
}



class StudyDetailPage extends StatelessWidget {
final Study study;

const StudyDetailPage({super.key, required this.study});

@override
Widget build(BuildContext context) {
const navy = Color(0xFF14243A);
const gold = Color(0xFFD5B46A);

return Scaffold(
appBar: AppBar(
title: Text(study.title),
actions: [
ValueListenableBuilder<Set<String>>(
valueListenable: SavedStudyStore.saved,
builder: (context, saved, _) {
final isSaved = saved.contains(study.number);
return IconButton(
tooltip: isSaved ? 'Quitar de guardados' : 'Guardar estudio',
icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
onPressed: () => SavedStudyStore.toggle(study.number),
);
},
),
],
),
body: ListView(
padding: const EdgeInsets.all(20),
children: [
Container(
padding: const EdgeInsets.all(20),
decoration: BoxDecoration(
color: navy,
borderRadius: BorderRadius.circular(18),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'ESTUDIO SÓLIDO',
style: const TextStyle(
color: gold,
fontWeight: FontWeight.bold,
letterSpacing: 1.2,
),
),
const SizedBox(height: 10),
Text(
study.title,
style: const TextStyle(
color: Colors.white,
fontSize: 25,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 8),
Text(
study.subtitle,
style: const TextStyle(color: Colors.white70),
),
],
),
),
const SizedBox(height: 18),
TtsReaderControls(text: [
  study.title,
  study.subtitle,
  'Introducción. ${study.introduction}',
  ...study.sections.expand((section) => [section.title, section.content, 'Referencias bíblicas: ${section.references}']),
  'Conclusión. ${study.conclusion}',
].join('\n\n')),
const SizedBox(height: 4),
const Text(
'INTRODUCCIÓN',
style: TextStyle(
color: navy,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
const SizedBox(height: 8),
BibleReferenceText(
text: study.introduction,
contextText: study.introduction,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 24),
for (final section in study.sections) ...[
Text(
section.title,
style: const TextStyle(
color: navy,
fontSize: 19,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 9),
BibleReferenceText(
text: section.content,
contextText: section.content,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 12),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: const Color(0xFFEFE9DC),
borderRadius: BorderRadius.circular(10),
),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Icon(Icons.menu_book, color: navy),
const SizedBox(width: 9),
Expanded(
child: BibleReferenceText(
text: 'Referencias bíblicas: ${section.references}',
contextText: '${section.content}\n${section.references}',
style: const TextStyle(
color: navy,
fontWeight: FontWeight.w600,
),
),
),
],
),
),
const SizedBox(height: 24),
],
const Divider(),
const Text(
'CONCLUSIÓN',
style: TextStyle(
color: navy,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
const SizedBox(height: 8),
BibleReferenceText(
text: study.conclusion,
contextText: study.conclusion,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 30),
const Center(
child: Text(
'LA SANA DOCTRINA · CONOCIENDO MÁS DE DIOS',
textAlign: TextAlign.center,
style: TextStyle(
color: Colors.black54,
fontSize: 11,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
),const SizedBox(height: 20),
],
),
);
}
}

/// Agrupa las etiquetas históricas en categorías temáticas consistentes.
String dictionaryCategoryFor(String rawCategory) {
  final value = rawCategory.toLowerCase();

  if (value.contains('trinidad') || value.contains('trinitaria') ||
      value.contains('teología trinitaria')) return 'Trinidad';
  if (value.contains('cristolog') || value.contains('enseñanza de jesús')) return 'Cristología';
  if (value.contains('pneumatolog') || value.contains('espíritu santo')) return 'Pneumatología';
  if (value.contains('escatolog') || value.contains('profecía')) return 'Escatología';
  if (value.contains('pacto bíblico')) return 'Teología bíblica';
  if (value.contains('soteriolog') || value.contains('salvación') ||
      value.contains('redención') || value.contains('pacto')) return 'Salvación y soteriología';
  if (value.contains('hermenéut') || value.contains('interpretación') ||
      value.contains('estudio bíblico')) return 'Hermenéutica y estudio bíblico';
  if (value.contains('lenguas bíblicas') || value.contains('biblia y lenguas')) return 'Lenguas bíblicas';
  if (value.contains('historia')) return 'Historia bíblica y doctrinal';
  if (value.contains('eclesiolog') || value.contains('iglesia') ||
      value.contains('ministerio') || value.contains('misión') ||
      value.contains('culto') || value.contains('educación cristiana') ||
      value.contains('práctica de la iglesia')) return 'Iglesia, culto y misión';
  if (value.contains('antropolog')) return 'Antropología bíblica';
  if (value.contains('ética')) return 'Ética cristiana';
  if (value.contains('adoración') || value.contains('oración') ||
      value.contains('espiritualidad') || value.contains('vida cristiana')) return 'Vida cristiana y espiritualidad';
  if (value.contains('canon') || value.contains('escritura') ||
      value.contains('revelación') || value.contains('transmisión bíblica')) return 'Escritura, revelación y canon';
  if (value.contains('atributos') || value.contains('providencia') ||
      value.contains('teología propia') || value.contains('teología sistemática')) return 'Teología propia y atributos divinos';
  if (value.contains('apologética') || value.contains('errores doctrinales') ||
      value.contains('defensa') || value.contains('movimientos') ||
      value.contains('controversias') || value.contains('discernimiento') ||
      value.contains('polémica')) return 'Doctrina y apologética';
  // Debe evaluarse antes de la regla general «biblia».
  if (value.contains('teología bíblica')) return 'Teología bíblica';
  if (value.contains('biblia') || value.contains('personajes bíblicos')) return 'Biblia y estudio bíblico';
  return 'Doctrina y teología';
}

String _dictionarySortKey(String value) => value.toLowerCase().replaceAll(RegExp('[áàä]'), 'a').replaceAll(RegExp('[éèë]'), 'e').replaceAll(RegExp('[íìï]'), 'i').replaceAll(RegExp('[óòö]'), 'o').replaceAll(RegExp('[úùü]'), 'u').replaceAll('ñ', 'n~');

class DiccionarioTab extends StatefulWidget {
  const DiccionarioTab({super.key});

  @override
  State<DiccionarioTab> createState() => _DiccionarioTabState();
}

class _DiccionarioTabState extends State<DiccionarioTab> {
  String query = '';
  String category = 'Todas';
  List<DictionaryTerm> _terms = dictionaryTerms;

  @override
  void initState() {
    super.initState();
    _loadDictionary();
  }

  Future<void> _loadDictionary() async {
    try {
      final raw = await ContentUpdateService.loadText(
        'diccionario/terminos.json',
        fallbackAssetPath: 'assets/content/diccionario/terminos.json',
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entries = (decoded['terms'] as List<dynamic>)
          .map((entry) => DictionaryTerm.fromJson(
                Map<String, dynamic>.from(entry as Map),
              ))
          .toList(growable: false);
      if (entries.length < 600) throw const FormatException('Diccionario incompleto.');
      if (mounted) setState(() => _terms = entries);
    } catch (error) {
      debugPrint('Se conserva el diccionario integrado: $error');
    }
  }

  List<String> get categories {
    final values = _terms
        .map((term) => dictionaryCategoryFor(term.category))
        .toSet()
        .toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || dictionaryCategoryFor(term.category) == category;
      final searchableText = _dictionarySortKey([
        term.term,
        term.definition,
        term.references,
        term.context,
        baseDictionaryContexts[term.term] ?? '',
      ].join(' '));
      final matchesQuery = normalized.isEmpty || searchableText.contains(normalized);
      return matchesCategory && matchesQuery;
    }).toList()
      ..sort((a, b) => _dictionarySortKey(a.term).compareTo(_dictionarySortKey(b.term)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Diccionario teológico',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          normalized.isEmpty
              ? '${_terms.length} términos disponibles'
              : '${filtered.length} resultados de ${_terms.length} términos',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            hintText: 'Buscar término, concepto o referencia...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpiar búsqueda',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => query = ''),
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, index) {
              final item = categories[index];
              return ChoiceChip(
                label: Text(item),
                selected: category == item,
                onSelected: (_) => setState(() => category = item),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('No se encontraron términos.')),
          )
        else
          for (final term in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ExpansionTile(
                // Contraste explícito: los términos no dependen del color heredado del tema.
                title: Text(
                  term.term,
                  style: const TextStyle(
                    color: Color(0xFF14243A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  dictionaryCategoryFor(term.category),
                  style: const TextStyle(
                    color: Color(0xFF526174),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.definition, style: const TextStyle(color: Color(0xFF14243A), fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(color: Color(0xFF14243A), fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, style: const TextStyle(color: Color(0xFF14243A), fontSize: 14, height: 1.55)),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: '${term.definition}\n${term.context}\n${term.references}',
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

// Banco de evaluaciones separado para mantener este archivo principal modular.
class DefensaDoc {
  final String id;
  final String title;
  final String file;
  final String content;
  const DefensaDoc({required this.id, required this.title, required this.file, required this.content});
}

class DefensaRepository {
  static Future<List<DefensaDoc>>? _cached;
  static Future<List<DefensaDoc>> loadAll() => _cached ??= _loadAll();

  static Future<List<DefensaDoc>> _loadAll() async {
    final raw = await rootBundle.loadString('assets/defensa_doctrinal/indice.json');
    final entries = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    if (entries.length != 100) {
      throw StateError('Se esperaban 100 estudios de Defensa y se encontraron ${entries.length}.');
    }
    final docs = await Future.wait(entries.map((entry) async {
      final file = entry['file'] as String;
      final id = entry['id'] as String;
      final content = await ContentUpdateService.loadText(
        'defensa/$file',
        fallbackAssetPath: 'assets/defensa_doctrinal/$file',
      );
      final firstLine = content.split('\n').first.trim();
      final title = firstLine.replaceFirst(RegExp(r'^#\s*(?:Estudio\s+\d+[.:]?\s*|D-\d{3}[.:]?\s*)', caseSensitive: false), '').trim();
      return DefensaDoc(id: id, title: title.isEmpty ? file : title, file: file, content: content);
    }));
    docs.sort((a,b) => a.id.compareTo(b.id));
    return docs;
  }
}

class DefensaDoctrinalPage extends StatefulWidget {
  const DefensaDoctrinalPage({super.key});
  @override
  State<DefensaDoctrinalPage> createState() => _DefensaDoctrinalPageState();
}

class _DefensaDoctrinalPageState extends State<DefensaDoctrinalPage> {
  final _search = TextEditingController();
  late final Future<List<DefensaDoc>> _docs = DefensaRepository.loadAll();
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Defensa de la doctrina')),
    body: FutureBuilder<List<DefensaDoc>>(
      future: _docs,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Padding(
          padding: EdgeInsets.all(24), child: Text('No se pudieron cargar los estudios. Comprueba los recursos de la aplicación.')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final all = snapshot.data!;
        final q = _dictionarySortKey(_search.text.trim());
        final results = all.where((doc) => q.isEmpty ||
          _dictionarySortKey(doc.id).contains(q) ||
          _dictionarySortKey(doc.title).contains(q) ||
          _dictionarySortKey(doc.content).contains(q)).toList();
        return Column(children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16,16,16,12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(18)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.shield_outlined, color: Color(0xFFD5B46A), size: 32),
              SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('100 ESTUDIOS DE DEFENSA', style: TextStyle(color: Color(0xFFD5B46A), fontWeight: FontWeight.bold, letterSpacing: .7)),
                SizedBox(height: 6),
                Text('Investigación bíblica, histórica y respuesta doctrinal.', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ])),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16,0,16,10), child: TextField(
            controller: _search, onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: 'Buscar en los 100 estudios...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty ? null : IconButton(
                onPressed: () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
          )),
          Padding(padding: const EdgeInsets.fromLTRB(18,0,18,8), child: Align(
            alignment: Alignment.centerLeft, child: Text(results.length.toString() + ' de 100 estudios',
              style: const TextStyle(color: Color(0xFF526174), fontWeight: FontWeight.w600)))),
          Expanded(child: results.isEmpty
            ? const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No encontramos ese estudio. Prueba con otra palabra o número.',
                textAlign: TextAlign.center),
            ))
            : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16,0,16,20), itemCount: results.length,
              separatorBuilder: (_,__) => const SizedBox(height: 7),
              itemBuilder: (context,i) {
                final doc = results[i];
                return Card(child: ListTile(
                  leading: CircleAvatar(backgroundColor: const Color(0xFFE9DFC8),
                    foregroundColor: const Color(0xFF14243A),
                    child: Text(doc.id.substring(2))),
                  title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Estudio de Defensa de la doctrina'),
                  trailing: ValueListenableBuilder<Set<String>>(
                    valueListenable: SavedStudyStore.saved,
                    builder: (context,saved,_) {
                      final active = saved.contains(doc.id);
                      return IconButton(
                        tooltip: active ? 'Quitar de guardados' : 'Guardar estudio',
                        onPressed: () => SavedStudyStore.toggle(doc.id),
                        icon: Icon(active ? Icons.bookmark : Icons.bookmark_border,
                          color: active ? const Color(0xFF14243A) : Colors.black54));
                    }),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DefensaStudyDetailPage(doc: doc))),
                ));
              },
            )),
        ]);
      },
    ),
  );
}

class DefensaStudyDetailPage extends StatelessWidget {
  final DefensaDoc doc;
  const DefensaStudyDetailPage({super.key, required this.doc});

  List<Widget> _renderContent() {
    final lines = doc.content.split('\n');
    final widgets = <Widget>[];
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) { widgets.add(const SizedBox(height: 7)); continue; }
      if (line.startsWith('#')) {
        final heading = line.replaceFirst(RegExp(r'^#+\s*'), '').replaceAll('**','');
        widgets.add(Padding(padding: const EdgeInsets.only(top: 12,bottom: 5),
          child: Text(heading, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
            color: Color(0xFF14243A)))));
      } else {
        final paragraph = line.replaceAll('**','').replaceAll(RegExp(r'^[-*]\s+'), '• ');
        widgets.add(BibleReferenceText(text: paragraph, contextText: paragraph, style: const TextStyle(color: Color(0xFF263445), fontSize: 15, height: 1.6)));
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [ValueListenableBuilder<Set<String>>(
        valueListenable: SavedStudyStore.saved,
        builder: (context,saved,_) {
          final active = saved.contains(doc.id);
          return IconButton(tooltip: active ? 'Quitar de guardados' : 'Guardar estudio',
            onPressed: () => SavedStudyStore.toggle(doc.id),
            icon: Icon(active ? Icons.bookmark : Icons.bookmark_border,
              color: active ? const Color(0xFFD5B46A) : null));
        })]),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('DEFENSA DOCTRINAL · ESTUDIO ' + doc.id.substring(2),
            style: const TextStyle(color: Color(0xFFD5B46A), fontWeight: FontWeight.bold, letterSpacing: .6)),
          const SizedBox(height: 8),
          Text(doc.title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        ])),
      const SizedBox(height: 14),
      TtsReaderControls(text: doc.content),
      ..._renderContent(),
    ]),
  );
}

class CuestionariosTab extends StatefulWidget {
  const CuestionariosTab({super.key});

  @override
  State<CuestionariosTab> createState() => _CuestionariosTabState();
}

class _CuestionariosTabState extends State<CuestionariosTab> {
  List<QuizPack> _packs = quizPacks;

  @override
  void initState() {
    super.initState();
    _loadEvaluations();
  }

  Future<void> _loadEvaluations() async {
    final loaded = await Future.wait(quizPacks.map((fallback) async {
      final slug = quizContentSlug(fallback.title);
      try {
        final raw = await ContentUpdateService.loadText(
          'evaluaciones/$slug.json',
          fallbackAssetPath: 'assets/content/evaluaciones/$slug.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return fallback;
        final updated = QuizPack.fromJson(decoded);
        final unique = uniqueQuizQuestions(updated.questions);
        if (updated.title != fallback.title ||
            updated.questions.length != 20 ||
            unique.length != 20) {
          return fallback;
        }
        return updated;
      } catch (error) {
        debugPrint('Se conserva la evaluación ${fallback.title}: $error');
        return fallback;
      }
    }));
    if (mounted) setState(() => _packs = loaded);
  }

  QuizPack? selectedPack;
  int questionIndex = 0;
  int? selectedAnswer;
  int correctAnswers = 0;
  bool answered = false;
  bool showReview = false;
  List<int?> answerHistory = [];

  void _start(QuizPack pack) {
    // Segunda barrera en tiempo de ejecución: ninguna evaluación puede
    // presentar dos veces la misma pregunta, aunque el origen tenga duplicados.
    final questions = uniqueQuizQuestions(pack.questions);
    final safePack = QuizPack(
      title: pack.title,
      description: pack.description,
      questions: questions,
      difficulty: pack.difficulty,
      source: pack.source,
    );

    setState(() {
      selectedPack = safePack;
      questionIndex = 0;
      selectedAnswer = null;
      correctAnswers = 0;
      answered = false;
      showReview = false;
      answerHistory = List<int?>.filled(questions.length, null);
    });
  }

  void _choose(int index) {
    if (answered) return;
    setState(() {
      selectedAnswer = index;
      answered = true;
      answerHistory[questionIndex] = index;
      if (index == selectedPack!.questions[questionIndex].correctIndex) {
        correctAnswers++;
      }
    });
  }

  void _next() {
    if (questionIndex + 1 >= selectedPack!.questions.length) {
      setState(() {
        questionIndex = selectedPack!.questions.length;
      });
    } else {
      setState(() {
        questionIndex++;
        selectedAnswer = null;
        answered = false;
      });
    }
  }

  Widget _buildReviewCard(QuizPack pack, int index) {
    final question = pack.questions[index];
    final selected = answerHistory[index];
    final selectedText = selected == null
        ? 'Sin responder'
        : question.options[selected];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pregunta ${index + 1}: ${question.question}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Tu respuesta: $selectedText'),
            Text('Respuesta correcta: ${question.options[question.correctIndex]}'),
            const SizedBox(height: 8),
            BibleReferenceText(text: question.explanation, contextText: question.explanation),
            const SizedBox(height: 6),
            BibleReferenceText(
              text: 'Lee: ${question.references}',
              contextText: '${question.explanation}\n${question.references}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF14243A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pack = selectedPack;
    if (pack == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Evaluaciones bíblicas', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Selecciona una evaluación. Cada respuesta incluye explicación y referencias bíblicas.'),
          const SizedBox(height: 16),
          for (final item in _packs)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE9DFC8),
                  child: Icon(Icons.quiz, color: Color(0xFF14243A)),
                ),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(item.description + '\n' + item.questions.length.toString() + ' preguntas · ' + item.difficulty + '\n' + item.source),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _start(item),
              ),
            ),
        ],
      );
    }

    if (questionIndex >= pack.questions.length) {
      final percent = (correctAnswers / pack.questions.length * 100).round();
      return ListView(
        key: PageStorageKey<String>('quiz-result-${pack.title}'),
        primary: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          const SizedBox(height: 12),
          const Icon(Icons.emoji_events_outlined, size: 64, color: Color(0xFFD5B46A)),
          const SizedBox(height: 12),
          const Text(
            'Evaluación completada',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(pack.title, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(
            correctAnswers.toString() + ' de ' + pack.questions.length.toString() + ' respuestas correctas',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          Center(child: Text('Resultado: ' + percent.toString() + '%')),
          Center(
            child: TextButton(
              onPressed: () => setState(() => showReview = !showReview),
              child: Text(showReview ? 'Ocultar respuestas' : 'Ver respuestas'),
            ),
          ),
          if (showReview) ...[
            const SizedBox(height: 8),
            for (var index = 0; index < pack.questions.length; index++)
              _buildReviewCard(pack, index),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _start(pack),
            child: const Text('Repetir evaluación'),
          ),
          Center(
            child: TextButton(
              onPressed: () => setState(() => selectedPack = null),
              child: const Text('Volver a evaluaciones'),
            ),
          ),
        ],
      );
    }

    final question = pack.questions[questionIndex];
    final isCorrect = selectedAnswer == question.correctIndex;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(pack.title, style: const TextStyle(fontWeight: FontWeight.bold))),
            Text((questionIndex + 1).toString() + '/' + pack.questions.length.toString()),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: (questionIndex + 1) / pack.questions.length),
        const SizedBox(height: 20),
        Text('Pregunta ' + (questionIndex + 1).toString(), style: const TextStyle(color: Color(0xFF8A6B32), fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(question.question, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        for (var i = 0; i < question.options.length; i++)
          Card(
            color: answered && i == question.correctIndex
                ? const Color(0xFFE3F2E5)
                : answered && i == selectedAnswer && !isCorrect
                    ? const Color(0xFFFCE8E6)
                    : null,
            child: ListTile(
              leading: CircleAvatar(child: Text(String.fromCharCode(65 + i))),
              title: Text(question.options[i]),
              trailing: answered && i == question.correctIndex
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : answered && i == selectedAnswer
                      ? const Icon(Icons.cancel, color: Colors.red)
                      : null,
              onTap: answered ? null : () => _choose(i),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFEFE9DC),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isCorrect ? '¡Respuesta correcta!' : 'Respuesta incorrecta', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  BibleReferenceText(text: question.explanation, contextText: question.explanation),
                  const SizedBox(height: 8),
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: '${question.explanation}\n${question.references}', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _next,
            child: Text(questionIndex + 1 == pack.questions.length ? 'Ver resultado' : 'Siguiente pregunta'),
          ),
        ],
        TextButton(onPressed: () => setState(() => selectedPack = null), child: const Text('Salir de la evaluación')),
      ],
    );
  }
}

class GuardadosTab extends StatelessWidget {
  const GuardadosTab({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
    valueListenable: SavedStudyStore.saved,
    builder: (context, saved, _) {
      final mainItems = StudyCatalogStore.current
          .where((study) => saved.contains(study.number))
          .toList();
      final defenseIds = saved.where((id) => id.startsWith('D-')).toSet();

      if (saved.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.bookmark_border, size: 58, color: Color(0xFF14243A)),
              SizedBox(height: 14),
              Text('Todavía no tienes estudios guardados',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text('Abre cualquier estudio y pulsa el marcador para añadirlo aquí.',
                textAlign: TextAlign.center),
            ]),
          ),
        );
      }

      final defenseFuture = defenseIds.isEmpty
          ? Future<List<DefensaDoc>>.value(<DefensaDoc>[])
          : DefensaRepository.loadAll();

      return FutureBuilder<List<DefensaDoc>>(
        future: defenseFuture,
        builder: (context, snapshot) {
          final defenseItems = snapshot.data
                  ?.where((doc) => defenseIds.contains(doc.id))
                  .toList() ??
              <DefensaDoc>[];
          final loadingDefense = defenseIds.isNotEmpty &&
              !snapshot.hasData && !snapshot.hasError;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (mainItems.isNotEmpty) ...[
                const Text('ESTUDIOS BÍBLICOS',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14243A))),
                const SizedBox(height: 8),
                for (final study in mainItems)
                  Card(child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
                    title: Text(study.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(study.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => StudyDetailPage(study: study))),
                    trailing: IconButton(
                      tooltip: 'Quitar de guardados',
                      onPressed: () => SavedStudyStore.toggle(study.number),
                      icon: const Icon(Icons.bookmark_remove_outlined)),
                  )),
              ],
              if (defenseIds.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('DEFENSA DE LA DOCTRINA',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14243A))),
                const SizedBox(height: 8),
                if (loadingDefense)
                  const Padding(padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator())),
                if (snapshot.hasError)
                  const Padding(padding: EdgeInsets.all(12),
                    child: Text('No se pudieron cargar los estudios guardados de Defensa.')),
                for (final doc in defenseItems)
                  Card(child: ListTile(
                    leading: CircleAvatar(child: Text(doc.id.substring(2))),
                    title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: const Text('Estudio de Defensa de la doctrina'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => DefensaStudyDetailPage(doc: doc))),
                    trailing: IconButton(
                      tooltip: 'Quitar de guardados',
                      onPressed: () => SavedStudyStore.toggle(doc.id),
                      icon: const Icon(Icons.bookmark_remove_outlined)),
                  )),
              ],
              if (mainItems.isEmpty && defenseItems.isEmpty && !loadingDefense &&
                  !snapshot.hasError)
                const Padding(padding: EdgeInsets.all(20),
                  child: Text('No hay estudios disponibles en esta lista.')),
            ],
          );
        },
      );
    },
  );
}

class FeatureTile extends StatefulWidget {
  const FeatureTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<FeatureTile> createState() => _FeatureTileState();
}

class _FeatureTileState extends State<FeatureTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _pressed ? 0.985 : 1,
    duration: const Duration(milliseconds: 130),
    curve: Curves.easeOut,
    child: Card(
      clipBehavior: Clip.antiAlias,
      elevation: _pressed ? 1 : 2,
      child: InkWell(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE9DFC8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              widget.icon,
              color: const Color(0xFF14243A),
              size: 25,
            ),
          ),
          title: Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(widget.subtitle),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 15,
            color: Color(0xFF526174),
          ),
        ),
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
const SectionHeading(this.title, {super.key});

final String title;

@override
Widget build(BuildContext context) => Text(
title,
style: const TextStyle(
fontSize: 19,
fontWeight: FontWeight.bold,
),
);
}

class BrandArtwork extends StatefulWidget {
  const BrandArtwork({super.key});

  @override
  State<BrandArtwork> createState() => _BrandArtworkState();
}

class _BrandArtworkState extends State<BrandArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motionController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat(reverse: true);

  late final Future<Uint8List> _cover = ContentUpdateService.loadBytes(
    'perfil/la-sana-doctrina-portada.png',
    fallbackAssetPath: 'assets/content/perfil/la-sana-doctrina-portada.png',
  );

  late final Future<Uint8List> _profile = ContentUpdateService.loadBytes(
    'perfil/perfil-la-sana-doctrina.png',
    fallbackAssetPath: 'assets/content/perfil/perfil-la-sana-doctrina.png',
  );

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motionController,
    builder: (context, child) {
      final reduceMotion = MediaQuery.of(context).disableAnimations;
      final phase = reduceMotion ? 0.5 : _motionController.value;
      return Transform.translate(
        offset: Offset(0, (phase - 0.5) * 3),
        child: Transform.scale(
          scale: 1 + (phase - 0.5).abs() * 0.018,
          child: child,
        ),
      );
    },
    child: SizedBox(
      width: double.infinity,
      height: 176,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Uint8List>(
              future: _cover,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  );
                }
                return const ColoredBox(
                  color: Color(0xFF081629),
                  child: Center(
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: Color(0xFFD5B46A),
                      size: 48,
                    ),
                  ),
                );
              },
            ),
            Positioned(
              left: 12,
              bottom: 10,
              child: Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Color(0xFFD5B46A),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: FutureBuilder<Uint8List>(
                    future: _profile,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                        );
                      }
                      return const ColoredBox(
                        color: Color(0xFF14243A),
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: Color(0xFFD5B46A),
                          size: 36,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const Color _navy = Color(0xFF14243A);
  static const Color _gold = Color(0xFFD5B46A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandArtwork(),
                SizedBox(height: 14),
                Text(
                  'LA SANA DOCTRINA',
                  style: TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Conociendo más de Dios',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Una herramienta de formación bíblica para estudiar las Escrituras, consultar conceptos teológicos y examinar las enseñanzas a la luz de la Biblia.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const ListTile(
            leading: Icon(Icons.menu_book_outlined, color: _navy),
            title: Text('Contenido'),
            subtitle: Text(
              'Estudios bíblicos, defensa de la doctrina, diccionario teológico y evaluaciones.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.auto_stories_outlined, color: _navy),
            title: Text('Enfoque doctrinal'),
            subtitle: Text(
              'Formación bíblica centrada en la enseñanza de un solo Dios: Padre, Hijo y Espíritu Santo.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.person_outline, color: _navy),
            title: Text('Proyecto y desarrollo'),
            subtitle: Text('La Sana Doctrina · Darvis Polanco'),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism_outlined, color: _navy),
            title: const Text('Apoyar el proyecto'),
            subtitle: const Text('Contribuciones voluntarias mediante LAFISE o remesa.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DonationsPage()),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.4'),
          ),
          const SizedBox(height: 8),
          const AppUpdateTile(),
          const SizedBox(height: 10),
          if (contentUpdatesEnabled)
            const ContentUpdatesTile(
              startNumber: 2,
            ),
          const Divider(height: 28),
          Card(
            child: ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: _navy),
              title: const Text(
                'Política de privacidad',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Consulta qué información utiliza la aplicación y cómo se gestiona.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PrivacyPolicyPage(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Repositorio y canal de consultas:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SelectableText(
            'https://github.com/Darvispolanco/la-sana-doctrina',
            style: TextStyle(color: _navy),
          ),
        ],
      ),
    );
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const Color _navy = Color(0xFF14243A);

  Widget _section(String heading, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(height: 1.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Política de privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'LA SANA DOCTRINA',
            style: TextStyle(
              color: _navy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Última actualización: 6 de diciembre de 2026',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 18),
          _section(
            '1. Responsable y contacto',
            'Esta política corresponde a la aplicación La Sana Doctrina, un proyecto educativo de formación bíblica desarrollado por Darvis Polanco. Para consultas relacionadas con privacidad, puede utilizarse el canal de incidencias del repositorio público del proyecto: https://github.com/Darvispolanco/la-sana-doctrina/issues. Las consultas publicadas allí pueden ser visibles para otras personas; no incluya contraseñas ni información personal sensible.',
          ),
          _section(
            '2. Cuentas y registro',
            'La versión actual de La Sana Doctrina no ofrece creación de cuentas, inicio de sesión ni perfiles de usuario. La aplicación no solicita nombre, correo electrónico ni número telefónico para utilizar sus funciones principales.',
          ),
          _section(
            '3. Información guardada en el dispositivo',
            'La función Guardados almacena localmente identificadores de los estudios y documentos que el usuario marca como favoritos. Esta información se conserva en el almacenamiento privado de la aplicación mediante SharedPreferences y se utiliza para mostrar la lista de elementos guardados. El código de la aplicación no envía esa lista a un servidor. Los datos locales pueden eliminarse borrando los datos de la aplicación desde los ajustes de Android o desinstalándola.',
          ),
          _section(
            '4. Publicidad y contribuciones voluntarias',
            'La versión actual de La Sana Doctrina no integra publicidad, SDK publicitarios ni seguimiento publicitario. La sección «Apoyar el proyecto» ofrece un enlace externo a LAFISE Digital y un acceso a WhatsApp para coordinar contribuciones mediante remesa. La aplicación no procesa ni almacena pagos, credenciales, datos bancarios o códigos de retiro. Al abrir LAFISE o WhatsApp, el usuario pasa a servicios externos sujetos a sus propios términos y políticas. El número de WhatsApp de contacto se muestra públicamente en la aplicación; al pulsar el botón, WhatsApp recibe el mensaje que el usuario decida enviar. Las contribuciones son voluntarias y nunca son requisito para utilizar las funciones educativas.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de servicios externos para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. La aplicación no conserva información de pagos, donaciones ni códigos de retiro porque no procesa transacciones.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Las conexiones a servicios externos se realizan mediante HTTPS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. No incorpora formularios publicitarios ni herramientas de seguimiento de anuncios. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de GitHub: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los servicios y datos que utilice la aplicación.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
})
        .firstMatch(entry.key.trim());
    if (parsed == null) continue;
    if (normalizeBook(parsed.group(1)!) != requestedBook) continue;
    if (int.parse(parsed.group(2)!) != requestedChapter) continue;

    final candidateStart = int.parse(parsed.group(3)!);
    final candidateEnd =
        int.tryParse(parsed.group(4) ?? '') ?? candidateStart;
    if (candidateStart > requestedStart || candidateEnd < requestedEnd) {
      continue;
    }
    final width = candidateEnd - candidateStart;
    if (width < bestWidth) {
      best = candidate;
      bestWidth = width;
    }
  }
  return best;
}

/// Expande una cita encadenada que omite el libro después del primer tramo.
List<String> expandChainedBibleReferences(
  String reference, {
  int? bookChapterCount,
}) {
  final parts = reference.split(';').map((part) => part.trim()).toList();
  if (parts.length == 1) return parts;
  final first =
      RegExp(r'^(.*?)\s+(\d{1,3}(?::|$).*)$').firstMatch(parts.first);
  if (first == null) {
    throw const FormatException(
      'La referencia encadenada no tiene un libro o capítulo inicial válido.',
    );
  }
  final book = first.group(1)!.trim();
  final initialLocation = first.group(2)!.trim();
  var currentChapter =
      int.tryParse(RegExp(r'^(\d{1,3}):').firstMatch(initialLocation)?.group(1) ?? '');
  final expanded = <String>[parts.first];
  for (final part in parts.skip(1)) {
    if (part.isEmpty) {
      throw const FormatException(
        'La referencia contiene un tramo vacío después del punto y coma.',
      );
    }
    if (!RegExp(r'^\d').hasMatch(part)) {
      expanded.add(part);
      continue;
    }
    if (part.contains(':')) {
      expanded.add('$book $part');
      currentChapter = int.tryParse(part.split(':').first);
      continue;
    }
    final chapterRange =
        RegExp(r'^(\d+)\s*[-–]\s*(\d+)$').firstMatch(part);
    if (chapterRange != null && currentChapter != null) {
      final firstChapter = int.parse(chapterRange.group(1)!);
      final lastChapter = int.parse(chapterRange.group(2)!);
      if (firstChapter > currentChapter &&
          bookChapterCount != null &&
          lastChapter <= bookChapterCount) {
        expanded.add('$book $part');
        currentChapter = lastChapter;
        continue;
      }
    }
    expanded.add(currentChapter == null
        ? '$book $part'
        : '$book $currentChapter:$part');
  }
  return expanded;
}
class BiblePassageDialog extends StatefulWidget {
  const BiblePassageDialog({
    super.key,
    required this.reference,
    required this.contextText,
  });

  final String reference;
  final String contextText;

  @override
  State<BiblePassageDialog> createState() => _BiblePassageDialogState();
}

class _BiblePassageDialogState extends State<BiblePassageDialog> {
  late final Future<Map<String, dynamic>> _offlineBible;

  @override
  void initState() {
    super.initState();
    _offlineBible = _loadBible();
  }

  Future<Map<String, dynamic>> _loadBible() async {
    final source = await ContentUpdateService.loadText(
      'biblia/rv1909.json',
      fallbackAssetPath: 'assets/bible/rv1909.json',
    );
    return jsonDecode(source) as Map<String, dynamic>;
  }

  String _normalizeBook(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll('ü', 'u')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  String _canonicalBookAlias(String value) {
    final key = _normalizeBook(value);
    const aliases = <String, String>{
      'gn': 'Génesis', 'gen': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico',
      'nm': 'Números', 'num': 'Números', 'dt': 'Deuteronomio', 'jos': 'Josué',
      'jue': 'Jueces', 'rt': 'Rut', '1 s': '1 Samuel', '2 s': '2 Samuel',
      '1 r': '1 Reyes', '2 r': '2 Reyes', '1 cr': '1 Crónicas', '2 cr': '2 Crónicas',
      'neh': 'Nehemías', 'est': 'Ester', 'sal': 'Salmos', 'pr': 'Proverbios',
      'prov': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares', 'is': 'Isaías',
      'jer': 'Jeremías', 'ez': 'Ezequiel', 'dn': 'Daniel', 'os': 'Oseas', 'jl': 'Joel',
      'am': 'Amós', 'abd': 'Abdías', 'jon': 'Jonás', 'mi': 'Miqueas', 'nah': 'Nahúm',
      'hab': 'Habacuc', 'sof': 'Sofonías', 'hag': 'Hageo', 'zac': 'Zacarías',
      'mal': 'Malaquías', 'mt': 'Mateo', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
      'hch': 'Hechos', 'ro': 'Romanos', '1 co': '1 Corintios', '2 co': '2 Corintios',
      'ga': 'Gálatas', 'gá': 'Gálatas', 'ef': 'Efesios', 'fil': 'Filipenses',
      'flp': 'Filipenses', 'col': 'Colosenses', '1 ts': '1 Tesalonicenses',
      '2 ts': '2 Tesalonicenses', '1 ti': '1 Timoteo', '2 ti': '2 Timoteo',
      'tit': 'Tito', 'flm': 'Filemón', 'he': 'Hebreos', 'stg': 'Santiago',
      '1 p': '1 Pedro', '2 p': '2 Pedro', '1 jn': '1 Juan', '2 jn': '2 Juan',
      '3 jn': '3 Juan', 'jud': 'Judas', 'ap': 'Apocalipsis',
    };
    return aliases[key] ?? value;
  }

  Future<String> _readOfflinePassage(String reference) async {
    final bible = await _offlineBible;
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final firstReference =
        RegExp(r'^(.*?)\s+(\d{1,3}(?::|$).*)$').firstMatch(reference.trim());
    int? bookChapterCount;
    if (firstReference != null) {
      final canonical = _normalizeBook(
        _canonicalBookAlias(firstReference.group(1)!.trim()),
      );
      for (final book in books) {
        if (_normalizeBook(book['name'] as String) == canonical) {
          bookChapterCount = (book['chapters'] as List<dynamic>).length;
          break;
        }
      }
    }
    final List<String> expanded;
    try {
      expanded = expandChainedBibleReferences(
        reference,
        bookChapterCount: bookChapterCount,
      );
    } on FormatException catch (error) {
      return error.message;
    }
    if (expanded.length > 1) {
      final passages = <String>[];
      for (final item in expanded) {
        final passage = await _readOfflinePassage(item);
        if (passage.startsWith('No se pudo ') ||
            passage.startsWith('No se encontró ') ||
            passage.startsWith('El rango ') ||
            passage.startsWith('La referencia ') ||
            passage.startsWith('La selección ')) {
          return passage;
        }
        passages.add(passage);
      }
      return passages.join('\n\n──────────\n\n');
    }

    final normalized = _normalizeBook(reference);
    Map<String, dynamic>? selectedBook;
    String? passagePart;
    final aliases = <String, String>{
      'salmo': 'Salmos',
      'salmos': 'Salmos',
      'cantar de los cantares': 'Cantares',
      'cantares': 'Cantares',
      ...<String, String>{
        'gn': 'Génesis', 'gen': 'Génesis', 'ex': 'Éxodo', 'lv': 'Levítico',
        'nm': 'Números', 'num': 'Números', 'dt': 'Deuteronomio', 'jos': 'Josué',
        'jue': 'Jueces', 'rt': 'Rut', '1 s': '1 Samuel', '2 s': '2 Samuel',
        '1 r': '1 Reyes', '2 r': '2 Reyes', '1 cr': '1 Crónicas', '2 cr': '2 Crónicas',
        'neh': 'Nehemías', 'est': 'Ester', 'sal': 'Salmos', 'pr': 'Proverbios',
        'prov': 'Proverbios', 'ec': 'Eclesiastés', 'cnt': 'Cantares', 'is': 'Isaías',
        'jer': 'Jeremías', 'ez': 'Ezequiel', 'dn': 'Daniel', 'os': 'Oseas', 'jl': 'Joel',
        'am': 'Amós', 'abd': 'Abdías', 'jon': 'Jonás', 'mi': 'Miqueas', 'nah': 'Nahúm',
        'hab': 'Habacuc', 'sof': 'Sofonías', 'hag': 'Hageo', 'zac': 'Zacarías',
        'mal': 'Malaquías', 'mt': 'Mateo', 'mr': 'Marcos', 'lc': 'Lucas', 'jn': 'Juan',
        'hch': 'Hechos', 'ro': 'Romanos', '1 co': '1 Corintios', '2 co': '2 Corintios',
        'ga': 'Gálatas', 'gá': 'Gálatas', 'ef': 'Efesios', 'fil': 'Filipenses',
        'flp': 'Filipenses', 'col': 'Colosenses', '1 ts': '1 Tesalonicenses',
        '2 ts': '2 Tesalonicenses', '1 ti': '1 Timoteo', '2 ti': '2 Timoteo',
        'tit': 'Tito', 'flm': 'Filemón', 'he': 'Hebreos', 'stg': 'Santiago',
        '1 p': '1 Pedro', '2 p': '2 Pedro', '1 jn': '1 Juan', '2 jn': '2 Juan',
        '3 jn': '3 Juan', 'jud': 'Judas', 'ap': 'Apocalipsis',
      },
    };

    for (final book in books) {
      final name = book['name'] as String;
      if (normalized.startsWith(_normalizeBook(name) + ' ')) {
        if (selectedBook == null ||
            name.length > (selectedBook['name'] as String).length) {
          selectedBook = book;
          passagePart = reference.substring(name.length).trim();
        }
      }
    }

    if (selectedBook == null) {
      final separator = reference.lastIndexOf(' ');
      final rawBook = separator < 0 ? reference : reference.substring(0, separator);
      final canonical = _canonicalBookAlias(rawBook);
      if (canonical != rawBook) {
        selectedBook = books.firstWhere((book) => _normalizeBook(book['name'] as String) == _normalizeBook(canonical));
        passagePart = reference.substring(separator + 1).trim();
      }
    }

    if (selectedBook == null) {
      for (final entry in aliases.entries) {
        if (normalized.startsWith(entry.key + ' ')) {
          selectedBook = books.firstWhere((book) => book['name'] == entry.value);
          passagePart = reference.substring(entry.key.length).trim();
          break;
        }
      }
    }

    if (selectedBook == null || passagePart == null) {
      return 'No se pudo identificar el libro de esta referencia.';
    }
    passagePart = normalizeRv1909Location(
      selectedBook['name'] as String,
      passagePart,
    );

    final chapters =
        (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? findChapter(int number) {
      for (final item in chapters) {
        if (item['number'] == number) return item;
      }
      return null;
    }
    final selectedByChapter = <int, Set<int>>{};
    final location = RegExp(r'^(\d{1,3}):(.+)$').firstMatch(passagePart);
    if (location != null) {
      final firstChapter = int.parse(location.group(1)!);
      final detail = location.group(2)!.replaceAll('–', '-').trim();
      final cross = RegExp(r'^(\d+)\s*-\s*(?:(\d+):)?(\d+)$').firstMatch(detail);
      if (cross != null) {
        final firstVerse = int.parse(cross.group(1)!);
        final lastChapter = int.tryParse(cross.group(2) ?? '') ?? firstChapter;
        final lastVerse = int.parse(cross.group(3)!);
        if (lastChapter < firstChapter || lastChapter - firstChapter > 10 ||
            (lastChapter == firstChapter && lastVerse < firstVerse)) {
          return 'El rango de capítulos o versículos no es válido.';
        }
        for (var n = firstChapter; n <= lastChapter; n++) {
          final chapter = findChapter(n);
          if (chapter == null) return 'No se encontró el capítulo $n en la RV1909.';
          final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
          final from = n == firstChapter ? firstVerse : 1;
          final to = n == lastChapter ? lastVerse :
              verses.map((v) => (v['endNumber'] as int?) ?? (v['number'] as int)).fold<int>(0, (x, y) => x > y ? x : y);
          selectedByChapter[n] = {for (var v = from; v <= to; v++) v};
        }
      } else {
        if (findChapter(firstChapter) == null) return 'No se encontró el capítulo $firstChapter en la RV1909.';
        final wanted = <int>{};
        var invalid = false;
        for (final part in detail.split(',')) {
          final range = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
          if (range == null) { invalid = true; continue; }
          final from = int.parse(range.group(1)!);
          final to = int.tryParse(range.group(2) ?? '') ?? from;
          if (to < from || to - from > 100) { invalid = true; continue; }
          for (var v = from; v <= to; v++) { wanted.add(v); }
        }
        if (invalid || wanted.isEmpty) return 'La referencia contiene un tramo de versículos no válido.';
        selectedByChapter[firstChapter] = wanted;
      }
    } else {
      final range = RegExp(r'^(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?$').firstMatch(passagePart);
      if (range == null) return 'La referencia no tiene un formato válido.';
      final from = int.parse(range.group(1)!);
      final to = int.tryParse(range.group(2) ?? '') ?? from;
      if (to < from || to - from > 10) return 'El rango de capítulos no es válido.';
      if (chapters.length == 1) {
        final chapter = findChapter(1);
        if (chapter == null) return 'No se encontró el capítulo del libro en la RV1909.';
        final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
        final maxVerse = verses.map((v) => v['number'] as int).fold<int>(0, (x, y) => x > y ? x : y);
        if (to > maxVerse) return 'La referencia contiene versículos inexistentes.';
        selectedByChapter[1] = {for (var v = from; v <= to; v++) v};
      } else {
        for (var n = from; n <= to; n++) {
          final chapter = findChapter(n);
          if (chapter == null) return 'No se encontró el capítulo $n en la RV1909.';
          final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
          selectedByChapter[n] = verses.map((v) => v['number'] as int).toSet();
        }
      }
    }
    final output = <String>[];
    for (final entry in selectedByChapter.entries) {
      final chapter = findChapter(entry.key);
      if (chapter == null) return 'No se encontró el capítulo ' + entry.key.toString() + ' en la RV1909.';
      final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
      final selected = verses.where((v) {
        final first = v['number'] as int;
        final last = (v['endNumber'] as int?) ?? first;
        return entry.value.any((number) => number >= first && number <= last);
      }).toList();
      final covered = <int>{};
      for (final verse in selected) {
        final first = verse['number'] as int;
        final last = (verse['endNumber'] as int?) ?? first;
        for (var number = first; number <= last; number++) {
          if (entry.value.contains(number)) covered.add(number);
        }
      }
      if (selected.isEmpty || covered.length != entry.value.length) {
        return 'La referencia contiene versículos inexistentes o incompletos en la RV1909.';
      }
      if (selectedByChapter.length > 1 || (location == null && chapters.length > 1)) {
        output.add('Capítulo ' + entry.key.toString());
      }
      output.add(selected.map((v) => v['text'] as String).join('\n\n'));
    }
    if (output.isEmpty) return 'No se encontró el pasaje solicitado en la RV1909.';
    return output.join('\n\n');
  }

  Future<String> _readContextualPassage(String reference) async {
    final bible = await _offlineBible;
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final match = RegExp(r'^(.*?)\s+(\d{1,3}):(.+)$').firstMatch(reference.trim());
    if (match == null) throw FormatException('Referencia no válida: $reference');
    final rawBook = _normalizeBook(_canonicalBookAlias(match.group(1)!));
    final mappedLocation = normalizeRv1909Location(
      _canonicalBookAlias(match.group(1)!),
      '${match.group(2)}:${match.group(3)}',
    );
    final mappedMatch =
        RegExp(r'^(\d{1,3}):(.+)$').firstMatch(mappedLocation)!;
    final chapterNo = int.parse(mappedMatch.group(1)!);
    Map<String, dynamic>? selectedBook;
    for (final book in books) {
      final name = _normalizeBook(book['name'] as String);
      if (rawBook == name ||
          (rawBook == 'salmo' && name == 'salmos') ||
          (rawBook == 'cantar de los cantares' && name == 'cantares')) {
        selectedBook = book;
        break;
      }
    }
    if (selectedBook == null) throw FormatException('No se identificó el libro: ${match.group(1)}');
    final chapters = (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? chapter;
    for (final item in chapters) {
      if (item['number'] == chapterNo) chapter = item;
    }
    if (chapter == null) throw FormatException('No se encontró el capítulo $chapterNo.');
    final wanted = <int>{};
    for (final part in mappedMatch.group(2)!.replaceAll('–', '-').split(',')) {
      final range = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
      if (range == null) throw FormatException('Tramo de versículos no válido: $part');
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last < first || last - first > 100) throw FormatException('Rango de versículos no válido.');
      for (var n = first; n <= last; n++) { wanted.add(n); }
    }
    final verses = (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected = verses.where((v) {
      final first = v['number'] as int;
      final last = (v['endNumber'] as int?) ?? first;
      return wanted.any((number) => number >= first && number <= last);
    }).toList();
    final covered = <int>{};
    for (final verse in selected) {
      final first = verse['number'] as int;
      final last = (verse['endNumber'] as int?) ?? first;
      for (var number = first; number <= last; number++) {
        if (wanted.contains(number)) covered.add(number);
      }
    }
    if (selected.isEmpty || covered.length != wanted.length) {
      throw FormatException('La referencia contiene versículos inexistentes o incompletos en la RV1909.');
    }
    final normalizedReference = _normalizeBook(reference)
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('–', '-')
        .trim();
    Map<String, dynamic>? curatedCommentary;
    try {
      final commentarySource = await ContentUpdateService.loadTextLatest(
        'exegesis/passage_commentaries.json',
        fallbackAssetPath: 'assets/exegesis/passage_commentaries.json',
      );
      final corpus = jsonDecode(commentarySource) as Map<String, dynamic>;
      final commentaries = corpus['commentaries'] as Map<String, dynamic>;
      for (final segment in const <String>[
        'branch_unique_merged_01.json',
        'branch_unique_merged_02.json',
        'supplemental_commentaries.json',
      ]) {
        final path = 'exegesis/$segment';
        try {
          final segmentSource = await ContentUpdateService.loadTextLatest(
            path,
            fallbackAssetPath: 'assets/$path',
          );
          final payload = jsonDecode(segmentSource) as Map<String, dynamic>;
          final additions =
              payload['commentaries'] as Map<String, dynamic>? ?? {};
          commentaries.addAll(additions);
        } catch (error) {
          debugPrint('No se pudo cargar el segmento exegético $segment: $error');
        }
      }
      final value = commentaries[normalizedReference];
      if (value is Map<String, dynamic>) curatedCommentary = value;
    } catch (error) {
      debugPrint('No se pudo cargar el corpus exegético: $error');
    }
    final firstNo = wanted.reduce((a, b) => a < b ? a : b);
    final lastNo = wanted.reduce((a, b) => a > b ? a : b);
    final before = verses.where((v) {
      final end = (v['endNumber'] as int?) ?? (v['number'] as int);
      return end < firstNo && end >= firstNo - 3;
    }).toList();
    final after = verses.where((v) =>
        (v['number'] as int) > lastNo &&
        (v['number'] as int) <= lastNo + 3).toList();
    String serialize(List<Map<String, dynamic>> items) => items.map((v) {
      final first = v['number'] as int;
      final end = (v['endNumber'] as int?) ?? first;
      final label = end > first ? '$first-$end' : '$first';
      return '$label: ${v['text']}';
    }).join('\n');
    return jsonEncode({'book': selectedBook['name'], 'chapter': chapterNo,
      'before': serialize(before), 'selected': serialize(selected), 'after': serialize(after),
      'commentary': curatedCommentary});
  }


  Widget _buildExegesisContent(String contextualData) {
    final data = jsonDecode(contextualData) as Map<String, dynamic>;
    final curated = data['commentary'];
    if (curated is! Map<String, dynamic>) {
      return SelectableText(
        _appliedContext(contextualData),
        style: const TextStyle(color: Color(0xFF263445), fontSize: 13, height: 1.6),
      );
    }

    final sections = curated['sections'] as List<dynamic>? ?? [];
    final related = curated['biblicalReferences'] as List<dynamic>? ?? [];
    final bibliography = curated['bibliography'] as List<dynamic>? ?? [];
    final title = curated['title']?.toString() ?? widget.reference;
    final genre = curated['genre']?.toString() ?? 'Comentario bíblico';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFECE6D8),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD9CBAE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'COMENTARIO EXEGÉTICO DOCUMENTADO',
                style: TextStyle(
                  color: Color(0xFF806126),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .65,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${curated['scope'] ?? widget.reference} · $genre',
                style: const TextStyle(
                  color: Color(0xFF526174),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final rawSection in sections)
          if (rawSection is List && rawSection.length >= 2)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFEFB),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFE3D9C5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rawSection[0].toString(),
                    style: const TextStyle(
                      color: Color(0xFF14243A),
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  SelectableText(
                    rawSection[1].toString(),
                    style: const TextStyle(
                      color: Color(0xFF344255),
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
        if (related.isNotEmpty) ...[
          const SizedBox(height: 5),
          const Text(
            'PASAJES BÍBLICOS RELACIONADOS',
            style: TextStyle(
              color: Color(0xFF14243A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            related.join(' · '),
            style: const TextStyle(color: Color(0xFF526174), fontSize: 12, height: 1.5),
          ),
        ],
        if (bibliography.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFE3D9C5)),
          const Text(
            'BIBLIOGRAFÍA DE CONSULTA',
            style: TextStyle(
              color: Color(0xFF14243A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in bibliography)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: SelectableText(
                '• ${item.toString()}',
                style: const TextStyle(color: Color(0xFF526174), fontSize: 11, height: 1.45),
              ),
            ),
        ],
      ],
    );
  }

  String _appliedContext(String contextualData) {
    final data = jsonDecode(contextualData) as Map<String, dynamic>;
    final book = data['book'] as String;
    final chapter = data['chapter'];
    final before = (data['before'] as String).trim();
    final selected = (data['selected'] as String).trim();
    final after = (data['after'] as String).trim();
    final curated = data['commentary'];
    if (curated is Map<String, dynamic>) {
      final sections = curated['sections'] as List<dynamic>;
      final output = StringBuffer()
        ..writeln('EXÉGESIS ESPECIALIZADA · COMENTARIO DOCUMENTADO')
        ..writeln(curated['title'] ?? widget.reference)
        ..writeln('Pasaje: ${curated['scope'] ?? widget.reference}')
        ..writeln('Género: ${curated['genre'] ?? 'No especificado'}')
        ..writeln();
      for (var index = 0; index < sections.length; index++) {
        final section = sections[index] as List<dynamic>;
        if (section.length < 2) continue;
        output
          ..writeln('${index + 1}. ${section[0]}')
          ..writeln()
          ..writeln(section[1])
          ..writeln();
      }
      final biblicalReferences = curated['biblicalReferences'] as List<dynamic>? ?? [];
      final bibliography = curated['bibliography'] as List<dynamic>? ?? [];
      if (biblicalReferences.isNotEmpty) {
        output
          ..writeln('PASAJES RELACIONADOS')
          ..writeln(biblicalReferences.join(' · '))
          ..writeln();
      }
      if (bibliography.isNotEmpty) {
        output
          ..writeln('BIBLIOGRAFÍA DE CONSULTA')
          ..writeln(bibliography.map((item) => '• $item').join('\n'));
      }
      return output.toString().trim();
    }

    final sourceContext = widget.contextText.trim();
    String plainText(String value) => value
        .split('\n')
        .map((line) => line.replaceFirst(RegExp(r'^\d+:\s*'), '').trim())
        .where((line) => line.isNotEmpty)
        .join(' ');
    final previousText = plainText(before);
    final selectedText = plainText(selected);
    final followingText = plainText(after);
    final output = StringBuffer()
      ..writeln('ANÁLISIS EXEGÉTICO Y CONTEXTUAL')
      ..writeln()
      ..writeln('Referencia examinada: ${widget.reference}')
      ..writeln('Ubicación: ${book}, capítulo ${chapter}')
      ..writeln('Texto bíblico consultado: Reina-Valera 1909')
      ..writeln()
      ..writeln('1. DELIMITACIÓN DEL PASAJE')
      ..writeln('La unidad examinada corresponde a la referencia seleccionada. La delimitación debe respetar sus conexiones sintácticas y argumentales; no se debe separar una frase de la oración, párrafo o discurso al que pertenece.')
      ..writeln()
      ..writeln('TEXTO DE LA UNIDAD')
      ..writeln(selectedText);
    if (previousText.isNotEmpty) {
      output
        ..writeln()
        ..writeln('2. CONTEXTO LITERARIO ANTERIOR')
        ..writeln('Los versículos precedentes aportan el punto de partida del argumento. Deben leerse como parte de la misma unidad cuando exista continuidad temática o gramatical.')
        ..writeln(previousText);
    }
    if (followingText.isNotEmpty) {
      output
        ..writeln()
        ..writeln('3. CONTEXTO LITERARIO POSTERIOR')
        ..writeln('Los versículos siguientes permiten comprobar cómo continúa, se desarrolla o concluye la idea. Este contexto evita convertir una expresión aislada en una afirmación distinta de la intención del pasaje.')
        ..writeln(followingText);
    }
    if (sourceContext.isNotEmpty) {
      output
        ..writeln()
        ..writeln('4. RELACIÓN CON EL ARGUMENTO DEL ESTUDIO')
        ..writeln('El párrafo desde el que se abrió la referencia muestra la afirmación doctrinal para la que se cita el texto. Esa afirmación debe comprobarse con el sentido propio del pasaje, sin hacer que la cita diga más de lo que su contexto permite.')
        ..writeln(sourceContext);
    }
    output
      ..writeln()
      ..writeln('5. OBSERVACIÓN TEXTUAL')
      ..writeln('La lectura debe identificar quién habla, a quién se dirige, qué afirma o pregunta, qué acción describe y qué conectores relacionan las ideas. Las palabras repetidas, contrastes, mandatos, razones y conclusiones deben observarse dentro de la unidad completa.')
      ..writeln()
      ..writeln('6. MARCO DEL CAPÍTULO Y DEL LIBRO')
      ..writeln('El pasaje pertenece a un capítulo y a una obra con un desarrollo propio. Su interpretación requiere revisar el propósito de esa sección, el género literario y la situación comunicativa que el mismo libro permite establecer. Los datos históricos no documentados no se presentan como hechos.')
      ..writeln()
      ..writeln('7. SÍNTESIS EXEGÉTICA')
      ..writeln('La conclusión debe surgir primero del texto y de su contexto inmediato. Después puede relacionarse con la enseñanza general de la Escritura. Una doctrina no debe establecerse a partir de una frase separada ni atribuir al autor una intención que el pasaje no demuestra.')
      ..writeln()
      ..writeln('8. ALCANCE DOCTRINAL Y APLICACIÓN')
      ..writeln('La aplicación doctrinal debe distinguir entre lo que el pasaje afirma directamente, lo que se deduce necesariamente de su argumento y lo que requiere confirmación mediante otros textos. Las referencias paralelas deben estudiarse en su propio contexto antes de armonizarlas.')
      ..writeln()
      ..writeln('9. CONTROL DE INTERPRETACIÓN')
      ..writeln('Esta guía se construye con el texto RV1909 y el contexto inmediato disponible. No inventa autoría, fecha, destinatarios, trasfondo histórico ni definiciones del hebreo o del griego. Cuando exista un comentario editorial documentado para esta referencia, se mostrará en lugar de esta guía general.');
    return output.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    const ink = Color(0xFF263445);

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      title: Row(
        children: [
          const Icon(Icons.menu_book_rounded, color: Color(0xFF14243A)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.reference,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: height * 0.74,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: height * 0.22,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE3D9C5)),
                ),
                child: FutureBuilder<String>(
                  future: _readOfflinePassage(widget.reference),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'No se pudo abrir la Biblia sin conexión. Comprueba que el APK incluya los recursos bíblicos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: ink),
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      child: SelectableText(
                        snapshot.data ?? 'Pasaje no disponible.',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F0),
                  border: Border.all(color: const Color(0xFFE3D9C5)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ANÁLISIS EXEGÉTICO Y CONTEXTUAL',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .25,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Los comentarios documentados desarrollan el pasaje en su contexto literario, histórico y doctrinal. Si aún no existe una entrada especializada, se ofrece una guía contextual general basada en el texto y el contexto inmediato, sin atribuir datos históricos o lingüísticos no documentados.',
                        style: TextStyle(
                          color: Color(0xFF526174),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (widget.contextText.trim().isNotEmpty &&
                          !widget.reference.contains(';') &&
                          RegExp(r'^.+\s+\d{1,3}:\d{1,3}(?:\s*[-–]\s*\d{1,3})?(?:,\s*\d{1,3}(?:\s*[-–]\s*\d{1,3})?)*$')
                              .hasMatch(widget.reference.trim())) ...[
                        FutureBuilder<String>(
                          future: _readContextualPassage(widget.reference),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState != ConnectionState.done) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            if (snapshot.hasError) {
                              return const Text(
                                'No se pudo completar el análisis contextual de esta cita.',
                                style: TextStyle(color: ink, fontSize: 13, height: 1.5),
                              );
                            }
                            return _buildExegesisContent(
                              snapshot.data ?? 'Pasaje no disponible.',
                            );
                          },
                        ),
                      ] else
                        Text(
                          widget.reference.contains(';')
                              ? 'Esta cita reúne varios pasajes. Se muestran todos los textos solicitados, pero el análisis contextual debe consultarse por separado para cada pasaje.'
                              : 'Para este formato de referencia no se atribuye un comentario contextual automático. Se muestra el texto bíblico de la RV1909 sin mezclarlo con el análisis de otra cita.',
                          style: const TextStyle(color: ink, fontSize: 13, height: 1.5),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  unawaited(ShorebirdPatchService.checkAndDownload());
  runApp(const SanaDoctrinaApp());

  try {
    await SavedStudyStore.load();
  } catch (error, stackTrace) {
    debugPrint('No se pudieron recuperar los estudios guardados: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

class SanaDoctrinaApp extends StatelessWidget {
const SanaDoctrinaApp({super.key});

@override
Widget build(BuildContext context) {
const navy = Color(0xFF14243A);
const gold = Color(0xFFD5B46A);

return MaterialApp(
debugShowCheckedModeBanner: false,
title: 'La Sana Doctrina',
theme: ThemeData(
useMaterial3: true,
colorScheme: ColorScheme.fromSeed(
seedColor: navy,
primary: navy,
secondary: gold,
surface: const Color(0xFFF7F5F0),
),
scaffoldBackgroundColor: const Color(0xFFF7F5F0),
textTheme: ThemeData.light().textTheme.apply(
  bodyColor: const Color(0xFF263445),
  displayColor: navy,
),
appBarTheme: const AppBarTheme(
backgroundColor: navy,
foregroundColor: Colors.white,
centerTitle: false,
),
),
home: const HomeScreen(),
);
}
}

class HomeScreen extends StatefulWidget {
const HomeScreen({super.key});

@override
State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
int selectedIndex = 0;

List<Widget> get pages => <Widget>[
  _animatedPage(0, InicioTab(onNavigate: (i) { if (mounted) setState(() => selectedIndex = i); })),
  _animatedPage(1, const EstudiosTab()),
  _animatedPage(2, const DiccionarioTab()),
  _animatedPage(3, const CuestionariosTab()),
  _animatedPage(4, const GuardadosTab()),
];

Widget _animatedPage(int index, Widget child) => IgnorePointer(
  ignoring: selectedIndex != index,
  child: AnimatedOpacity(
    opacity: selectedIndex == index ? 1 : 0,
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOut,
    child: AnimatedSlide(
      offset: selectedIndex == index ? Offset.zero : const Offset(0.018, 0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      child: child,
    ),
  ),
);

static const titles = [
'La Sana Doctrina',
'Estudios bíblicos',
'Diccionario teológico',
'Cuestionarios',
'Mis guardados',
];

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: Text(
titles[selectedIndex],
style: const TextStyle(fontWeight: FontWeight.w700),
),
actions: [
IconButton(
tooltip: 'Apoyar el proyecto',
icon: const Icon(Icons.volunteer_activism_outlined),
onPressed: () => Navigator.push(
context,
MaterialPageRoute(builder: (_) => const DonationsPage()),
),
),
IconButton(
tooltip: 'Acerca de y privacidad',
icon: const Icon(Icons.info_outline),
onPressed: () => Navigator.push(
context,
MaterialPageRoute(builder: (_) => const AboutPage()),
),
),
],
),
body: IndexedStack(index: selectedIndex, children: pages),
bottomNavigationBar: NavigationBar(
selectedIndex: selectedIndex,
onDestinationSelected: (value) =>
setState(() => selectedIndex = value),
destinations: const [
NavigationDestination(
icon: Icon(Icons.home_outlined),
selectedIcon: Icon(Icons.home),
label: 'Inicio',
),
NavigationDestination(
icon: Icon(Icons.menu_book_outlined),
selectedIcon: Icon(Icons.menu_book),
label: 'Estudios',
),
NavigationDestination(
icon: Icon(Icons.auto_stories_outlined),
selectedIcon: Icon(Icons.auto_stories),
label: 'Diccionario',
),
NavigationDestination(
icon: Icon(Icons.quiz_outlined),
selectedIcon: Icon(Icons.quiz),
label: 'Pruebas',
),
NavigationDestination(
icon: Icon(Icons.bookmark_border),
selectedIcon: Icon(Icons.bookmark),
label: 'Guardados',
),
],
),
);
}
}

class InicioTab extends StatelessWidget {
  const InicioTab({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.965, end: 1),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) => Opacity(
          opacity: ((scale - 0.965) / 0.035).clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14243A), Color(0xFF243F5D)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2414243A),
                blurRadius: 22,
                offset: Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              BrandArtwork(),
              SizedBox(height: 18),
              Text(
                'CONOCIENDO MÁS DE DIOS',
                style: TextStyle(
                  color: Color(0xFFD5B46A),
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Crecer en la verdad de las Escrituras.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 14),
              Text(
                '“Pero tú habla lo que está de acuerdo con la sana doctrina”.',
                style: TextStyle(
                  color: Colors.white70,
                  height: 1.45,
                  fontStyle: FontStyle.italic,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Tito 2:1',
                style: TextStyle(
                  color: Color(0xFFD5B46A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 26),
      const SectionHeading('Explora la aplicación'),
      const SizedBox(height: 8),
      FeatureTile(
        icon: Icons.menu_book_rounded,
        title: 'Estudios bíblicos',
        subtitle: 'Explora los 150 estudios y profundiza en cada tema.',
        onTap: () => onNavigate(1),
      ),
      FeatureTile(
        icon: Icons.shield_outlined,
        title: 'Defensa de la doctrina',
        subtitle: 'Consulta los 100 estudios de defensa bíblica e histórica.',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DefensaDoctrinalPage()),
        ),
      ),
      FeatureTile(
        icon: Icons.search_rounded,
        title: 'Diccionario teológico',
        subtitle: 'Busca conceptos y términos de la sana doctrina.',
        onTap: () => onNavigate(2),
      ),
      FeatureTile(
        icon: Icons.quiz_rounded,
        title: 'Evaluaciones bíblicas',
        subtitle: 'Comprueba lo aprendido con preguntas explicadas.',
        onTap: () => onNavigate(3),
      ),
      FeatureTile(
        icon: Icons.bookmark_rounded,
        title: 'Mis guardados',
        subtitle: 'Vuelve rápidamente a tus estudios favoritos.',
        onTap: () => onNavigate(4),
      ),
      FeatureTile(
        icon: Icons.volunteer_activism_outlined,
        title: 'Apoyar el proyecto',
        subtitle: 'Contribuciones voluntarias mediante LAFISE o remesa.',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DonationsPage()),
        ),
      ),
      const SizedBox(height: 12),
      const SizedBox(height: 14),
      const Text(
        'Contenido de estudio fundamentado en las Escrituras.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.black54, fontSize: 12),
      ),
    ],
  );
}
class StudyCatalogStore {
  static List<Study> current = List<Study>.of(studyCatalog);

  static Future<List<Study>> loadUpdated() async {
    final loaded = await Future.wait(studyCatalog.map((fallback) async {
      try {
        final raw = await ContentUpdateService.loadText(
          'estudios/${fallback.number}.json',
          fallbackAssetPath: 'assets/content/estudios/${fallback.number}.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return fallback;
        final updated = Study.fromJson(decoded);
        return updated.number == fallback.number &&
                updated.title.trim().isNotEmpty &&
                updated.sections.isNotEmpty
            ? updated
            : fallback;
      } catch (error) {
        debugPrint('Se conserva el estudio ${fallback.number}: $error');
        return fallback;
      }
    }));
    current = loaded;
    return loaded;
  }
}

class EstudiosTab extends StatefulWidget {
const EstudiosTab({super.key});

static const studies = studyCatalog;
@override
State<EstudiosTab> createState() => _EstudiosTabState();
}

class _EstudiosTabState extends State<EstudiosTab> {
  String query = '';
  List<Study> _studies = StudyCatalogStore.current;

  @override
  void initState() {
    super.initState();
    _loadStudies();
  }

  Future<void> _loadStudies() async {
    final updated = await StudyCatalogStore.loadUpdated();
    if (mounted) setState(() => _studies = updated);
  }

  @override
  Widget build(BuildContext context) {
final normalizedQuery = _dictionarySortKey(query.trim());
final filteredStudies = _studies.where((study) {
  final searchableText = _dictionarySortKey([
    study.number,
    study.title,
    study.subtitle,
    study.introduction,
    study.conclusion,
    ...study.sections.expand((section) => [
      section.title,
      section.content,
      section.references,
    ]),
  ].join(' '));
  return normalizedQuery.isEmpty || searchableText.contains(normalizedQuery);
}).toList();

return ListView(
padding: const EdgeInsets.all(16),
children: [
const Text(
'Biblioteca de formación bíblica',
style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
const Text(
'Estudia las Escrituras tema por tema y fortalece tus fundamentos.',
),
const SizedBox(height: 14),
TextField(
onChanged: (value) => setState(() => query = value),
decoration: InputDecoration(
hintText: 'Buscar estudio por título o tema...',
prefixIcon: const Icon(Icons.search),
suffixIcon: query.isEmpty ? null : IconButton(onPressed: () => setState(() => query = ''), icon: const Icon(Icons.clear)),
border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
),
),
const SizedBox(height: 12),
Text(
  '${filteredStudies.length} de ${_studies.length} estudios',
  style: const TextStyle(color: Colors.black54),
),
const SizedBox(height: 8),
if (filteredStudies.isEmpty)
const Padding(padding: EdgeInsets.all(24), child: Text('No se encontraron estudios con esa búsqueda.'))
else
for (final study in filteredStudies)
Card(
clipBehavior: Clip.antiAlias,
child: ListTile(
contentPadding: const EdgeInsets.all(12),
leading: const CircleAvatar(
backgroundColor: Color(0xFFE9DFC8),
child: Icon(Icons.menu_book_outlined, color: Color(0xFF14243A)),
),
title: Text(
study.title,
style: const TextStyle(fontWeight: FontWeight.bold),
),
subtitle: Padding(
padding: const EdgeInsets.only(top: 5),
child: Text(study.subtitle),
),
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    ValueListenableBuilder<Set<String>>(
      valueListenable: SavedStudyStore.saved,
      builder: (context, saved, _) {
        final isSaved = saved.contains(study.number);
        return IconButton(
          tooltip: isSaved ? 'Quitar de guardados' : 'Guardar estudio',
          icon: Icon(
            isSaved ? Icons.bookmark : Icons.bookmark_border,
            color: const Color(0xFF14243A),
          ),
          onPressed: () => SavedStudyStore.toggle(study.number),
        );
      },
    ),
    const Icon(Icons.chevron_right),
  ],
),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => StudyDetailPage(study: study),
),
);
},
),
),
],
);
}
}

class SavedStudyStore {
static final ValueNotifier<Set<String>> saved = ValueNotifier<Set<String>>({});

static Future<void> load() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    saved.value = preferences.getStringList('saved_study_numbers')?.toSet() ?? <String>{};
  } catch (error, stackTrace) {
    debugPrint('No se pudieron cargar los estudios guardados: $error');
    debugPrintStack(stackTrace: stackTrace);
    saved.value = <String>{};
  }
}

static Future<void> toggle(String number) async {
  final next = Set<String>.from(saved.value);
  if (!next.add(number)) next.remove(number);
  saved.value = next;

  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList('saved_study_numbers', next.toList());
  } catch (error, stackTrace) {
    debugPrint('No se pudieron guardar los cambios localmente: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}
}



class StudyDetailPage extends StatelessWidget {
final Study study;

const StudyDetailPage({super.key, required this.study});

@override
Widget build(BuildContext context) {
const navy = Color(0xFF14243A);
const gold = Color(0xFFD5B46A);

return Scaffold(
appBar: AppBar(
title: Text(study.title),
actions: [
ValueListenableBuilder<Set<String>>(
valueListenable: SavedStudyStore.saved,
builder: (context, saved, _) {
final isSaved = saved.contains(study.number);
return IconButton(
tooltip: isSaved ? 'Quitar de guardados' : 'Guardar estudio',
icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
onPressed: () => SavedStudyStore.toggle(study.number),
);
},
),
],
),
body: ListView(
padding: const EdgeInsets.all(20),
children: [
Container(
padding: const EdgeInsets.all(20),
decoration: BoxDecoration(
color: navy,
borderRadius: BorderRadius.circular(18),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'ESTUDIO SÓLIDO',
style: const TextStyle(
color: gold,
fontWeight: FontWeight.bold,
letterSpacing: 1.2,
),
),
const SizedBox(height: 10),
Text(
study.title,
style: const TextStyle(
color: Colors.white,
fontSize: 25,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 8),
Text(
study.subtitle,
style: const TextStyle(color: Colors.white70),
),
],
),
),
const SizedBox(height: 18),
TtsReaderControls(text: [
  study.title,
  study.subtitle,
  'Introducción. ${study.introduction}',
  ...study.sections.expand((section) => [section.title, section.content, 'Referencias bíblicas: ${section.references}']),
  'Conclusión. ${study.conclusion}',
].join('\n\n')),
const SizedBox(height: 4),
const Text(
'INTRODUCCIÓN',
style: TextStyle(
color: navy,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
const SizedBox(height: 8),
BibleReferenceText(
text: study.introduction,
contextText: study.introduction,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 24),
for (final section in study.sections) ...[
Text(
section.title,
style: const TextStyle(
color: navy,
fontSize: 19,
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 9),
BibleReferenceText(
text: section.content,
contextText: section.content,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 12),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: const Color(0xFFEFE9DC),
borderRadius: BorderRadius.circular(10),
),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Icon(Icons.menu_book, color: navy),
const SizedBox(width: 9),
Expanded(
child: BibleReferenceText(
text: 'Referencias bíblicas: ${section.references}',
contextText: '${section.content}\n${section.references}',
style: const TextStyle(
color: navy,
fontWeight: FontWeight.w600,
),
),
),
],
),
),
const SizedBox(height: 24),
],
const Divider(),
const Text(
'CONCLUSIÓN',
style: TextStyle(
color: navy,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
const SizedBox(height: 8),
BibleReferenceText(
text: study.conclusion,
contextText: study.conclusion,
style: const TextStyle(color: Color(0xFF263445), fontSize: 16, height: 1.65),
),
const SizedBox(height: 30),
const Center(
child: Text(
'LA SANA DOCTRINA · CONOCIENDO MÁS DE DIOS',
textAlign: TextAlign.center,
style: TextStyle(
color: Colors.black54,
fontSize: 11,
fontWeight: FontWeight.bold,
letterSpacing: 1,
),
),
),const SizedBox(height: 20),
],
),
);
}
}

/// Agrupa las etiquetas históricas en categorías temáticas consistentes.
String dictionaryCategoryFor(String rawCategory) {
  final value = rawCategory.toLowerCase();

  if (value.contains('trinidad') || value.contains('trinitaria') ||
      value.contains('teología trinitaria')) return 'Trinidad';
  if (value.contains('cristolog') || value.contains('enseñanza de jesús')) return 'Cristología';
  if (value.contains('pneumatolog') || value.contains('espíritu santo')) return 'Pneumatología';
  if (value.contains('escatolog') || value.contains('profecía')) return 'Escatología';
  if (value.contains('pacto bíblico')) return 'Teología bíblica';
  if (value.contains('soteriolog') || value.contains('salvación') ||
      value.contains('redención') || value.contains('pacto')) return 'Salvación y soteriología';
  if (value.contains('hermenéut') || value.contains('interpretación') ||
      value.contains('estudio bíblico')) return 'Hermenéutica y estudio bíblico';
  if (value.contains('lenguas bíblicas') || value.contains('biblia y lenguas')) return 'Lenguas bíblicas';
  if (value.contains('historia')) return 'Historia bíblica y doctrinal';
  if (value.contains('eclesiolog') || value.contains('iglesia') ||
      value.contains('ministerio') || value.contains('misión') ||
      value.contains('culto') || value.contains('educación cristiana') ||
      value.contains('práctica de la iglesia')) return 'Iglesia, culto y misión';
  if (value.contains('antropolog')) return 'Antropología bíblica';
  if (value.contains('ética')) return 'Ética cristiana';
  if (value.contains('adoración') || value.contains('oración') ||
      value.contains('espiritualidad') || value.contains('vida cristiana')) return 'Vida cristiana y espiritualidad';
  if (value.contains('canon') || value.contains('escritura') ||
      value.contains('revelación') || value.contains('transmisión bíblica')) return 'Escritura, revelación y canon';
  if (value.contains('atributos') || value.contains('providencia') ||
      value.contains('teología propia') || value.contains('teología sistemática')) return 'Teología propia y atributos divinos';
  if (value.contains('apologética') || value.contains('errores doctrinales') ||
      value.contains('defensa') || value.contains('movimientos') ||
      value.contains('controversias') || value.contains('discernimiento') ||
      value.contains('polémica')) return 'Doctrina y apologética';
  // Debe evaluarse antes de la regla general «biblia».
  if (value.contains('teología bíblica')) return 'Teología bíblica';
  if (value.contains('biblia') || value.contains('personajes bíblicos')) return 'Biblia y estudio bíblico';
  return 'Doctrina y teología';
}

String _dictionarySortKey(String value) => value.toLowerCase().replaceAll(RegExp('[áàä]'), 'a').replaceAll(RegExp('[éèë]'), 'e').replaceAll(RegExp('[íìï]'), 'i').replaceAll(RegExp('[óòö]'), 'o').replaceAll(RegExp('[úùü]'), 'u').replaceAll('ñ', 'n~');

class DiccionarioTab extends StatefulWidget {
  const DiccionarioTab({super.key});

  @override
  State<DiccionarioTab> createState() => _DiccionarioTabState();
}

class _DiccionarioTabState extends State<DiccionarioTab> {
  String query = '';
  String category = 'Todas';
  List<DictionaryTerm> _terms = dictionaryTerms;

  @override
  void initState() {
    super.initState();
    _loadDictionary();
  }

  Future<void> _loadDictionary() async {
    try {
      final raw = await ContentUpdateService.loadText(
        'diccionario/terminos.json',
        fallbackAssetPath: 'assets/content/diccionario/terminos.json',
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entries = (decoded['terms'] as List<dynamic>)
          .map((entry) => DictionaryTerm.fromJson(
                Map<String, dynamic>.from(entry as Map),
              ))
          .toList(growable: false);
      if (entries.length < 600) throw const FormatException('Diccionario incompleto.');
      if (mounted) setState(() => _terms = entries);
    } catch (error) {
      debugPrint('Se conserva el diccionario integrado: $error');
    }
  }

  List<String> get categories {
    final values = _terms
        .map((term) => dictionaryCategoryFor(term.category))
        .toSet()
        .toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || dictionaryCategoryFor(term.category) == category;
      final searchableText = _dictionarySortKey([
        term.term,
        term.definition,
        term.references,
        term.context,
        baseDictionaryContexts[term.term] ?? '',
      ].join(' '));
      final matchesQuery = normalized.isEmpty || searchableText.contains(normalized);
      return matchesCategory && matchesQuery;
    }).toList()
      ..sort((a, b) => _dictionarySortKey(a.term).compareTo(_dictionarySortKey(b.term)));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Diccionario teológico',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          normalized.isEmpty
              ? '${_terms.length} términos disponibles'
              : '${filtered.length} resultados de ${_terms.length} términos',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            hintText: 'Buscar término, concepto o referencia...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpiar búsqueda',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => query = ''),
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, index) {
              final item = categories[index];
              return ChoiceChip(
                label: Text(item),
                selected: category == item,
                onSelected: (_) => setState(() => category = item),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('No se encontraron términos.')),
          )
        else
          for (final term in filtered)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ExpansionTile(
                // Contraste explícito: los términos no dependen del color heredado del tema.
                title: Text(
                  term.term,
                  style: const TextStyle(
                    color: Color(0xFF14243A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  dictionaryCategoryFor(term.category),
                  style: const TextStyle(
                    color: Color(0xFF526174),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.definition, style: const TextStyle(color: Color(0xFF14243A), fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(color: Color(0xFF14243A), fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, style: const TextStyle(color: Color(0xFF14243A), fontSize: 14, height: 1.55)),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: '${term.definition}\n${term.context}\n${term.references}',
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

// Banco de evaluaciones separado para mantener este archivo principal modular.
class DefensaDoc {
  final String id;
  final String title;
  final String file;
  final String content;
  const DefensaDoc({required this.id, required this.title, required this.file, required this.content});
}

class DefensaRepository {
  static Future<List<DefensaDoc>>? _cached;
  static Future<List<DefensaDoc>> loadAll() => _cached ??= _loadAll();

  static Future<List<DefensaDoc>> _loadAll() async {
    final raw = await rootBundle.loadString('assets/defensa_doctrinal/indice.json');
    final entries = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    if (entries.length != 100) {
      throw StateError('Se esperaban 100 estudios de Defensa y se encontraron ${entries.length}.');
    }
    final docs = await Future.wait(entries.map((entry) async {
      final file = entry['file'] as String;
      final id = entry['id'] as String;
      final content = await ContentUpdateService.loadText(
        'defensa/$file',
        fallbackAssetPath: 'assets/defensa_doctrinal/$file',
      );
      final firstLine = content.split('\n').first.trim();
      final title = firstLine.replaceFirst(RegExp(r'^#\s*(?:Estudio\s+\d+[.:]?\s*|D-\d{3}[.:]?\s*)', caseSensitive: false), '').trim();
      return DefensaDoc(id: id, title: title.isEmpty ? file : title, file: file, content: content);
    }));
    docs.sort((a,b) => a.id.compareTo(b.id));
    return docs;
  }
}

class DefensaDoctrinalPage extends StatefulWidget {
  const DefensaDoctrinalPage({super.key});
  @override
  State<DefensaDoctrinalPage> createState() => _DefensaDoctrinalPageState();
}

class _DefensaDoctrinalPageState extends State<DefensaDoctrinalPage> {
  final _search = TextEditingController();
  late final Future<List<DefensaDoc>> _docs = DefensaRepository.loadAll();
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Defensa de la doctrina')),
    body: FutureBuilder<List<DefensaDoc>>(
      future: _docs,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Padding(
          padding: EdgeInsets.all(24), child: Text('No se pudieron cargar los estudios. Comprueba los recursos de la aplicación.')));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final all = snapshot.data!;
        final q = _dictionarySortKey(_search.text.trim());
        final results = all.where((doc) => q.isEmpty ||
          _dictionarySortKey(doc.id).contains(q) ||
          _dictionarySortKey(doc.title).contains(q) ||
          _dictionarySortKey(doc.content).contains(q)).toList();
        return Column(children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16,16,16,12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(18)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.shield_outlined, color: Color(0xFFD5B46A), size: 32),
              SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('100 ESTUDIOS DE DEFENSA', style: TextStyle(color: Color(0xFFD5B46A), fontWeight: FontWeight.bold, letterSpacing: .7)),
                SizedBox(height: 6),
                Text('Investigación bíblica, histórica y respuesta doctrinal.', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ])),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16,0,16,10), child: TextField(
            controller: _search, onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: 'Buscar en los 100 estudios...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty ? null : IconButton(
                onPressed: () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
          )),
          Padding(padding: const EdgeInsets.fromLTRB(18,0,18,8), child: Align(
            alignment: Alignment.centerLeft, child: Text(results.length.toString() + ' de 100 estudios',
              style: const TextStyle(color: Color(0xFF526174), fontWeight: FontWeight.w600)))),
          Expanded(child: results.isEmpty
            ? const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No encontramos ese estudio. Prueba con otra palabra o número.',
                textAlign: TextAlign.center),
            ))
            : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16,0,16,20), itemCount: results.length,
              separatorBuilder: (_,__) => const SizedBox(height: 7),
              itemBuilder: (context,i) {
                final doc = results[i];
                return Card(child: ListTile(
                  leading: CircleAvatar(backgroundColor: const Color(0xFFE9DFC8),
                    foregroundColor: const Color(0xFF14243A),
                    child: Text(doc.id.substring(2))),
                  title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Estudio de Defensa de la doctrina'),
                  trailing: ValueListenableBuilder<Set<String>>(
                    valueListenable: SavedStudyStore.saved,
                    builder: (context,saved,_) {
                      final active = saved.contains(doc.id);
                      return IconButton(
                        tooltip: active ? 'Quitar de guardados' : 'Guardar estudio',
                        onPressed: () => SavedStudyStore.toggle(doc.id),
                        icon: Icon(active ? Icons.bookmark : Icons.bookmark_border,
                          color: active ? const Color(0xFF14243A) : Colors.black54));
                    }),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => DefensaStudyDetailPage(doc: doc))),
                ));
              },
            )),
        ]);
      },
    ),
  );
}

class DefensaStudyDetailPage extends StatelessWidget {
  final DefensaDoc doc;
  const DefensaStudyDetailPage({super.key, required this.doc});

  List<Widget> _renderContent() {
    final lines = doc.content.split('\n');
    final widgets = <Widget>[];
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) { widgets.add(const SizedBox(height: 7)); continue; }
      if (line.startsWith('#')) {
        final heading = line.replaceFirst(RegExp(r'^#+\s*'), '').replaceAll('**','');
        widgets.add(Padding(padding: const EdgeInsets.only(top: 12,bottom: 5),
          child: Text(heading, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
            color: Color(0xFF14243A)))));
      } else {
        final paragraph = line.replaceAll('**','').replaceAll(RegExp(r'^[-*]\s+'), '• ');
        widgets.add(BibleReferenceText(text: paragraph, contextText: paragraph, style: const TextStyle(color: Color(0xFF263445), fontSize: 15, height: 1.6)));
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [ValueListenableBuilder<Set<String>>(
        valueListenable: SavedStudyStore.saved,
        builder: (context,saved,_) {
          final active = saved.contains(doc.id);
          return IconButton(tooltip: active ? 'Quitar de guardados' : 'Guardar estudio',
            onPressed: () => SavedStudyStore.toggle(doc.id),
            icon: Icon(active ? Icons.bookmark : Icons.bookmark_border,
              color: active ? const Color(0xFFD5B46A) : null));
        })]),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFF14243A), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('DEFENSA DOCTRINAL · ESTUDIO ' + doc.id.substring(2),
            style: const TextStyle(color: Color(0xFFD5B46A), fontWeight: FontWeight.bold, letterSpacing: .6)),
          const SizedBox(height: 8),
          Text(doc.title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        ])),
      const SizedBox(height: 14),
      TtsReaderControls(text: doc.content),
      ..._renderContent(),
    ]),
  );
}

class CuestionariosTab extends StatefulWidget {
  const CuestionariosTab({super.key});

  @override
  State<CuestionariosTab> createState() => _CuestionariosTabState();
}

class _CuestionariosTabState extends State<CuestionariosTab> {
  List<QuizPack> _packs = quizPacks;

  @override
  void initState() {
    super.initState();
    _loadEvaluations();
  }

  Future<void> _loadEvaluations() async {
    final loaded = await Future.wait(quizPacks.map((fallback) async {
      final slug = quizContentSlug(fallback.title);
      try {
        final raw = await ContentUpdateService.loadText(
          'evaluaciones/$slug.json',
          fallbackAssetPath: 'assets/content/evaluaciones/$slug.json',
        );
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return fallback;
        final updated = QuizPack.fromJson(decoded);
        final unique = uniqueQuizQuestions(updated.questions);
        if (updated.title != fallback.title ||
            updated.questions.length != 20 ||
            unique.length != 20) {
          return fallback;
        }
        return updated;
      } catch (error) {
        debugPrint('Se conserva la evaluación ${fallback.title}: $error');
        return fallback;
      }
    }));
    if (mounted) setState(() => _packs = loaded);
  }

  QuizPack? selectedPack;
  int questionIndex = 0;
  int? selectedAnswer;
  int correctAnswers = 0;
  bool answered = false;
  bool showReview = false;
  List<int?> answerHistory = [];

  void _start(QuizPack pack) {
    // Segunda barrera en tiempo de ejecución: ninguna evaluación puede
    // presentar dos veces la misma pregunta, aunque el origen tenga duplicados.
    final questions = uniqueQuizQuestions(pack.questions);
    final safePack = QuizPack(
      title: pack.title,
      description: pack.description,
      questions: questions,
      difficulty: pack.difficulty,
      source: pack.source,
    );

    setState(() {
      selectedPack = safePack;
      questionIndex = 0;
      selectedAnswer = null;
      correctAnswers = 0;
      answered = false;
      showReview = false;
      answerHistory = List<int?>.filled(questions.length, null);
    });
  }

  void _choose(int index) {
    if (answered) return;
    setState(() {
      selectedAnswer = index;
      answered = true;
      answerHistory[questionIndex] = index;
      if (index == selectedPack!.questions[questionIndex].correctIndex) {
        correctAnswers++;
      }
    });
  }

  void _next() {
    if (questionIndex + 1 >= selectedPack!.questions.length) {
      setState(() {
        questionIndex = selectedPack!.questions.length;
      });
    } else {
      setState(() {
        questionIndex++;
        selectedAnswer = null;
        answered = false;
      });
    }
  }

  Widget _buildReviewCard(QuizPack pack, int index) {
    final question = pack.questions[index];
    final selected = answerHistory[index];
    final selectedText = selected == null
        ? 'Sin responder'
        : question.options[selected];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pregunta ${index + 1}: ${question.question}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Tu respuesta: $selectedText'),
            Text('Respuesta correcta: ${question.options[question.correctIndex]}'),
            const SizedBox(height: 8),
            BibleReferenceText(text: question.explanation, contextText: question.explanation),
            const SizedBox(height: 6),
            BibleReferenceText(
              text: 'Lee: ${question.references}',
              contextText: '${question.explanation}\n${question.references}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF14243A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pack = selectedPack;
    if (pack == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Evaluaciones bíblicas', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Selecciona una evaluación. Cada respuesta incluye explicación y referencias bíblicas.'),
          const SizedBox(height: 16),
          for (final item in _packs)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE9DFC8),
                  child: Icon(Icons.quiz, color: Color(0xFF14243A)),
                ),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(item.description + '\n' + item.questions.length.toString() + ' preguntas · ' + item.difficulty + '\n' + item.source),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _start(item),
              ),
            ),
        ],
      );
    }

    if (questionIndex >= pack.questions.length) {
      final percent = (correctAnswers / pack.questions.length * 100).round();
      return ListView(
        key: PageStorageKey<String>('quiz-result-${pack.title}'),
        primary: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          const SizedBox(height: 12),
          const Icon(Icons.emoji_events_outlined, size: 64, color: Color(0xFFD5B46A)),
          const SizedBox(height: 12),
          const Text(
            'Evaluación completada',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(pack.title, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(
            correctAnswers.toString() + ' de ' + pack.questions.length.toString() + ' respuestas correctas',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          Center(child: Text('Resultado: ' + percent.toString() + '%')),
          Center(
            child: TextButton(
              onPressed: () => setState(() => showReview = !showReview),
              child: Text(showReview ? 'Ocultar respuestas' : 'Ver respuestas'),
            ),
          ),
          if (showReview) ...[
            const SizedBox(height: 8),
            for (var index = 0; index < pack.questions.length; index++)
              _buildReviewCard(pack, index),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _start(pack),
            child: const Text('Repetir evaluación'),
          ),
          Center(
            child: TextButton(
              onPressed: () => setState(() => selectedPack = null),
              child: const Text('Volver a evaluaciones'),
            ),
          ),
        ],
      );
    }

    final question = pack.questions[questionIndex];
    final isCorrect = selectedAnswer == question.correctIndex;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(pack.title, style: const TextStyle(fontWeight: FontWeight.bold))),
            Text((questionIndex + 1).toString() + '/' + pack.questions.length.toString()),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: (questionIndex + 1) / pack.questions.length),
        const SizedBox(height: 20),
        Text('Pregunta ' + (questionIndex + 1).toString(), style: const TextStyle(color: Color(0xFF8A6B32), fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(question.question, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        for (var i = 0; i < question.options.length; i++)
          Card(
            color: answered && i == question.correctIndex
                ? const Color(0xFFE3F2E5)
                : answered && i == selectedAnswer && !isCorrect
                    ? const Color(0xFFFCE8E6)
                    : null,
            child: ListTile(
              leading: CircleAvatar(child: Text(String.fromCharCode(65 + i))),
              title: Text(question.options[i]),
              trailing: answered && i == question.correctIndex
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : answered && i == selectedAnswer
                      ? const Icon(Icons.cancel, color: Colors.red)
                      : null,
              onTap: answered ? null : () => _choose(i),
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFEFE9DC),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isCorrect ? '¡Respuesta correcta!' : 'Respuesta incorrecta', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  BibleReferenceText(text: question.explanation, contextText: question.explanation),
                  const SizedBox(height: 8),
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: '${question.explanation}\n${question.references}', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _next,
            child: Text(questionIndex + 1 == pack.questions.length ? 'Ver resultado' : 'Siguiente pregunta'),
          ),
        ],
        TextButton(onPressed: () => setState(() => selectedPack = null), child: const Text('Salir de la evaluación')),
      ],
    );
  }
}

class GuardadosTab extends StatelessWidget {
  const GuardadosTab({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
    valueListenable: SavedStudyStore.saved,
    builder: (context, saved, _) {
      final mainItems = StudyCatalogStore.current
          .where((study) => saved.contains(study.number))
          .toList();
      final defenseIds = saved.where((id) => id.startsWith('D-')).toSet();

      if (saved.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.bookmark_border, size: 58, color: Color(0xFF14243A)),
              SizedBox(height: 14),
              Text('Todavía no tienes estudios guardados',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
              SizedBox(height: 8),
              Text('Abre cualquier estudio y pulsa el marcador para añadirlo aquí.',
                textAlign: TextAlign.center),
            ]),
          ),
        );
      }

      final defenseFuture = defenseIds.isEmpty
          ? Future<List<DefensaDoc>>.value(<DefensaDoc>[])
          : DefensaRepository.loadAll();

      return FutureBuilder<List<DefensaDoc>>(
        future: defenseFuture,
        builder: (context, snapshot) {
          final defenseItems = snapshot.data
                  ?.where((doc) => defenseIds.contains(doc.id))
                  .toList() ??
              <DefensaDoc>[];
          final loadingDefense = defenseIds.isNotEmpty &&
              !snapshot.hasData && !snapshot.hasError;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (mainItems.isNotEmpty) ...[
                const Text('ESTUDIOS BÍBLICOS',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14243A))),
                const SizedBox(height: 8),
                for (final study in mainItems)
                  Card(child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
                    title: Text(study.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(study.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => StudyDetailPage(study: study))),
                    trailing: IconButton(
                      tooltip: 'Quitar de guardados',
                      onPressed: () => SavedStudyStore.toggle(study.number),
                      icon: const Icon(Icons.bookmark_remove_outlined)),
                  )),
              ],
              if (defenseIds.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('DEFENSA DE LA DOCTRINA',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14243A))),
                const SizedBox(height: 8),
                if (loadingDefense)
                  const Padding(padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator())),
                if (snapshot.hasError)
                  const Padding(padding: EdgeInsets.all(12),
                    child: Text('No se pudieron cargar los estudios guardados de Defensa.')),
                for (final doc in defenseItems)
                  Card(child: ListTile(
                    leading: CircleAvatar(child: Text(doc.id.substring(2))),
                    title: Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: const Text('Estudio de Defensa de la doctrina'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => DefensaStudyDetailPage(doc: doc))),
                    trailing: IconButton(
                      tooltip: 'Quitar de guardados',
                      onPressed: () => SavedStudyStore.toggle(doc.id),
                      icon: const Icon(Icons.bookmark_remove_outlined)),
                  )),
              ],
              if (mainItems.isEmpty && defenseItems.isEmpty && !loadingDefense &&
                  !snapshot.hasError)
                const Padding(padding: EdgeInsets.all(20),
                  child: Text('No hay estudios disponibles en esta lista.')),
            ],
          );
        },
      );
    },
  );
}

class FeatureTile extends StatefulWidget {
  const FeatureTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  State<FeatureTile> createState() => _FeatureTileState();
}

class _FeatureTileState extends State<FeatureTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _pressed ? 0.985 : 1,
    duration: const Duration(milliseconds: 130),
    curve: Curves.easeOut,
    child: Card(
      clipBehavior: Clip.antiAlias,
      elevation: _pressed ? 1 : 2,
      child: InkWell(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE9DFC8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              widget.icon,
              color: const Color(0xFF14243A),
              size: 25,
            ),
          ),
          title: Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(widget.subtitle),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 15,
            color: Color(0xFF526174),
          ),
        ),
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
const SectionHeading(this.title, {super.key});

final String title;

@override
Widget build(BuildContext context) => Text(
title,
style: const TextStyle(
fontSize: 19,
fontWeight: FontWeight.bold,
),
);
}

class BrandArtwork extends StatefulWidget {
  const BrandArtwork({super.key});

  @override
  State<BrandArtwork> createState() => _BrandArtworkState();
}

class _BrandArtworkState extends State<BrandArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motionController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat(reverse: true);

  late final Future<Uint8List> _cover = ContentUpdateService.loadBytes(
    'perfil/la-sana-doctrina-portada.png',
    fallbackAssetPath: 'assets/content/perfil/la-sana-doctrina-portada.png',
  );

  late final Future<Uint8List> _profile = ContentUpdateService.loadBytes(
    'perfil/perfil-la-sana-doctrina.png',
    fallbackAssetPath: 'assets/content/perfil/perfil-la-sana-doctrina.png',
  );

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motionController,
    builder: (context, child) {
      final reduceMotion = MediaQuery.of(context).disableAnimations;
      final phase = reduceMotion ? 0.5 : _motionController.value;
      return Transform.translate(
        offset: Offset(0, (phase - 0.5) * 3),
        child: Transform.scale(
          scale: 1 + (phase - 0.5).abs() * 0.018,
          child: child,
        ),
      );
    },
    child: SizedBox(
      width: double.infinity,
      height: 176,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Uint8List>(
              future: _cover,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  );
                }
                return const ColoredBox(
                  color: Color(0xFF081629),
                  child: Center(
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: Color(0xFFD5B46A),
                      size: 48,
                    ),
                  ),
                );
              },
            ),
            Positioned(
              left: 12,
              bottom: 10,
              child: Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Color(0xFFD5B46A),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: FutureBuilder<Uint8List>(
                    future: _profile,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                        );
                      }
                      return const ColoredBox(
                        color: Color(0xFF14243A),
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: Color(0xFFD5B46A),
                          size: 36,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const Color _navy = Color(0xFF14243A);
  static const Color _gold = Color(0xFFD5B46A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandArtwork(),
                SizedBox(height: 14),
                Text(
                  'LA SANA DOCTRINA',
                  style: TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Conociendo más de Dios',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Una herramienta de formación bíblica para estudiar las Escrituras, consultar conceptos teológicos y examinar las enseñanzas a la luz de la Biblia.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const ListTile(
            leading: Icon(Icons.menu_book_outlined, color: _navy),
            title: Text('Contenido'),
            subtitle: Text(
              'Estudios bíblicos, defensa de la doctrina, diccionario teológico y evaluaciones.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.auto_stories_outlined, color: _navy),
            title: Text('Enfoque doctrinal'),
            subtitle: Text(
              'Formación bíblica centrada en la enseñanza de un solo Dios: Padre, Hijo y Espíritu Santo.',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.person_outline, color: _navy),
            title: Text('Proyecto y desarrollo'),
            subtitle: Text('La Sana Doctrina · Darvis Polanco'),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism_outlined, color: _navy),
            title: const Text('Apoyar el proyecto'),
            subtitle: const Text('Contribuciones voluntarias mediante LAFISE o remesa.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DonationsPage()),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.4'),
          ),
          const SizedBox(height: 8),
          const AppUpdateTile(),
          const SizedBox(height: 10),
          if (contentUpdatesEnabled)
            const ContentUpdatesTile(
              startNumber: 2,
            ),
          const Divider(height: 28),
          Card(
            child: ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: _navy),
              title: const Text(
                'Política de privacidad',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Consulta qué información utiliza la aplicación y cómo se gestiona.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PrivacyPolicyPage(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Repositorio y canal de consultas:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SelectableText(
            'https://github.com/Darvispolanco/la-sana-doctrina',
            style: TextStyle(color: _navy),
          ),
        ],
      ),
    );
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  static const Color _navy = Color(0xFF14243A);

  Widget _section(String heading, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(height: 1.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Política de privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'LA SANA DOCTRINA',
            style: TextStyle(
              color: _navy,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Última actualización: 6 de diciembre de 2026',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 18),
          _section(
            '1. Responsable y contacto',
            'Esta política corresponde a la aplicación La Sana Doctrina, un proyecto educativo de formación bíblica desarrollado por Darvis Polanco. Para consultas relacionadas con privacidad, puede utilizarse el canal de incidencias del repositorio público del proyecto: https://github.com/Darvispolanco/la-sana-doctrina/issues. Las consultas publicadas allí pueden ser visibles para otras personas; no incluya contraseñas ni información personal sensible.',
          ),
          _section(
            '2. Cuentas y registro',
            'La versión actual de La Sana Doctrina no ofrece creación de cuentas, inicio de sesión ni perfiles de usuario. La aplicación no solicita nombre, correo electrónico ni número telefónico para utilizar sus funciones principales.',
          ),
          _section(
            '3. Información guardada en el dispositivo',
            'La función Guardados almacena localmente identificadores de los estudios y documentos que el usuario marca como favoritos. Esta información se conserva en el almacenamiento privado de la aplicación mediante SharedPreferences y se utiliza para mostrar la lista de elementos guardados. El código de la aplicación no envía esa lista a un servidor. Los datos locales pueden eliminarse borrando los datos de la aplicación desde los ajustes de Android o desinstalándola.',
          ),
          _section(
            '4. Publicidad y contribuciones voluntarias',
            'La versión actual de La Sana Doctrina no integra publicidad, SDK publicitarios ni seguimiento publicitario. La sección «Apoyar el proyecto» ofrece un enlace externo a LAFISE Digital y un acceso a WhatsApp para coordinar contribuciones mediante remesa. La aplicación no procesa ni almacena pagos, credenciales, datos bancarios o códigos de retiro. Al abrir LAFISE o WhatsApp, el usuario pasa a servicios externos sujetos a sus propios términos y políticas. El número de WhatsApp de contacto se muestra públicamente en la aplicación; al pulsar el botón, WhatsApp recibe el mensaje que el usuario decida enviar. Las contribuciones son voluntarias y nunca son requisito para utilizar las funciones educativas.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de servicios externos para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. La aplicación no conserva información de pagos, donaciones ni códigos de retiro porque no procesa transacciones.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Las conexiones a servicios externos se realizan mediante HTTPS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. No incorpora formularios publicitarios ni herramientas de seguimiento de anuncios. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de GitHub: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los servicios y datos que utilice la aplicación.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}