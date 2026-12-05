import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'update_service.dart';
import 'content_update_service.dart';
import 'content_updates_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dictionary_extra.dart';
import 'dictionary_data.dart';
import 'quiz_data.dart';
import 'study_data.dart';
export 'study_data.dart';
export 'dictionary_data.dart';
export 'quiz_data.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
const bool adsEnabled = bool.fromEnvironment('ENABLE_ADS', defaultValue: true);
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

class _BibleReferenceTextState extends State<BibleReferenceText> {
  static final RegExp _referencePattern = RegExp(
    r'(^|[^A-Za-zÁÉÍÓÚÜÑ])((?:[1-3]\s+)?(?:Génesis|Éxodo|Levítico|Números|Deuteronomio|Josué|Jueces|Rut|'
    r'1\s*Samuel|2\s*Samuel|1\s*Reyes|2\s*Reyes|1\s*Crónicas|2\s*Crónicas|Esdras|Nehemías|Ester|Job|Salmos?|Proverbios|'
    r'Eclesiastés|Cantar de los Cantares|Cantares|Isaías|Jeremías|Lamentaciones|Ezequiel|Daniel|Oseas|Joel|Amós|Abdías|Jonás|'
    r'Miqueas|Nahúm|Habacuc|Sofonías|Hageo|Zacarías|Malaquías|Mateo|Marcos|Lucas|Juan|Hechos|Romanos|'
    r'1\s*Corintios|2\s*Corintios|Gálatas|Efesios|Filipenses|Colosenses|1\s*Tesalonicenses|2\s*Tesalonicenses|'
    r'1\s*Timoteo|2\s*Timoteo|Tito|Filemón|Hebreos|Santiago|1\s*Pedro|2\s*Pedro|1\s*Juan|2\s*Juan|3\s*Juan|Judas|Apocalipsis)'
    r'\s+\d{1,3}:\d{1,3}(?:\s*[-–]\s*\d{1,3})?(?:,\s*\d{1,3}(?:\s*[-–]\s*\d{1,3})?)?)(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  final List<TapGestureRecognizer> _recognizers = [];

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
    for (final match in _referencePattern.allMatches(widget.text)) {
      final prefix = match.group(1)!;
      final referenceStart = match.start + prefix.length;
      if (referenceStart > cursor) {
        spans.add(TextSpan(text: widget.text.substring(cursor, referenceStart)));
      }
      final reference = match.group(2)!;
      final recognizer = TapGestureRecognizer()
        ..onTap = () => showDialog<void>(
          context: context,
          builder: (_) => BiblePassageDialog(
            reference: reference,
            contextText: widget.contextText,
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
    if (cursor < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(cursor)));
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
  static Future<Map<String, dynamic>>? _offlineBible;

  Future<Map<String, dynamic>> _loadBible() => _offlineBible ??= rootBundle
      .loadString('assets/bible/rv1909.json')
      .then((source) => jsonDecode(source) as Map<String, dynamic>);

  String _normalizeBook(String value) => value.toLowerCase()
      .replaceAll('á', 'a').replaceAll('é', 'e').replaceAll('í', 'i')
      .replaceAll('ó', 'o').replaceAll('ú', 'u').replaceAll('ü', 'u').trim();

  Future<String> _readOfflinePassage(String reference) async {
    final bible = await _loadBible();
    final books = (bible['books'] as List<dynamic>).cast<Map<String, dynamic>>();
    final normalized = _normalizeBook(reference);
    Map<String, dynamic>? selectedBook;
    String? passagePart;
    final aliases = <String, String>{
      'salmo': 'Salmos',
      'salmos': 'Salmos',
      'cantar de los cantares': 'Cantares',
      'cantares': 'Cantares',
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

    final location = RegExp(r'^(\d{1,3}):(.+)$').firstMatch(passagePart);
    if (location == null) return 'La referencia no tiene un formato válido.';
    final chapterNo = int.tryParse(location.group(1)!);
    if (chapterNo == null) return 'Capítulo no válido.';

    final chapters =
        (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? chapter;
    for (final item in chapters) {
      if (item['number'] == chapterNo) {
        chapter = item;
        break;
      }
    }
    if (chapter == null) return 'No se encontró ese capítulo en la RV1909.';

    final wanted = <int>{};
    for (final part in location.group(2)!.replaceAll('–', '-').split(',')) {
      final range =
          RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
      if (range == null) continue;
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last >= first && last - first <= 100) {
        for (var number = first; number <= last; number++) {
          wanted.add(number);
        }
      }
    }

    final verses =
        (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected =
        verses.where((verse) => wanted.contains(verse['number'] as int)).toList();
    if (selected.isEmpty) {
      return 'No se encontraron esos versículos en la RV1909.';
    }

    // Los números se usan internamente para localizar el pasaje, pero no se
    // imprimen junto al texto bíblico.
    return selected.map((verse) => verse['text'] as String).join('\n\n');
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
        height: height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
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
                          fontSize: 16,
                          height: 1.75,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (widget.contextText.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: BoxConstraints(maxHeight: height * 0.14),
                padding: const EdgeInsets.all(12),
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
                        'CONTEXTO DEL ESTUDIO',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.contextText,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier<bool>(false);

Future<void> _refreshPrivacyOptionsRequirement() async {
  try {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    privacyOptionsRequired.value =
        status == PrivacyOptionsRequirementStatus.required;
  } catch (error) {
    debugPrint('No se pudo consultar el requisito de opciones de privacidad: $error');
  }
}

Future<bool> _requestAdConsent() async {
  final completer = Completer<bool>();

  Future<void> completeWithAvailableConsent() async {
    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (!completer.isCompleted) completer.complete(canRequest);
    } catch (error) {
      debugPrint('No se pudo comprobar el consentimiento publicitario: $error');
      if (!completer.isCompleted) completer.complete(false);
    }
  }

  ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
    () async {
      try {
        await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null) {
            debugPrint(
              'No se pudo mostrar el formulario de consentimiento: '
              '${formError.errorCode} ${formError.message}',
            );
          }
        });
        await _refreshPrivacyOptionsRequirement();
      } catch (error, stackTrace) {
        debugPrint('Error durante la recopilación del consentimiento: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      await completeWithAvailableConsent();
    },
    (formError) async {
      debugPrint(
        'No se pudo actualizar la información de consentimiento: '
        '${formError.errorCode} ${formError.message}',
      );
      await _refreshPrivacyOptionsRequirement();
      // UMP permite utilizar el estado válido de la sesión anterior
      // si la actualización falla por falta de conexión.
      await completeWithAvailableConsent();
    },
  );

  try {
    return await completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        // Ante un estado incierto no solicitar anuncios; se reintentará
        // en el siguiente inicio de la aplicación.
        debugPrint('Tiempo agotado al actualizar el consentimiento; se omiten anuncios.');
        return false;
      },
    );
  } catch (error, stackTrace) {
    debugPrint('No se pudo completar la comprobación de consentimiento: $error');
    debugPrintStack(stackTrace: stackTrace);
    return false;
  }
}

Future<bool>? _adsInitialization;

Future<bool> _initializeAdsSafely() {
  return _adsInitialization ??= () async {
    // Mantener la interfaz disponible antes de iniciar los SDK publicitarios.
    await Future<void>.delayed(const Duration(seconds: 30));

    try {
      final canRequestAds = await _requestAdConsent();
      if (!canRequestAds) {
        debugPrint('Anuncios omitidos: UMP no autorizó solicitudes publicitarias.');
        return false;
      }

      await MobileAds.instance.initialize();
      debugPrint('UMP verificó el consentimiento y AdMob se inicializó.');
      return true;
    } catch (error, stackTrace) {
      debugPrint('No se pudieron inicializar los anuncios: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }();
}

Future<void> _showPrivacyOptions(BuildContext context) async {
  try {
    await ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) {
        debugPrint(
          'No se pudieron mostrar las opciones de privacidad: '
          '${formError.errorCode} ${formError.message}',
        );
      }
    });
    await _refreshPrivacyOptionsRequirement();
  } catch (error, stackTrace) {
    debugPrint('Error al abrir las opciones de privacidad: $error');
    debugPrintStack(stackTrace: stackTrace);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron abrir las opciones de privacidad.'),
        ),
      );
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mostrar primero la aplicación y comenzar en segundo plano el temporizador
  // único de AdMob. Los widgets de anuncios esperan esta misma inicialización.
  runApp(const SanaDoctrinaApp());

  if (adsEnabled) {
    unawaited(_initializeAdsSafely().then<void>((_) {}));
  }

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
      const SizedBox(height: 12),
      const HomeBannerAd(),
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
leading: CircleAvatar(
backgroundColor: const Color(0xFFE9DFC8),
child: Text(
study.number,
style: const TextStyle(
color: Color(0xFF14243A),
fontWeight: FontWeight.bold,
),
),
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
'ESTUDIO ${study.number}',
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
const SizedBox(height: 22),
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
contextText: section.content,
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
    final values = _terms.map((term) => term.category).toSet().toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || term.category == category;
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
                title: Text(
                  term.term,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(term.category),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.context, style: const TextStyle(fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.definition),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: term.definition + '\n' + term.context,
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w600,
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
              contextText: question.explanation,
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
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: question.explanation, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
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
                    leading: CircleAvatar(child: Text(study.number)),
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

class HomeBannerAd extends StatefulWidget {
const HomeBannerAd({super.key});

@override
State<HomeBannerAd> createState() => _HomeBannerAdState();
}

class _HomeBannerAdState extends State<HomeBannerAd> {
BannerAd? _bannerAd;
bool _isLoaded = false;

// El APK Debug oficial distribuido por CI puede habilitar anuncios reales
// mediante --dart-define=USE_PRODUCTION_ADS=true. Las compilaciones locales
// conservan anuncios de prueba para no generar tráfico publicitario inválido.
static const bool _useProductionAds = bool.fromEnvironment(
  'USE_PRODUCTION_ADS',
  defaultValue: false,
);
static const String _bannerAdUnitId = _useProductionAds
    ? 'ca-app-pub-3642704038738168/1480914570'
    : 'ca-app-pub-3940256099942544/6300978111';

Future<void> _loadBanner() async {
  if (!adsEnabled) return;

  final initialized = await _initializeAdsSafely();
  if (!initialized || !mounted) return;

  try {
    final banner = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (identical(_bannerAd, ad)) {
            _bannerAd = null;
            _isLoaded = false;
          }
          debugPrint('No se pudo cargar el anuncio: $error');
        },
      ),
    );

    _bannerAd = banner;
    await banner.load();
  } catch (error, stackTrace) {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    debugPrint('Se omitió el banner por un error de inicialización: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

@override
void initState() {
super.initState();
_loadBanner();
}

@override
void dispose() {
_bannerAd?.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
if (!_isLoaded || _bannerAd == null) {
return const SizedBox.shrink();
}

return Container(
alignment: Alignment.center,
width: double.infinity,
height: _bannerAd!.size.height.toDouble(),
child: AdWidget(ad: _bannerAd!),
);
}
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
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.0'),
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
          ValueListenableBuilder<bool>(
            valueListenable: privacyOptionsRequired,
            builder: (context, isRequired, child) {
              if (!isRequired) return const SizedBox.shrink();
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.tune_rounded,
                    color: _navy,
                  ),
                  title: const Text(
                    'Opciones de privacidad',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Revisa o modifica tus preferencias de consentimiento publicitario.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showPrivacyOptions(context),
                ),
              );
            },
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
            'Última actualización: 4 de diciembre de 2026',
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
            '4. Publicidad y servicios de Google',
            'La aplicación integra Google Mobile Ads (AdMob) para mostrar anuncios. El SDK de anuncios puede recopilar y compartir automáticamente datos como la dirección IP, interacciones con la aplicación y anuncios, información de diagnóstico y rendimiento, e identificadores del dispositivo o de publicidad. La dirección IP puede utilizarse para estimar una ubicación general. Google trata estos datos para prestar, medir y proteger sus servicios publicitarios, de analítica y prevención del fraude, conforme a sus propias condiciones y políticas. La transmisión de los datos del SDK se cifra en tránsito mediante TLS, según la documentación de Google. La aplicación utiliza también Google User Messaging Platform (UMP) para actualizar la información de consentimiento en cada inicio. Según la región y los mensajes de privacidad configurados en AdMob, UMP puede mostrar formularios y permitir revisar o modificar preferencias. Cuando UMP indica que se requiere un acceso a opciones de privacidad, este aparece en la sección Acerca de. La aplicación solicita anuncios únicamente cuando UMP indica que pueden solicitarse.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de servicios externos para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement. Google Mobile Ads es un servicio de terceros y su tratamiento de datos se rige también por la política de privacidad de Google: https://policies.google.com/privacy.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. Los plazos de conservación de la información tratada por Google se rigen por las políticas y controles de Google.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Google indica que los datos recopilados por Google Mobile Ads se transmiten cifrados mediante TLS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. Google UMP gestiona los formularios y preferencias de consentimiento que correspondan según la configuración de AdMob y la región. La configuración de audiencia, publicidad y consentimiento debe cumplir las normas aplicables de Google Play, Google AdMob y las leyes de los territorios donde se distribuya. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de Google: https://policies.google.com/privacy. Información de Google Mobile Ads para la sección Seguridad de los datos de Google Play: https://developers.google.com/admob/android/privacy/play-data-disclosure.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los SDK, los anuncios, el público objetivo y el formulario Seguridad de los datos.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}
).firstMatch(passagePart);
    if (location == null) return 'La referencia no tiene un formato válido.';
    final chapterNo = int.tryParse(location.group(1)!);
    if (chapterNo == null) return 'Capítulo no válido.';

    final chapters =
        (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? chapter;
    for (final item in chapters) {
      if (item['number'] == chapterNo) {
        chapter = item;
        break;
      }
    }
    if (chapter == null) return 'No se encontró ese capítulo en la RV1909.';

    final wanted = <int>{};
    for (final part in location.group(2)!.replaceAll('–', '-').split(',')) {
      final range =
          RegExp(r'^\\s*(\\d+)\\s*(?:-\\s*(\\d+))?\\s*$').firstMatch(part);
      if (range == null) continue;
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last >= first && last - first <= 100) {
        for (var number = first; number <= last; number++) {
          wanted.add(number);
        }
      }
    }

    final verses =
        (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected =
        verses.where((verse) => wanted.contains(verse['number'] as int)).toList();
    if (selected.isEmpty) {
      return 'No se encontraron esos versículos en la RV1909.';
    }

    // Los números se usan internamente para localizar el pasaje, pero no se
    // imprimen junto al texto bíblico.
    return selected.map((verse) => verse['text'] as String).join('\\n\\n');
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
        height: height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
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
                          fontSize: 16,
                          height: 1.75,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (widget.contextText.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: BoxConstraints(maxHeight: height * 0.14),
                padding: const EdgeInsets.all(12),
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
                        'CONTEXTO DEL ESTUDIO',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.contextText,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier<bool>(false);

Future<void> _refreshPrivacyOptionsRequirement() async {
  try {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    privacyOptionsRequired.value =
        status == PrivacyOptionsRequirementStatus.required;
  } catch (error) {
    debugPrint('No se pudo consultar el requisito de opciones de privacidad: $error');
  }
}

Future<bool> _requestAdConsent() async {
  final completer = Completer<bool>();

  Future<void> completeWithAvailableConsent() async {
    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (!completer.isCompleted) completer.complete(canRequest);
    } catch (error) {
      debugPrint('No se pudo comprobar el consentimiento publicitario: $error');
      if (!completer.isCompleted) completer.complete(false);
    }
  }

  ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
    () async {
      try {
        await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null) {
            debugPrint(
              'No se pudo mostrar el formulario de consentimiento: '
              '${formError.errorCode} ${formError.message}',
            );
          }
        });
        await _refreshPrivacyOptionsRequirement();
      } catch (error, stackTrace) {
        debugPrint('Error durante la recopilación del consentimiento: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      await completeWithAvailableConsent();
    },
    (formError) async {
      debugPrint(
        'No se pudo actualizar la información de consentimiento: '
        '${formError.errorCode} ${formError.message}',
      );
      await _refreshPrivacyOptionsRequirement();
      // UMP permite utilizar el estado válido de la sesión anterior
      // si la actualización falla por falta de conexión.
      await completeWithAvailableConsent();
    },
  );

  try {
    return await completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        // Ante un estado incierto no solicitar anuncios; se reintentará
        // en el siguiente inicio de la aplicación.
        debugPrint('Tiempo agotado al actualizar el consentimiento; se omiten anuncios.');
        return false;
      },
    );
  } catch (error, stackTrace) {
    debugPrint('No se pudo completar la comprobación de consentimiento: $error');
    debugPrintStack(stackTrace: stackTrace);
    return false;
  }
}

Future<bool>? _adsInitialization;

Future<bool> _initializeAdsSafely() {
  return _adsInitialization ??= () async {
    // Mantener la interfaz disponible antes de iniciar los SDK publicitarios.
    await Future<void>.delayed(const Duration(seconds: 30));

    try {
      final canRequestAds = await _requestAdConsent();
      if (!canRequestAds) {
        debugPrint('Anuncios omitidos: UMP no autorizó solicitudes publicitarias.');
        return false;
      }

      await MobileAds.instance.initialize();
      debugPrint('UMP verificó el consentimiento y AdMob se inicializó.');
      return true;
    } catch (error, stackTrace) {
      debugPrint('No se pudieron inicializar los anuncios: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }();
}

Future<void> _showPrivacyOptions(BuildContext context) async {
  try {
    await ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) {
        debugPrint(
          'No se pudieron mostrar las opciones de privacidad: '
          '${formError.errorCode} ${formError.message}',
        );
      }
    });
    await _refreshPrivacyOptionsRequirement();
  } catch (error, stackTrace) {
    debugPrint('Error al abrir las opciones de privacidad: $error');
    debugPrintStack(stackTrace: stackTrace);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron abrir las opciones de privacidad.'),
        ),
      );
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mostrar primero la aplicación y comenzar en segundo plano el temporizador
  // único de AdMob. Los widgets de anuncios esperan esta misma inicialización.
  runApp(const SanaDoctrinaApp());

  if (adsEnabled) {
    unawaited(_initializeAdsSafely().then<void>((_) {}));
  }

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
      const SizedBox(height: 12),
      const HomeBannerAd(),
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
leading: CircleAvatar(
backgroundColor: const Color(0xFFE9DFC8),
child: Text(
study.number,
style: const TextStyle(
color: Color(0xFF14243A),
fontWeight: FontWeight.bold,
),
),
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
'ESTUDIO ${study.number}',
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
const SizedBox(height: 22),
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
contextText: section.content,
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
    final values = _terms.map((term) => term.category).toSet().toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || term.category == category;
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
                title: Text(
                  term.term,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(term.category),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.context, style: const TextStyle(fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.definition),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: term.definition + '\n' + term.context,
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w600,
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
        widgets.add(BibleReferenceText(text: paragraph, contextText: paragraph, style: const TextStyle(fontSize: 15, height: 1.6)));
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
              contextText: question.explanation,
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
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: question.explanation, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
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
                    leading: CircleAvatar(child: Text(study.number)),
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

class HomeBannerAd extends StatefulWidget {
const HomeBannerAd({super.key});

@override
State<HomeBannerAd> createState() => _HomeBannerAdState();
}

class _HomeBannerAdState extends State<HomeBannerAd> {
BannerAd? _bannerAd;
bool _isLoaded = false;

// El APK Debug oficial distribuido por CI puede habilitar anuncios reales
// mediante --dart-define=USE_PRODUCTION_ADS=true. Las compilaciones locales
// conservan anuncios de prueba para no generar tráfico publicitario inválido.
static const bool _useProductionAds = bool.fromEnvironment(
  'USE_PRODUCTION_ADS',
  defaultValue: false,
);
static const String _bannerAdUnitId = _useProductionAds
    ? 'ca-app-pub-3642704038738168/1480914570'
    : 'ca-app-pub-3940256099942544/6300978111';

Future<void> _loadBanner() async {
  if (!adsEnabled) return;

  final initialized = await _initializeAdsSafely();
  if (!initialized || !mounted) return;

  try {
    final banner = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (identical(_bannerAd, ad)) {
            _bannerAd = null;
            _isLoaded = false;
          }
          debugPrint('No se pudo cargar el anuncio: $error');
        },
      ),
    );

    _bannerAd = banner;
    await banner.load();
  } catch (error, stackTrace) {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    debugPrint('Se omitió el banner por un error de inicialización: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

@override
void initState() {
super.initState();
_loadBanner();
}

@override
void dispose() {
_bannerAd?.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
if (!_isLoaded || _bannerAd == null) {
return const SizedBox.shrink();
}

return Container(
alignment: Alignment.center,
width: double.infinity,
height: _bannerAd!.size.height.toDouble(),
child: AdWidget(ad: _bannerAd!),
);
}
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
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.0'),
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
          ValueListenableBuilder<bool>(
            valueListenable: privacyOptionsRequired,
            builder: (context, isRequired, child) {
              if (!isRequired) return const SizedBox.shrink();
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.tune_rounded,
                    color: _navy,
                  ),
                  title: const Text(
                    'Opciones de privacidad',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Revisa o modifica tus preferencias de consentimiento publicitario.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showPrivacyOptions(context),
                ),
              );
            },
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
            'Última actualización: 4 de diciembre de 2026',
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
            '4. Publicidad y servicios de Google',
            'La aplicación integra Google Mobile Ads (AdMob) para mostrar anuncios. El SDK de anuncios puede recopilar y compartir automáticamente datos como la dirección IP, interacciones con la aplicación y anuncios, información de diagnóstico y rendimiento, e identificadores del dispositivo o de publicidad. La dirección IP puede utilizarse para estimar una ubicación general. Google trata estos datos para prestar, medir y proteger sus servicios publicitarios, de analítica y prevención del fraude, conforme a sus propias condiciones y políticas. La transmisión de los datos del SDK se cifra en tránsito mediante TLS, según la documentación de Google. La aplicación utiliza también Google User Messaging Platform (UMP) para actualizar la información de consentimiento en cada inicio. Según la región y los mensajes de privacidad configurados en AdMob, UMP puede mostrar formularios y permitir revisar o modificar preferencias. Cuando UMP indica que se requiere un acceso a opciones de privacidad, este aparece en la sección Acerca de. La aplicación solicita anuncios únicamente cuando UMP indica que pueden solicitarse.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de BibleGateway para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement. Google Mobile Ads es un servicio de terceros y su tratamiento de datos se rige también por la política de privacidad de Google: https://policies.google.com/privacy.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. Los plazos de conservación de la información tratada por Google se rigen por las políticas y controles de Google.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Google indica que los datos recopilados por Google Mobile Ads se transmiten cifrados mediante TLS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. Google UMP gestiona los formularios y preferencias de consentimiento que correspondan según la configuración de AdMob y la región. La configuración de audiencia, publicidad y consentimiento debe cumplir las normas aplicables de Google Play, Google AdMob y las leyes de los territorios donde se distribuya. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de Google: https://policies.google.com/privacy. Información de Google Mobile Ads para la sección Seguridad de los datos de Google Play: https://developers.google.com/admob/android/privacy/play-data-disclosure.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los SDK, los anuncios, el público objetivo y el formulario Seguridad de los datos.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}
).firstMatch(part);
      if (range == null) continue;
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last >= first && last - first <= 100) {
        for (var number = first; number <= last; number++) {
          wanted.add(number);
        }
      }
    }

    final verses =
        (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected =
        verses.where((verse) => wanted.contains(verse['number'] as int)).toList();
    if (selected.isEmpty) {
      return 'No se encontraron esos versículos en la RV1909.';
    }

    // Los números se usan internamente para localizar el pasaje, pero no se
    // imprimen junto al texto bíblico.
    return selected.map((verse) => verse['text'] as String).join('\\n\\n');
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
        height: height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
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
                          fontSize: 16,
                          height: 1.75,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (widget.contextText.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: BoxConstraints(maxHeight: height * 0.14),
                padding: const EdgeInsets.all(12),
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
                        'CONTEXTO DEL ESTUDIO',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.contextText,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier<bool>(false);

Future<void> _refreshPrivacyOptionsRequirement() async {
  try {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    privacyOptionsRequired.value =
        status == PrivacyOptionsRequirementStatus.required;
  } catch (error) {
    debugPrint('No se pudo consultar el requisito de opciones de privacidad: $error');
  }
}

Future<bool> _requestAdConsent() async {
  final completer = Completer<bool>();

  Future<void> completeWithAvailableConsent() async {
    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (!completer.isCompleted) completer.complete(canRequest);
    } catch (error) {
      debugPrint('No se pudo comprobar el consentimiento publicitario: $error');
      if (!completer.isCompleted) completer.complete(false);
    }
  }

  ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
    () async {
      try {
        await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null) {
            debugPrint(
              'No se pudo mostrar el formulario de consentimiento: '
              '${formError.errorCode} ${formError.message}',
            );
          }
        });
        await _refreshPrivacyOptionsRequirement();
      } catch (error, stackTrace) {
        debugPrint('Error durante la recopilación del consentimiento: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      await completeWithAvailableConsent();
    },
    (formError) async {
      debugPrint(
        'No se pudo actualizar la información de consentimiento: '
        '${formError.errorCode} ${formError.message}',
      );
      await _refreshPrivacyOptionsRequirement();
      // UMP permite utilizar el estado válido de la sesión anterior
      // si la actualización falla por falta de conexión.
      await completeWithAvailableConsent();
    },
  );

  try {
    return await completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        // Ante un estado incierto no solicitar anuncios; se reintentará
        // en el siguiente inicio de la aplicación.
        debugPrint('Tiempo agotado al actualizar el consentimiento; se omiten anuncios.');
        return false;
      },
    );
  } catch (error, stackTrace) {
    debugPrint('No se pudo completar la comprobación de consentimiento: $error');
    debugPrintStack(stackTrace: stackTrace);
    return false;
  }
}

Future<bool>? _adsInitialization;

Future<bool> _initializeAdsSafely() {
  return _adsInitialization ??= () async {
    // Mantener la interfaz disponible antes de iniciar los SDK publicitarios.
    await Future<void>.delayed(const Duration(seconds: 30));

    try {
      final canRequestAds = await _requestAdConsent();
      if (!canRequestAds) {
        debugPrint('Anuncios omitidos: UMP no autorizó solicitudes publicitarias.');
        return false;
      }

      await MobileAds.instance.initialize();
      debugPrint('UMP verificó el consentimiento y AdMob se inicializó.');
      return true;
    } catch (error, stackTrace) {
      debugPrint('No se pudieron inicializar los anuncios: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }();
}

Future<void> _showPrivacyOptions(BuildContext context) async {
  try {
    await ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) {
        debugPrint(
          'No se pudieron mostrar las opciones de privacidad: '
          '${formError.errorCode} ${formError.message}',
        );
      }
    });
    await _refreshPrivacyOptionsRequirement();
  } catch (error, stackTrace) {
    debugPrint('Error al abrir las opciones de privacidad: $error');
    debugPrintStack(stackTrace: stackTrace);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron abrir las opciones de privacidad.'),
        ),
      );
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mostrar primero la aplicación y comenzar en segundo plano el temporizador
  // único de AdMob. Los widgets de anuncios esperan esta misma inicialización.
  runApp(const SanaDoctrinaApp());

  if (adsEnabled) {
    unawaited(_initializeAdsSafely().then<void>((_) {}));
  }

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
      const SizedBox(height: 12),
      const HomeBannerAd(),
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
leading: CircleAvatar(
backgroundColor: const Color(0xFFE9DFC8),
child: Text(
study.number,
style: const TextStyle(
color: Color(0xFF14243A),
fontWeight: FontWeight.bold,
),
),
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
'ESTUDIO ${study.number}',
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
const SizedBox(height: 22),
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
contextText: section.content,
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
    final values = _terms.map((term) => term.category).toSet().toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || term.category == category;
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
                title: Text(
                  term.term,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(term.category),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.context, style: const TextStyle(fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.definition),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: term.definition + '\n' + term.context,
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w600,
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
        widgets.add(BibleReferenceText(text: paragraph, contextText: paragraph, style: const TextStyle(fontSize: 15, height: 1.6)));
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
              contextText: question.explanation,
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
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: question.explanation, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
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
                    leading: CircleAvatar(child: Text(study.number)),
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

class HomeBannerAd extends StatefulWidget {
const HomeBannerAd({super.key});

@override
State<HomeBannerAd> createState() => _HomeBannerAdState();
}

class _HomeBannerAdState extends State<HomeBannerAd> {
BannerAd? _bannerAd;
bool _isLoaded = false;

// El APK Debug oficial distribuido por CI puede habilitar anuncios reales
// mediante --dart-define=USE_PRODUCTION_ADS=true. Las compilaciones locales
// conservan anuncios de prueba para no generar tráfico publicitario inválido.
static const bool _useProductionAds = bool.fromEnvironment(
  'USE_PRODUCTION_ADS',
  defaultValue: false,
);
static const String _bannerAdUnitId = _useProductionAds
    ? 'ca-app-pub-3642704038738168/1480914570'
    : 'ca-app-pub-3940256099942544/6300978111';

Future<void> _loadBanner() async {
  if (!adsEnabled) return;

  final initialized = await _initializeAdsSafely();
  if (!initialized || !mounted) return;

  try {
    final banner = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (identical(_bannerAd, ad)) {
            _bannerAd = null;
            _isLoaded = false;
          }
          debugPrint('No se pudo cargar el anuncio: $error');
        },
      ),
    );

    _bannerAd = banner;
    await banner.load();
  } catch (error, stackTrace) {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    debugPrint('Se omitió el banner por un error de inicialización: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

@override
void initState() {
super.initState();
_loadBanner();
}

@override
void dispose() {
_bannerAd?.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
if (!_isLoaded || _bannerAd == null) {
return const SizedBox.shrink();
}

return Container(
alignment: Alignment.center,
width: double.infinity,
height: _bannerAd!.size.height.toDouble(),
child: AdWidget(ad: _bannerAd!),
);
}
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
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.0'),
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
          ValueListenableBuilder<bool>(
            valueListenable: privacyOptionsRequired,
            builder: (context, isRequired, child) {
              if (!isRequired) return const SizedBox.shrink();
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.tune_rounded,
                    color: _navy,
                  ),
                  title: const Text(
                    'Opciones de privacidad',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Revisa o modifica tus preferencias de consentimiento publicitario.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showPrivacyOptions(context),
                ),
              );
            },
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
            'Última actualización: 4 de diciembre de 2026',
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
            '4. Publicidad y servicios de Google',
            'La aplicación integra Google Mobile Ads (AdMob) para mostrar anuncios. El SDK de anuncios puede recopilar y compartir automáticamente datos como la dirección IP, interacciones con la aplicación y anuncios, información de diagnóstico y rendimiento, e identificadores del dispositivo o de publicidad. La dirección IP puede utilizarse para estimar una ubicación general. Google trata estos datos para prestar, medir y proteger sus servicios publicitarios, de analítica y prevención del fraude, conforme a sus propias condiciones y políticas. La transmisión de los datos del SDK se cifra en tránsito mediante TLS, según la documentación de Google. La aplicación utiliza también Google User Messaging Platform (UMP) para actualizar la información de consentimiento en cada inicio. Según la región y los mensajes de privacidad configurados en AdMob, UMP puede mostrar formularios y permitir revisar o modificar preferencias. Cuando UMP indica que se requiere un acceso a opciones de privacidad, este aparece en la sección Acerca de. La aplicación solicita anuncios únicamente cuando UMP indica que pueden solicitarse.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de BibleGateway para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement. Google Mobile Ads es un servicio de terceros y su tratamiento de datos se rige también por la política de privacidad de Google: https://policies.google.com/privacy.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. Los plazos de conservación de la información tratada por Google se rigen por las políticas y controles de Google.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Google indica que los datos recopilados por Google Mobile Ads se transmiten cifrados mediante TLS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. Google UMP gestiona los formularios y preferencias de consentimiento que correspondan según la configuración de AdMob y la región. La configuración de audiencia, publicidad y consentimiento debe cumplir las normas aplicables de Google Play, Google AdMob y las leyes de los territorios donde se distribuya. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de Google: https://policies.google.com/privacy. Información de Google Mobile Ads para la sección Seguridad de los datos de Google Play: https://developers.google.com/admob/android/privacy/play-data-disclosure.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los SDK, los anuncios, el público objetivo y el formulario Seguridad de los datos.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}
).firstMatch(passagePart);
    if (location == null) return 'La referencia no tiene un formato válido.';
    final chapterNo = int.tryParse(location.group(1)!);
    if (chapterNo == null) return 'Capítulo no válido.';

    final chapters =
        (selectedBook['chapters'] as List<dynamic>).cast<Map<String, dynamic>>();
    Map<String, dynamic>? chapter;
    for (final item in chapters) {
      if (item['number'] == chapterNo) {
        chapter = item;
        break;
      }
    }
    if (chapter == null) return 'No se encontró ese capítulo en la RV1909.';

    final wanted = <int>{};
    for (final part in location.group(2)!.replaceAll('–', '-').split(',')) {
      final range =
          RegExp(r'^\\s*(\\d+)\\s*(?:-\\s*(\\d+))?\\s*$').firstMatch(part);
      if (range == null) continue;
      final first = int.parse(range.group(1)!);
      final last = int.tryParse(range.group(2) ?? '') ?? first;
      if (last >= first && last - first <= 100) {
        for (var number = first; number <= last; number++) {
          wanted.add(number);
        }
      }
    }

    final verses =
        (chapter['verses'] as List<dynamic>).cast<Map<String, dynamic>>();
    final selected =
        verses.where((verse) => wanted.contains(verse['number'] as int)).toList();
    if (selected.isEmpty) {
      return 'No se encontraron esos versículos en la RV1909.';
    }

    // Los números se usan internamente para localizar el pasaje, pero no se
    // imprimen junto al texto bíblico.
    return selected.map((verse) => verse['text'] as String).join('\\n\\n');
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
        height: height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE9DC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'REINA-VALERA 1909 · BIBLIA SIN CONEXIÓN',
                style: TextStyle(
                  color: Color(0xFF14243A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .35,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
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
                          fontSize: 16,
                          height: 1.75,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (widget.contextText.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: BoxConstraints(maxHeight: height * 0.14),
                padding: const EdgeInsets.all(12),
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
                        'CONTEXTO DEL ESTUDIO',
                        style: TextStyle(
                          color: Color(0xFF14243A),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.contextText,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier<bool>(false);

Future<void> _refreshPrivacyOptionsRequirement() async {
  try {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    privacyOptionsRequired.value =
        status == PrivacyOptionsRequirementStatus.required;
  } catch (error) {
    debugPrint('No se pudo consultar el requisito de opciones de privacidad: $error');
  }
}

Future<bool> _requestAdConsent() async {
  final completer = Completer<bool>();

  Future<void> completeWithAvailableConsent() async {
    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (!completer.isCompleted) completer.complete(canRequest);
    } catch (error) {
      debugPrint('No se pudo comprobar el consentimiento publicitario: $error');
      if (!completer.isCompleted) completer.complete(false);
    }
  }

  ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
    () async {
      try {
        await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null) {
            debugPrint(
              'No se pudo mostrar el formulario de consentimiento: '
              '${formError.errorCode} ${formError.message}',
            );
          }
        });
        await _refreshPrivacyOptionsRequirement();
      } catch (error, stackTrace) {
        debugPrint('Error durante la recopilación del consentimiento: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      await completeWithAvailableConsent();
    },
    (formError) async {
      debugPrint(
        'No se pudo actualizar la información de consentimiento: '
        '${formError.errorCode} ${formError.message}',
      );
      await _refreshPrivacyOptionsRequirement();
      // UMP permite utilizar el estado válido de la sesión anterior
      // si la actualización falla por falta de conexión.
      await completeWithAvailableConsent();
    },
  );

  try {
    return await completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        // Ante un estado incierto no solicitar anuncios; se reintentará
        // en el siguiente inicio de la aplicación.
        debugPrint('Tiempo agotado al actualizar el consentimiento; se omiten anuncios.');
        return false;
      },
    );
  } catch (error, stackTrace) {
    debugPrint('No se pudo completar la comprobación de consentimiento: $error');
    debugPrintStack(stackTrace: stackTrace);
    return false;
  }
}

Future<bool>? _adsInitialization;

Future<bool> _initializeAdsSafely() {
  return _adsInitialization ??= () async {
    // Mantener la interfaz disponible antes de iniciar los SDK publicitarios.
    await Future<void>.delayed(const Duration(seconds: 30));

    try {
      final canRequestAds = await _requestAdConsent();
      if (!canRequestAds) {
        debugPrint('Anuncios omitidos: UMP no autorizó solicitudes publicitarias.');
        return false;
      }

      await MobileAds.instance.initialize();
      debugPrint('UMP verificó el consentimiento y AdMob se inicializó.');
      return true;
    } catch (error, stackTrace) {
      debugPrint('No se pudieron inicializar los anuncios: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }();
}

Future<void> _showPrivacyOptions(BuildContext context) async {
  try {
    await ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) {
        debugPrint(
          'No se pudieron mostrar las opciones de privacidad: '
          '${formError.errorCode} ${formError.message}',
        );
      }
    });
    await _refreshPrivacyOptionsRequirement();
  } catch (error, stackTrace) {
    debugPrint('Error al abrir las opciones de privacidad: $error');
    debugPrintStack(stackTrace: stackTrace);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron abrir las opciones de privacidad.'),
        ),
      );
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Mostrar primero la aplicación y comenzar en segundo plano el temporizador
  // único de AdMob. Los widgets de anuncios esperan esta misma inicialización.
  runApp(const SanaDoctrinaApp());

  if (adsEnabled) {
    unawaited(_initializeAdsSafely().then<void>((_) {}));
  }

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
      const SizedBox(height: 12),
      const HomeBannerAd(),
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
leading: CircleAvatar(
backgroundColor: const Color(0xFFE9DFC8),
child: Text(
study.number,
style: const TextStyle(
color: Color(0xFF14243A),
fontWeight: FontWeight.bold,
),
),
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
'ESTUDIO ${study.number}',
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
const SizedBox(height: 22),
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
contextText: section.content,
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
    final values = _terms.map((term) => term.category).toSet().toList()
      ..sort();
    return ['Todas', ...values];
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _dictionarySortKey(query.trim());
    final filtered = _terms.where((term) {
      final matchesCategory = category == 'Todas' || term.category == category;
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
                title: Text(
                  term.term,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(term.category),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BibleReferenceText(text: term.definition, contextText: term.context, style: const TextStyle(fontSize: 14, height: 1.55)), 
                        if (term.context.isNotEmpty || baseDictionaryContexts.containsKey(term.term)) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Contexto en los estudios',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          BibleReferenceText(text: term.context.isNotEmpty ? term.context : baseDictionaryContexts[term.term]!, contextText: term.definition),
                        ],
                        const SizedBox(height: 9),
                        BibleReferenceText(
                          text: 'Referencias bíblicas: ' + term.references,
                          contextText: term.definition + '\n' + term.context,
                          style: const TextStyle(
                            color: Color(0xFF14243A),
                            fontWeight: FontWeight.w600,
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
        widgets.add(BibleReferenceText(text: paragraph, contextText: paragraph, style: const TextStyle(fontSize: 15, height: 1.6)));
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
              contextText: question.explanation,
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
                  BibleReferenceText(text: 'Lee: ' + question.references, contextText: question.explanation, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF14243A))),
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
                    leading: CircleAvatar(child: Text(study.number)),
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

class HomeBannerAd extends StatefulWidget {
const HomeBannerAd({super.key});

@override
State<HomeBannerAd> createState() => _HomeBannerAdState();
}

class _HomeBannerAdState extends State<HomeBannerAd> {
BannerAd? _bannerAd;
bool _isLoaded = false;

// El APK Debug oficial distribuido por CI puede habilitar anuncios reales
// mediante --dart-define=USE_PRODUCTION_ADS=true. Las compilaciones locales
// conservan anuncios de prueba para no generar tráfico publicitario inválido.
static const bool _useProductionAds = bool.fromEnvironment(
  'USE_PRODUCTION_ADS',
  defaultValue: false,
);
static const String _bannerAdUnitId = _useProductionAds
    ? 'ca-app-pub-3642704038738168/1480914570'
    : 'ca-app-pub-3940256099942544/6300978111';

Future<void> _loadBanner() async {
  if (!adsEnabled) return;

  final initialized = await _initializeAdsSafely();
  if (!initialized || !mounted) return;

  try {
    final banner = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (identical(_bannerAd, ad)) {
            _bannerAd = null;
            _isLoaded = false;
          }
          debugPrint('No se pudo cargar el anuncio: $error');
        },
      ),
    );

    _bannerAd = banner;
    await banner.load();
  } catch (error, stackTrace) {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    debugPrint('Se omitió el banner por un error de inicialización: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

@override
void initState() {
super.initState();
_loadBanner();
}

@override
void dispose() {
_bannerAd?.dispose();
super.dispose();
}

@override
Widget build(BuildContext context) {
if (!_isLoaded || _bannerAd == null) {
return const SizedBox.shrink();
}

return Container(
alignment: Alignment.center,
width: double.infinity,
height: _bannerAd!.size.height.toDouble(),
child: AdWidget(ad: _bannerAd!),
);
}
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
          const ListTile(
            leading: Icon(Icons.info_outline, color: _navy),
            title: Text('Versión'),
            subtitle: Text('0.1.0'),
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
          ValueListenableBuilder<bool>(
            valueListenable: privacyOptionsRequired,
            builder: (context, isRequired, child) {
              if (!isRequired) return const SizedBox.shrink();
              return Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.tune_rounded,
                    color: _navy,
                  ),
                  title: const Text(
                    'Opciones de privacidad',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Revisa o modifica tus preferencias de consentimiento publicitario.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showPrivacyOptions(context),
                ),
              );
            },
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
            'Última actualización: 4 de diciembre de 2026',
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
            '4. Publicidad y servicios de Google',
            'La aplicación integra Google Mobile Ads (AdMob) para mostrar anuncios. El SDK de anuncios puede recopilar y compartir automáticamente datos como la dirección IP, interacciones con la aplicación y anuncios, información de diagnóstico y rendimiento, e identificadores del dispositivo o de publicidad. La dirección IP puede utilizarse para estimar una ubicación general. Google trata estos datos para prestar, medir y proteger sus servicios publicitarios, de analítica y prevención del fraude, conforme a sus propias condiciones y políticas. La transmisión de los datos del SDK se cifra en tránsito mediante TLS, según la documentación de Google. La aplicación utiliza también Google User Messaging Platform (UMP) para actualizar la información de consentimiento en cada inicio. Según la región y los mensajes de privacidad configurados en AdMob, UMP puede mostrar formularios y permitir revisar o modificar preferencias. Cuando UMP indica que se requiere un acceso a opciones de privacidad, este aparece en la sección Acerca de. La aplicación solicita anuncios únicamente cuando UMP indica que pueden solicitarse.',
          ),
          _section(
            '5. Información que la aplicación no solicita',
            'La aplicación no incorpora funciones de registro de cuentas ni solicita al usuario acceso a sus contactos, cámara, micrófono o fotografías para ofrecer sus funciones principales. No se integra un servicio propio de analítica ni un sistema propio de perfiles de usuario en esta versión.',
          ),
          _section(
            '6. Conexión a Internet y terceros',
            'La lectura bíblica utiliza la Reina-Valera 1909 de dominio público, incluida dentro del APK y disponible sin conexión; la aplicación no incorpora una Biblia en línea ni depende de BibleGateway para mostrar pasajes. El resto del contenido incluido también conserva una copia local. Cuando hay Internet, la aplicación puede comprobar actualizaciones de contenido para estudios, Defensa de la doctrina, evaluaciones, diccionario y recursos de perfil contemplados por la versión instalada. Cada recurso se descarga individualmente, se valida mediante tamaño y SHA-256 y se guarda en el almacenamiento privado de la aplicación; no se entrega como archivo suelto en la carpeta Descargas. La aplicación utiliza esa copia al volver a cargar el contenido y conserva el recurso integrado como respaldo sin conexión. En la versión APK, la función «Actualizar aplicación» consulta la API pública de GitHub para comprobar si existe una versión nueva. Esa solicitud puede transmitir a GitHub la dirección IP y datos técnicos habituales de conexión. Si el usuario elige actualizar, la aplicación descarga el APK y un archivo de verificación desde los activos de una publicación del repositorio público. Las solicitudes de contenido pueden transmitir a GitHub Pages la dirección IP y datos técnicos habituales de conexión. No se envían los estudios guardados ni el contenido personal del dispositivo. GitHub trata los datos de sus servicios conforme a su política de privacidad: https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement. Google Mobile Ads es un servicio de terceros y su tratamiento de datos se rige también por la política de privacidad de Google: https://policies.google.com/privacy.',
          ),
          _section(
            '7. Conservación y eliminación',
            'Los identificadores de elementos guardados permanecen en el dispositivo hasta que el usuario los quite de Guardados, borre los datos de la aplicación o la desinstale. La aplicación no mantiene cuentas ni una base de datos propia en servidores. Los plazos de conservación de la información tratada por Google se rigen por las políticas y controles de Google.',
          ),
          _section(
            '8. Seguridad',
            'Los datos de Guardados se almacenan en el espacio privado de la aplicación en el dispositivo. La aplicación no transmite esa lista a un servidor propio. Google indica que los datos recopilados por Google Mobile Ads se transmiten cifrados mediante TLS. Ningún método de almacenamiento o transmisión puede garantizar seguridad absoluta.',
          ),
          _section(
            '9. Privacidad de menores',
            'La aplicación no solicita datos personales para crear una cuenta. Google UMP gestiona los formularios y preferencias de consentimiento que correspondan según la configuración de AdMob y la región. La configuración de audiencia, publicidad y consentimiento debe cumplir las normas aplicables de Google Play, Google AdMob y las leyes de los territorios donde se distribuya. La información de esta política se actualizará si cambia el público objetivo o el tratamiento de datos.',
          ),
          _section(
            '10. Cambios en esta política',
            'Esta política puede actualizarse cuando cambien las funciones de la aplicación, los SDK integrados o los requisitos legales y de las plataformas. La fecha de actualización aparecerá al comienzo del documento.',
          ),
          _section(
            '11. Documentación de terceros',
            'Política de privacidad de Google: https://policies.google.com/privacy. Información de Google Mobile Ads para la sección Seguridad de los datos de Google Play: https://developers.google.com/admob/android/privacy/play-data-disclosure.',
          ),
          const Divider(),
          const Text(
            'Esta política describe la versión actual del proyecto. Antes de la publicación en Google Play, el responsable debe verificar que coincida con la configuración final de los SDK, los anuncios, el público objetivo y el formulario Seguridad de los datos.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}
