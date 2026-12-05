import 'package:flutter/material.dart';

import 'content_update_service.dart';

class ContentUpdatesTile extends StatefulWidget {
  const ContentUpdatesTile({super.key});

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
        _ => category,
      };

  List<ContentUpdateItem> _pending = const [];
  final Set<String> _downloading = <String>{};
  bool _checking = false;
  bool _hasChecked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (_checking || _downloading.isNotEmpty) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final items = await ContentUpdateService.checkAvailableUpdates();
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.title} actualizado. Se aplicará al volver a abrir su sección.')),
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
              onPressed: _checking || _downloading.isNotEmpty ? null : _check,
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
                    child: Text('${index + 2}'),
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
