import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reproduce el contenido mediante el motor de síntesis de voz instalado
/// en el dispositivo. No descarga ni almacena archivos de audio.
class TtsReaderControls extends StatefulWidget {
  const TtsReaderControls({
    super.key,
    required this.text,
  });

  final String text;

  @override
  State<TtsReaderControls> createState() => _TtsReaderControlsState();
}

enum _ReaderStatus { idle, speaking, paused, error }

class _TtsReaderControlsState extends State<TtsReaderControls> with AutomaticKeepAliveClientMixin<TtsReaderControls> {
  @override
  bool get wantKeepAlive => true;

  static const _navy = Color(0xFF14243A);
  static const _gold = Color(0xFFD5B46A);

  final FlutterTts _tts = FlutterTts();
  final ScrollController _previewScrollController = ScrollController();
  final GlobalKey _activeWordKey = GlobalKey();
  final List<GlobalKey> _chunkKeys = [];
  List<String> _chunks = [];
  int _chunkIndex = 0;
  int _maxInputLength = 3000;
  int _resumeOffset = 0;
  int _currentWordStart = -1;
  int _currentWordEnd = -1;
  bool _starting = false;
  bool _paused = false;
  bool _stopped = false;
  bool _initialized = false;
  _ReaderStatus _status = _ReaderStatus.idle;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _prepareReader();
  }

  Future<void> _prepareReader() async {
    try {
      var language = 'es-ES';
      try {
        final available = await _tts.isLanguageAvailable(language);
        if (available != true) {
          language = 'es-US';
          final fallbackAvailable = await _tts.isLanguageAvailable(language);
          if (fallbackAvailable != true) language = 'es';
        }
      } catch (_) {
        // Algunos motores no implementan la consulta de disponibilidad.
      }
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      final dynamic reportedLimit = await _tts.getMaxSpeechInputLength;
      if (reportedLimit is int && reportedLimit > 500) {
        _maxInputLength = reportedLimit - 100;
      }

      _tts.setStartHandler(() {
        if (mounted && !_paused) {
          setState(() => _status = _ReaderStatus.speaking);
        }
      });
      _tts.setPauseHandler(() {
        if (mounted) setState(() => _status = _ReaderStatus.paused);
      });
      _tts.setContinueHandler(() {
        if (mounted) setState(() => _status = _ReaderStatus.speaking);
      });
      _tts.setErrorHandler((message) {
        if (mounted) {
          setState(() {
            _status = _ReaderStatus.error;
            _errorMessage = message.toString();
          });
        }
      });
      _tts.setProgressHandler((String spokenText, int start, int end, String word) {
        if (!mounted || _paused || _stopped || _chunkIndex >= _chunks.length) return;
        final length = _chunks[_chunkIndex].length;
        final safeStart = (_resumeOffset + start).clamp(0, length).toInt();
        final safeEnd = (_resumeOffset + end).clamp(safeStart, length).toInt();
        setState(() {
          _currentWordStart = safeStart;
          _currentWordEnd = safeEnd;
        });
        _scrollToActiveWord();
      });
      _tts.setCompletionHandler(() {
        if (!mounted || _paused || _stopped) return;
        _chunkIndex++;
        _resumeOffset = 0;
        _currentWordStart = -1;
        _currentWordEnd = -1;
        if (_chunkIndex >= _chunks.length) {
          setState(() => _status = _ReaderStatus.idle);
          _chunkIndex = 0;
          _chunks = [];
          _chunkKeys.clear();
        } else {
          _speakCurrentChunk();
        }
      });
      _tts.setCancelHandler(() {
        if (mounted && !_stopped) {
          setState(() => _status = _ReaderStatus.idle);
        }
      });

      if (mounted) setState(() => _initialized = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _initialized = true;
          _status = _ReaderStatus.error;
          _errorMessage = 'No se pudo iniciar el motor de voz: $error';
        });
      }
    }
  }

  String _plainText(String source) {
    // Las referencias bíblicas usan dos puntos (Juan 3:16). Algunos motores
    // Android interpretan esa secuencia como una hora; se verbaliza como
    // capítulo y versículo antes de enviarla al sintetizador.
    var normalized = source.replaceAllMapped(
      RegExp(r'(?<!\d)(\d{1,3})\s*:\s*(\d{1,3})(?:\s*[-–]\s*(?:(\d{1,3})\s*:\s*)?(\d{1,3}))?(?!\d)'),
      (match) {
        final chapter = match.group(1)!;
        final firstVerse = match.group(2)!;
        final endChapter = match.group(3);
        final lastVerse = match.group(4);
        if (endChapter != null && lastVerse != null) {
          return 'capítulo $chapter, versículo $firstVerse hasta capítulo $endChapter, versículo $lastVerse';
        }
        if (lastVerse != null) {
          return 'capítulo $chapter, versículos $firstVerse al $lastVerse';
        }
        return 'capítulo $chapter, versículo $firstVerse';
      },
    );
    return normalized
        .replaceAll(RegExp(r'!\[([^\]]*)\]\([^)]+\)'), r'$1')
        .replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'$1')
        .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '')
        .replaceAll(RegExp(r'\*\*(.*?)\*\*'), r'$1')
        .replaceAll(RegExp(r'(?<!\*)\*(?!\*)(.*?)\*(?!\*)'), r'$1')
        .replaceAll(RegExp(r'__(.*?)__'), r'$1')
        .replaceAll(RegExp(r'[\x60]{1,3}'), '')
        // Se conservan las enumeraciones explícitas del contenido original.
        .replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-|: ]{3,}\s*$', multiLine: true), '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .replaceAll(r'\(', ' ')
        .replaceAll(r'\)', ' ')
        .replaceAll(r'\[', ' ')
        .replaceAll(r'\]', ' ')
        .replaceAll(r'\{', ' ')
        .replaceAll(r'\}', ' ')
        .replaceAll(r'\$', ' ')
        .replaceAll(r'$', ' ')
        .replaceAll(RegExp(r'\\[A-Za-z]+'), ' ')
        .replaceAll(RegExp(r'[{}\[\]<>|^*_~]'), ' ')
        .replaceAll('&', ' y ')
        .replaceAll('α', ' alfa ')
        .replaceAll('β', ' beta ')
        .replaceAll('γ', ' gamma ')
        .replaceAll('δ', ' delta ')
        .replaceAll('π', ' pi ')
        .replaceAll('σ', ' sigma ')
        .replaceAll('ω', ' omega ')
        .replaceAll('≈', ' aproximadamente ')
        .replaceAll('≠', ' distinto de ')
        .replaceAll('≤', ' menor o igual que ')
        .replaceAll('≥', ' mayor o igual que ')
        .replaceAll('→', ' lleva a ')
        .replaceAll('×', ' por ')
        .replaceAll('÷', ' dividido entre ')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r' *\n *'), '\n')
        // Corrige el "1" suelto que aparece en algunos contenidos antiguos
        // antes de una frase tras punto; no altera "1. ..." ni "1 Juan".
        .replaceAllMapped(
          RegExp(r'(?<=[.!?]\\s)1\\s+([a-záéíóúñ])', caseSensitive: false),
          (match) => match.group(1)!.toUpperCase(),
        )
        // Algunos encabezados heredados llegaron como "1 Introducción".
        .replaceAll(
          RegExp(r'^\\s*1\\s+(?=Introducción\\b)', multiLine: true),
          '',
        )
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  List<String> _splitForSpeech(String source) {
    final text = _plainText(source);
    if (text.isEmpty) return const [];

    final sentences = text.split(RegExp(r'(?<=[.!?;:])\s+'));
    final result = <String>[];
    var buffer = StringBuffer();

    void flush() {
      final value = buffer.toString().trim();
      if (value.isNotEmpty) result.add(value);
      buffer = StringBuffer();
    }

    for (final sentence in sentences) {
      final part = sentence.trim();
      if (part.isEmpty) continue;

      if (part.length > _maxInputLength) {
        flush();
        var start = 0;
        while (start < part.length) {
          var end = (start + _maxInputLength).clamp(0, part.length).toInt();
          if (end < part.length) {
            final boundary = part.lastIndexOf(' ', end);
            if (boundary > start) end = boundary;
          }
          result.add(part.substring(start, end).trim());
          start = end;
          while (start < part.length && part[start] == ' ') {
            start++;
          }
        }
        continue;
      }

      final current = buffer.toString();
      if (current.isNotEmpty &&
          current.length + part.length + 1 > _maxInputLength) {
        flush();
      }
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(part);
    }

    flush();
    return result;
  }

  Future<void> _startOrResume() async {
    if (!_initialized || _starting) return;
    _starting = true;
    try {

    if (_chunks.isEmpty || _status == _ReaderStatus.idle ||
        _status == _ReaderStatus.error) {
      _chunks = _splitForSpeech(widget.text);
      _chunkIndex = 0;
      _resumeOffset = 0;
      _currentWordStart = -1;
      _currentWordEnd = -1;
      _chunkKeys
        ..clear()
        ..addAll(List<GlobalKey>.generate(_chunks.length, (_) => GlobalKey()));
    }
    if (_chunks.isEmpty) {
      setState(() {
        _status = _ReaderStatus.error;
        _errorMessage = 'Este contenido no tiene texto para leer.';
      });
      return;
    }

    _paused = false;
    _stopped = false;
    _errorMessage = null;
    await _speakCurrentChunk();
    } finally {
      _starting = false;
    }
  }

  Future<void> _speakCurrentChunk() async {
    if (_stopped || _paused || !mounted ||
        _chunkIndex >= _chunks.length) return;
    try {
      final chunk = _chunks[_chunkIndex];
      final offset = _resumeOffset.clamp(0, chunk.length).toInt();
      final tail = chunk.substring(offset);
      final remaining = tail.trimLeft();
      _resumeOffset = offset + tail.length - remaining.length;
      await _tts.speak(remaining);
    } catch (error) {
      if (mounted) {
        setState(() {
          _status = _ReaderStatus.error;
          _errorMessage = 'No se pudo reproducir el contenido: $error';
        });
      }
    }
  }

  Future<void> _pause() async {
    _paused = true;
    if (_currentWordEnd >= 0) _resumeOffset = _currentWordEnd;
    try {
      await _tts.pause();
      if (mounted) setState(() => _status = _ReaderStatus.paused);
    } catch (error) {
      if (mounted) {
        setState(() {
          _status = _ReaderStatus.error;
          _errorMessage = 'No se pudo pausar la lectura: $error';
        });
      }
    }
  }

  Future<void> _stop() async {
    _stopped = true;
    _paused = false;
    _chunkIndex = 0;
    _resumeOffset = 0;
    _currentWordStart = -1;
    _currentWordEnd = -1;
    _chunks = [];
    _chunkKeys.clear();
    try {
      await _tts.stop();
    } catch (_) {
      // Se restablece el control aunque el motor ya haya detenido la voz.
    }
    if (mounted) {
      setState(() {
        _status = _ReaderStatus.idle;
        _errorMessage = null;
      });
    }
  }

  @override
  void didUpdateWidget(covariant TtsReaderControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _stop();
  }

  @override
  void dispose() {
    _stopped = true;
    _previewScrollController.dispose();
    _tts.stop();
    super.dispose();
  }

  void _scrollToActiveWord() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _activeWordKey.currentContext ??
          (_chunkIndex < _chunkKeys.length ? _chunkKeys[_chunkIndex].currentContext : null);
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.38,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      );
    });
  }

  Widget _buildSpeechChunk(int index) {
    final chunk = _chunks[index];
    final active = index == _chunkIndex &&
        (_status == _ReaderStatus.speaking || _status == _ReaderStatus.paused);
    final spans = <InlineSpan>[];
    if (active && _currentWordStart >= 0 &&
        _currentWordEnd > _currentWordStart && _currentWordEnd <= chunk.length) {
      spans.add(TextSpan(text: chunk.substring(0, _currentWordStart)));
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Container(
          key: _activeWordKey,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(4)),
          child: Text(
            chunk.substring(_currentWordStart, _currentWordEnd),
            style: const TextStyle(color: _navy, fontWeight: FontWeight.w800, fontSize: 14, height: 1.55),
          ),
        ),
      ));
      spans.add(TextSpan(text: chunk.substring(_currentWordEnd)));
    } else {
      spans.add(TextSpan(text: chunk));
    }
    return Container(
      key: _chunkKeys[index],
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFFFF3D2) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: active ? Border.all(color: const Color(0xFFD5B46A)) : null,
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Color(0xFF263445), fontSize: 14, height: 1.55),
          children: spans,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isSpeaking = _status == _ReaderStatus.speaking;
    final isPaused = _status == _ReaderStatus.paused;

    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      color: const Color(0xFFF3F0E8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.volume_up_rounded, color: _navy),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'LECTOR DE AUDIO',
                    style: TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.bold,
                      letterSpacing: .7,
                    ),
                  ),
                ),
                Text(
                  'Voz del dispositivo',
                  style: TextStyle(color: Colors.black54, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: !_initialized
                      ? null
                      : (isSpeaking ? null : _startOrResume),
                  icon: Icon(isPaused ? Icons.play_arrow : Icons.play_arrow_rounded),
                  label: Text(isPaused ? 'Reanudar' : 'Escuchar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: _gold,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: isSpeaking ? _pause : null,
                  icon: const Icon(Icons.pause_rounded),
                  label: const Text('Pausar'),
                ),
                IconButton(
                  tooltip: 'Detener lectura',
                  onPressed: (isSpeaking || isPaused) ? _stop : null,
                  icon: const Icon(Icons.stop_circle_outlined),
                  color: _navy,
                ),
              ],
            ),
            if (!_initialized)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Preparando el motor de voz…',
                    style: TextStyle(color: Colors.black54, fontSize: 12)),
              ),
            if (_status == _ReaderStatus.error && _errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            if (_chunks.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'El texto avanza y resalta cada palabra mientras se reproduce',
                style: TextStyle(color: Colors.black54, fontSize: 11),
              ),
              const SizedBox(height: 5),
              Container(
                height: 190,
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2D9C8)),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: SingleChildScrollView(
                  controller: _previewScrollController,
                  padding: const EdgeInsets.all(7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List<Widget>.generate(_chunks.length, _buildSpeechChunk),
                  ),
                ),
              ),
            ],
            if (isSpeaking || isPaused)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  isPaused ? 'Lectura pausada' : 'Leyendo el contenido…',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
