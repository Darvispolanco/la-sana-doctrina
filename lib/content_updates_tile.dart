import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content_update_service.dart';

class ContentUpdatesTile extends StatefulWidget {
  const ContentUpdatesTile({super.key, this.startNumber = 1});

  final int startNumber;

  @override
  State<ContentUpdatesTile> createState() => _ContentUpdatesTileState();
}

class _ContentUpdatesTileState extends State<ContentUpdatesTile> {
  String _categoryLabel(String category) => switch (category) {
        'estudios' => 'Estudios',
        'defensa' => 'Defensa',
        'evaluaciones' => 'Evaluaciones',
        'diccionario' => 'Diccionario',
        'perfil' => 'Perfil e identidad visual',
        'exegesis' => 'Exégesis bíblica',
        'biblia' => 'Biblia sin conexión',
        'biblia' => 'Biblia sin conexión',
        _ => category,
      };

  List<ContentUpdateItem> _pending = const [];
  final Set<String> _downloading = <String>{};
  bool _checking = false;
  bool _hasChecked = false;
  String? _error;
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _check();
  }

  Future<void> _loadHistory() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final entries = preferences.getStringList('content_update_history') ?? const [];
      if (mounted) setState(() => _history = entries);
    } catch (error) {
      debugPrint('No se pudo cargar el historial de actualizaciones: $error');
    }
  }

  Future<void> _recordUpdate(ContentUpdateItem item) async {
    final record = jsonEncode({
      'title': item.title,
      'category': _categoryLabel(item.category),
      'date': DateTime.now().toIso8601String(),
    });
    final updated = [record, ..._history].take(20).toList();
    if (mounted) setState(() => _history = updated);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList('content_update_history', updated);
    } catch (error) {
      debugPrint('No se pudo guardar el historial de actualizaciones: $error');
    }
  }

  Future<void> _check({bool forceRefresh = false}) async {
    if (_checking || _downloading.isNotEmpty) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final items = await ContentUpdateService.checkAvailableUpdates(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _pending = items;
        _hasChecked = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error =
          'No se pudieron comprobar las actualizaciones de contenido. Revisa tu conexión.');
      debugPrint('Error al comprobar contenido: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _download(ContentUpdateItem item) async {
    if (_downloading.contains(item.path)) return;
    setState(() {
      _downloading.add(item.path);
      _error = null;
    });
    try {
      await ContentUpdateService.downloadUpdate(item);
      if (!mounted) return;
      setState(() {
        _pending = _pending.where((entry) => entry.path != item.path).toList();
      });
      await _recordUpdate(item);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.title} se guardó dentro de La Sana Doctrina. El cambio estará disponible al volver a abrir el pasaje bíblico.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo actualizar ${item.id}. Puedes intentarlo nuevamente.');
      debugPrint('Error al descargar ${item.path}: $error');
    } finally {
      if (mounted) setState(() => _downloading.remove(item.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14243A);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.library_books_outlined, color: navy),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Actualizaciones parciales',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: _checking || _downloading.isNotEmpty
                  ? null
                  : () => _check(forceRefresh: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Comprobar actualizaciones de contenido'),
            ),
            if (_checking) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('Comprobando contenido publicado…'),
            ] else if (_hasChecked && _pending.isEmpty && _error == null) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                  SizedBox(width: 8),
                  Expanded(child: Text('No hay actualizaciones de contenido pendientes.')),
                ],
              ),
            ],
            if (_pending.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${_pending.length} actualización(es) disponibles',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const Divider(),
              for (var index = 0; index < _pending.length; index++) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF14243A),
                    foregroundColor: Colors.white,
                    child: Text('${index + widget.startNumber}'),
                  ),
                  title: Text(_pending[index].title),
                  subtitle: Text(
                    [
                      _categoryLabel(_pending[index].category),
                      if (_pending[index].description.isNotEmpty) _pending[index].description,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: _downloading.contains(_pending[index].path)
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : FilledButton(
                          onPressed: () => _download(_pending[index]),
                          child: const Text('Actualizar'),
                        ),
                ),
                if (index < _pending.length - 1) const Divider(height: 1),
              ],
            ],
            if (_history.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'Historial de actualizaciones',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              for (final entry in _history.take(5))
                Builder(builder: (context) {
                  try {
                    final record = jsonDecode(entry) as Map<String, dynamic>;
                    final date = DateTime.tryParse(record['date'] as String? ?? '');
                    final dateLabel = date == null
                        ? ''
                        : '${date.toLocal().day.toString().padLeft(2, '0')}/'
                          '${date.toLocal().month.toString().padLeft(2, '0')}/'
                          '${date.toLocal().year}';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_circle_outline, color: Colors.green),
                      title: Text(record['title'] as String? ?? 'Contenido actualizado'),
                      subtitle: Text([
                        record['category'] as String? ?? '',
                        dateLabel,
                      ].where((value) => value.isNotEmpty).join(' · ')),
                    );
                  } catch (_) {
                    return const SizedBox.shrink();
                  }
                }),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ],
            if (!_hasChecked && !_checking && _error == null)
              const Text(
                'Comprueba si hay documentos nuevos o modificados.',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}
