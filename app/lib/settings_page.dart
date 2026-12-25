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
  final _host = TextEditingController();
  final _port = TextEditingController(text: '5432');
  final _database = TextEditingController(text: 'calendar');
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _ca = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fill();
  }

  Future<void> _fill() async {
    try {
      final s = await widget.store.load();
      if (!mounted) return;
      _host.text = s.host;
      _port.text = '${s.port}';
      _database.text = s.database;
      _username.text = s.username;
      _password.text = s.password;
      _ca.text = s.caCertificate;
    } catch (_) {
      // Unreadable storage: leave the form empty so it can be re-entered.
    }
  }

  @override
  void dispose() {
    for (final c in [_host, _port, _database, _username, _password, _ca]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      await widget.store.save(DatabaseSettings(
        host: _host.text.trim(),
        port: int.parse(_port.text.trim()),
        database: _database.text.trim(),
        username: _username.text.trim(),
        password: _password.text,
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
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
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
              _field(_host, 'Server address',
                  keyboard: TextInputType.url, validator: requireText),
              _field(_port, 'Port', keyboard: TextInputType.number,
                  validator: (v) {
                final port = int.tryParse(v?.trim() ?? '');
                return port != null && port > 0 && port < 65536
                    ? null
                    : 'Enter a number from 1 to 65535';
              }),
              _field(_database, 'Database name', validator: requireText),
              _field(_username, 'User name', validator: requireText),
              _field(_password, 'Password', secret: true),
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
