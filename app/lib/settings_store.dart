import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'subscription.dart';

class DatabaseSettings {
  const DatabaseSettings({this.url = '', this.caCertificate = ''});

  final String url;
  final String caCertificate;

  bool get isComplete => url.isNotEmpty;
}

class SettingsStore {
  static const _storage = FlutterSecureStorage();

  Future<DatabaseSettings> load() async {
    final values = await _storage.readAll();
    return DatabaseSettings(
      url: values['url'] ?? '',
      caCertificate: values['caCertificate'] ?? '',
    );
  }

  Future<void> save(DatabaseSettings s) async {
    final values = {
      'url': s.url,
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

  Future<Set<String>> loadHiddenSubscriptionIds() async {
    final text = await _storage.read(key: 'hiddenSubscriptions');
    if (text == null) return {};
    return {...(jsonDecode(text) as List).cast<String>()};
  }

  Future<void> saveHiddenSubscriptionIds(Set<String> ids) => _storage.write(
        key: 'hiddenSubscriptions',
        value: jsonEncode(ids.toList()),
      );

  Future<void> saveSubscriptions(List<Subscription> list) => _storage.write(
        key: 'subscriptions',
        value: jsonEncode([for (final s in list) s.toJson()]),
      );
}
