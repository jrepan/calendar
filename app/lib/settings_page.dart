import 'package:flutter/material.dart';

import 'settings_store.dart';
import 'subscriptions_section.dart';
import 'ui_helpers.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.store});

  final SettingsStore store;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _form = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _ca = TextEditingController();
  var _urlVisible = false;

  @override
  void initState() {
    super.initState();
    _fill();
  }

  Future<void> _fill() async {
    try {
      final s = await widget.store.load();
      if (!mounted) return;
      _url.text = s.url;
      _ca.text = s.caCertificate;
    } catch (_) {
      // Unreadable storage: leave the form empty so it can be re-entered.
    }
  }

  @override
  void dispose() {
    for (final c in [_url, _ca]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      await widget.store.save(DatabaseSettings(
        url: _url.text.trim(),
        caCertificate: _ca.text.trim(),
      ));
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'Could not save: $e');
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool secret = false,
    TextInputType? keyboard,
    int lines = 1,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label, suffixIcon: suffixIcon),
      obscureText: secret,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: keyboard,
      maxLines: lines,
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SubscriptionsSection(store: widget.store),
              const Divider(height: 32),
              Text('Database', style: Theme.of(context).textTheme.titleMedium),
              _field(
                _url,
                'postgresql://user:password@host/database?sslmode=verify-full',
                secret: !_urlVisible,
                suffixIcon: IconButton(
                  icon: Icon(
                      _urlVisible ? Icons.visibility_off : Icons.visibility),
                  tooltip: _urlVisible ? 'Hide URL' : 'Show URL',
                  onPressed: () => setState(() => _urlVisible = !_urlVisible),
                ),
                keyboard: TextInputType.url,
                validator: requireText,
              ),
              _field(_ca, 'Server certificate (optional, PEM text)',
                  keyboard: TextInputType.multiline, lines: 4),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: _save, child: const Text('Save database')),
            ],
          ),
        ),
      ),
    );
  }
}
