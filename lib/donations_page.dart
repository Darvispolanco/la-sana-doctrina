import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'content_update_service.dart';

class DonationsPage extends StatefulWidget {
  const DonationsPage({super.key});

  @override
  State<DonationsPage> createState() => _DonationsPageState();
}

class _DonationsPageState extends State<DonationsPage> {
  static const Color _navy = Color(0xFF14243A);
  static const Color _gold = Color(0xFFD5B46A);
  static const String _configPath = 'config/donations.json';
  static const String _fallbackPath = 'assets/content/donations.json';

  late Future<Map<String, dynamic>> _configuration;

  @override
  void initState() {
    super.initState();
    _configuration = _loadConfiguration();
  }

  Future<Map<String, dynamic>> _loadConfiguration() async {
    final source = await ContentUpdateService.loadTextLatest(
      _configPath,
      fallbackAssetPath: _fallbackPath,
    );
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> || decoded['schemaVersion'] != 1) {
      throw const FormatException('La configuración de donaciones no es válida.');
    }
    return decoded;
  }

  String _text(Map<String, dynamic> config, String key, [String fallback = '']) {
    final value = config[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  bool _enabled(Map<String, dynamic> config, String key) => config[key] == true;

  Future<void> _openExternalLink(BuildContext context, Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir la aplicación o el enlace.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir la aplicación o el enlace.')),
        );
      }
    }
  }

  Uri? _lafiseUri(Map<String, dynamic> config) {
    final uri = Uri.tryParse(_text(config, 'lafiseUrl'));
    if (uri == null || uri.scheme != 'https' || uri.host != 'digital.lafise.com') {
      return null;
    }
    return uri;
  }

  Uri? _whatsAppUri(Map<String, dynamic> config) {
    final number = _text(config, 'whatsappNumber');
    if (!RegExp(r'^\d{8,15}$').hasMatch(number)) return null;
    return Uri.https('wa.me', '/$number', {'text': _text(config, 'whatsappMessage')});
  }

  Widget _sectionCard({required Widget child}) => Card(
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );

  Widget _methodHeader(String title, String status, IconData icon) => Row(
    children: [
      Icon(icon, color: _navy),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
      if (status.isNotEmpty)
        Chip(label: Text(status), visualDensity: VisualDensity.compact),
    ],
  );

  Widget _buildContent(BuildContext context, Map<String, dynamic> config) {
    final lafiseEnabled = _enabled(config, 'lafiseEnabled');
    final remittanceEnabled = _enabled(config, 'remittanceEnabled');
    final lafiseUri = _lafiseUri(config);
    final whatsAppUri = _whatsAppUri(config);
    final rawSteps = config['remittanceSteps'];
    final steps = rawSteps is List
        ? rawSteps.whereType<String>().where((item) => item.trim().isNotEmpty).toList()
        : <String>[];

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_navy, Color(0xFF294866)],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.volunteer_activism_outlined, color: _gold, size: 42),
              const SizedBox(height: 18),
              Text(_text(config, 'heroTitle', 'APOYAR EL PROYECTO'),
                style: const TextStyle(color: _gold, fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(_text(config, 'heroSubtitle'),
                style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text(_text(config, 'intro'), style: const TextStyle(color: Colors.white70, height: 1.5)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(_text(config, 'methodsTitle', 'Formas de contribuir'),
          style: const TextStyle(color: _navy, fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (lafiseEnabled)
          _sectionCard(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _methodHeader(_text(config, 'lafiseTitle', 'LAFISE Digital'),
                _text(config, 'lafiseStatus'), Icons.account_balance_outlined),
              const SizedBox(height: 12),
              Text(_text(config, 'lafiseDescription'),
                style: const TextStyle(color: Colors.black54, height: 1.5)),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: lafiseUri == null ? null : () => _openExternalLink(context, lafiseUri),
                icon: const Icon(Icons.open_in_new),
                label: Text(_text(config, 'lafiseButton', 'Realizar una contribución')),
                style: FilledButton.styleFrom(backgroundColor: _navy, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              )),
            ],
          )),
        if (lafiseEnabled && remittanceEnabled) const SizedBox(height: 12),
        if (remittanceEnabled)
          _sectionCard(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _methodHeader(_text(config, 'remittanceTitle', 'Remesa'),
                _text(config, 'remittanceStatus'), Icons.local_shipping_outlined),
              const SizedBox(height: 12),
              Text(_text(config, 'remittanceDescription'),
                style: const TextStyle(color: Colors.black54, height: 1.5)),
              const SizedBox(height: 10),
              for (var index = 0; index < steps.length; index++) ...[
                Text('${index + 1}. ${steps[index]}',
                  style: const TextStyle(color: Colors.black54, height: 1.5)),
                if (index != steps.length - 1) const SizedBox(height: 8),
              ],
              if (_text(config, 'securityText').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(_text(config, 'securityText'),
                  style: const TextStyle(color: Color(0xFF8A3B32), height: 1.5, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: whatsAppUri == null ? null : () => _openExternalLink(context, whatsAppUri),
                icon: const Icon(Icons.chat_outlined),
                label: Text(_text(config, 'whatsappButton', 'Coordinar remesa por WhatsApp')),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF176B45),
                  foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
              )),
            ],
          )),
        if (!lafiseEnabled && !remittanceEnabled)
          _sectionCard(child: const Text(
            'En este momento no hay métodos de contribución disponibles.',
            style: TextStyle(color: _navy, height: 1.5))),
        if (_text(config, 'footerText').isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFF5F1E8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7DCC5))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline, color: _navy),
              const SizedBox(width: 12),
              Expanded(child: Text(_text(config, 'footerText'),
                style: const TextStyle(height: 1.5, color: _navy))),
            ]),
          ),
        ],
        if (_text(config, 'thankYouText').isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(_text(config, 'thankYouText'), textAlign: TextAlign.center,
            style: const TextStyle(color: _navy, fontWeight: FontWeight.w600, height: 1.5)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: FutureBuilder<Map<String, dynamic>>(
        future: _configuration,
        builder: (context, snapshot) => Text(
          _text(snapshot.data ?? const <String, dynamic>{}, 'title', 'Apoyar el proyecto'),
        ),
      ),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _configuration,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('No se pudo cargar la configuración de apoyo. Comprueba tu conexión e inténtalo de nuevo.',
              textAlign: TextAlign.center),
          ));
        }
        return _buildContent(context, snapshot.data!);
      },
    ),
  );
}
