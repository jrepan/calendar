import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'subscription.dart';

class DatabaseSettings {
  const DatabaseSettings({
    this.host = '',
    this.port = 5432,
    this.database = 'calendar',
    this.username = '',
    this.password = '',
    this.caCertificate = '',
  });

  final String host;
  final int port;
  final String database;
  final String username;
  final String password;

  final String caCertificate;

  bool get isComplete => host.isNotEmpty && username.isNotEmpty;
}

class SettingsStore {
  static const _storage = FlutterSecureStorage();

  Future<DatabaseSettings> load() async {
    final values = await _storage.readAll();
    return DatabaseSettings(
      host: values['host'] ?? '',
      port: int.tryParse(values['port'] ?? '') ?? 5432,
      database: values['database'] ?? 'calendar',
      username: values['username'] ?? '',
      password: values['password'] ?? '',
      caCertificate: values['caCertificate'] ?? '',
    );
  }

  Future<void> save(DatabaseSettings s) async {
    final values = {
      'host': s.host,
      'port': '${s.port}',
      'database': s.database,
      'username': s.username,
      'password': s.password,
      'caCertificate': s.caCertificate,
    };
    for (final entry in values.entries) {
      await _storage.write(key: entry.key, value: entry.value);
    }
  }

  Future<List<Subscription>> loadSubscriptions() async {
    final text = await _storage.read(key: 'subscriptions');
    if (text == null) return [];
    return [
      for (final item in (jsonDecode(text) as List))
        Subscription.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> saveSubscriptions(List<Subscription> list) => _storage.write(
        key: 'subscriptions',
        value: jsonEncode([for (final s in list) s.toJson()]),
      );
}
