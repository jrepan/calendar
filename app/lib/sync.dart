import 'dart:convert';

import 'package:http/http.dart' as http;

import 'database.dart';
import 'event.dart';
import 'ics.dart';
import 'settings_store.dart';
import 'subscription.dart';

// A null list means that source failed.
typedef Loaded = ({
  List<Event>? database,
  List<(Subscription, List<IcsEvent>?)> calendars,
  List<String> errors,
});

Future<Loaded> loadDatabaseAndCalendars(SettingsStore store) async {
  final errors = <String>[];

  Future<List<Event>?> database() async {
    try {
      final settings = await store.load();
      if (!settings.isComplete) return <Event>[];
      return await fetchEvents(settings);
    } catch (e) {
      errors.add('Database: $e');
      return null;
    }
  }

  Future<(Subscription, List<IcsEvent>?)> calendar(Subscription s) async {
    // Messages must not contain the address: it can be a secret.
    try {
      final url = parseCalendarLinkOrNull(s.url);
      if (url == null) {
        errors.add('${s.name}: not a valid link');
        return (s, null);
      }
      final response =
          await http.get(url).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        errors.add('${s.name}: server answered ${response.statusCode}');
        return (s, null);
      }
      final text = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (!text.contains('BEGIN:VCALENDAR')) {
        errors.add('${s.name}: the link is not a calendar file');
        return (s, null);
      }
      return (s, parseIcs(text));
    } catch (_) {
      errors.add('${s.name}: could not load');
      return (s, null);
    }
  }

  var subscriptions = <Subscription>[];
  try {
    subscriptions = await store.loadSubscriptions();
  } catch (e) {
    errors.add('Could not read subscriptions: $e');
  }
  final events = database();
  final calendars = await Future.wait(subscriptions.map(calendar));
  return (database: await events, calendars: calendars, errors: errors);
}
