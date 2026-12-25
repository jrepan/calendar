import 'package:rrule/rrule.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'dates.dart';
import 'event.dart';

class IcsTime {
  IcsTime(this.wall, {this.dateOnly = false, this.utc = false, this.timezone});

  final DateTime wall;
  final bool dateOnly;
  final bool utc;
  final String? timezone;

  IcsTime at(DateTime other) =>
      IcsTime(other, dateOnly: dateOnly, utc: utc, timezone: timezone);

  DateTime get local {
    if (dateOnly) return wall;
    if (utc) return wall.toLocal();
    final location = _location(timezone);
    if (location != null) {
      final zoned = tz.TZDateTime(location, wall.year, wall.month, wall.day,
          wall.hour, wall.minute, wall.second);
      return DateTime.fromMillisecondsSinceEpoch(zoned.millisecondsSinceEpoch);
    }
    return DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute,
        wall.second);
  }

  int get key => local.millisecondsSinceEpoch;
}

var _zonesLoaded = false;

tz.Location? _location(String? name) {
  if (name == null) return null;
  if (!_zonesLoaded) {
    tz_data.initializeTimeZones();
    _zonesLoaded = true;
  }
  try {
    return tz.getLocation(name);
  } catch (_) {
    return null;
  }
}

class IcsEvent {
  String uid = '';
  String title = '';
  bool cancelled = false;
  IcsTime? start;
  IcsTime? end;
  Duration? duration;
  String? rule;
  IcsTime? recurrenceId;
  final excluded = <IcsTime>[];
  final added = <IcsTime>[];

  Duration get length {
    final from = start!;
    if (end != null) {
      return from.dateOnly
          ? end!.wall.difference(from.wall)
          : end!.local.difference(from.local);
    }
    return duration ?? (from.dateOnly ? const Duration(days: 1) : Duration.zero);
  }
}

IcsTime? _time(String value, Map<String, String> params) {
  final match = RegExp(r'^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)(Z)?)?$')
      .firstMatch(value.trim());
  if (match == null) return null;
  int part(int i) => int.parse(match.group(i) ?? '0');
  return IcsTime(
    DateTime.utc(part(1), part(2), part(3), part(4), part(5), part(6)),
    dateOnly: match.group(4) == null,
    utc: match.group(7) != null,
    timezone: params['TZID'],
  );
}

Duration? _duration(String value) {
  final match = RegExp(
          r'^\+?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$')
      .firstMatch(value.trim());
  if (match == null) return null;
  int part(int i) => int.parse(match.group(i) ?? '0');
  return Duration(
    days: part(1) * 7 + part(2),
    hours: part(3),
    minutes: part(4),
    seconds: part(5),
  );
}

String _text(String value) => value.replaceAllMapped(RegExp(r'\\(.)'),
    (m) => m[1] == 'n' || m[1] == 'N' ? ' ' : m[1]!);

List<IcsEvent> parseIcs(String text) {
  final lines = text
      .replaceAll('\r\n', '\n')
      .replaceAll(RegExp(r'\n[ \t]'), '')
      .split('\n');
  final events = <IcsEvent>[];
  final open = <String>[];
  IcsEvent? event;

  for (final line in lines) {
    // NAME;PARAM=value;PARAM="quoted:value":VALUE
    var quoted = false;
    var colon = -1;
    for (var i = 0; i < line.length; i++) {
      if (line[i] == '"') quoted = !quoted;
      if (line[i] == ':' && !quoted) {
        colon = i;
        break;
      }
    }
    if (colon < 0) continue;
    final head = line.substring(0, colon).split(';');
    final name = head.first.toUpperCase();
    final value = line.substring(colon + 1);

    if (name == 'BEGIN') {
      open.add(value.trim().toUpperCase());
      if (open.last == 'VEVENT') event = IcsEvent();
      continue;
    }
    if (name == 'END') {
      if (value.trim().toUpperCase() == 'VEVENT' && event?.start != null) {
        events.add(event!);
      }
      if (open.isNotEmpty) open.removeLast();
      continue;
    }
    // Skip alarms and other blocks nested inside an event.
    if (event == null || open.isEmpty || open.last != 'VEVENT') continue;

    final params = <String, String>{};
    for (final p in head.skip(1)) {
      final eq = p.indexOf('=');
      if (eq > 0) {
        params[p.substring(0, eq).toUpperCase()] =
            p.substring(eq + 1).replaceAll('"', '');
      }
    }

    switch (name) {
      case 'UID':
        event.uid = value;
      case 'SUMMARY':
        event.title = _text(value);
      case 'STATUS':
        event.cancelled = value.trim().toUpperCase() == 'CANCELLED';
      case 'DTSTART':
        event.start = _time(value, params);
      case 'DTEND':
        event.end = _time(value, params);
      case 'DURATION':
        event.duration = _duration(value);
      case 'RRULE':
        event.rule = value.trim();
      case 'RECURRENCE-ID':
        event.recurrenceId = _time(value, params);
      case 'EXDATE' || 'RDATE':
        final list = name == 'EXDATE' ? event.excluded : event.added;
        for (final item in value.split(',')) {
          final time = _time(item, params);
          if (time != null) list.add(time);
        }
    }
  }
  return events;
}

Iterable<IcsTime> _startTimesOfRepeated(IcsEvent event, DateTime limit) sync* {
  final start = event.start!;
  final parts = event.rule!.split(';');
  IcsTime? until;
  for (final part in parts) {
    if (part.startsWith('UNTIL=')) {
      until = _time(part.substring(6), {
        if (start.timezone != null) 'TZID': start.timezone!,
      });
    }
  }
  final rule = RecurrenceRule.fromString(
      'RRULE:${parts.where((p) => !p.startsWith('UNTIL=')).join(';')}');
  for (final wall in rule.getInstances(start: start.wall)) {
    if (wall.isAfter(limit)) break;
    final time = start.at(wall);
    if (until != null) {
      final past = until.dateOnly
          ? dayKey(wall).compareTo(dayKey(until.wall)) > 0
          : time.key > until.key;
      if (past) break;
    }
    yield time;
  }
}

Event? _occurrence(IcsEvent event, IcsTime time, String from, String to,
    int color) {
  final start = time.local;
  final length = event.length;
  final date = dayKey(start);
  final String endDate;
  var title = event.title;
  if (time.dateOnly) {
    // DTEND is the day after the last day.
    final extra = length.inDays > 1 ? length.inDays - 1 : 0;
    endDate = dayKey(start.add(Duration(days: extra)));
  } else {
    // An event ending at midnight does not reach into the next day.
    endDate = length > Duration.zero
        ? dayKey(start.add(length - const Duration(seconds: 1)))
        : date;
    title = '${start.hour.toString().padLeft(2, '0')}:'
        '${start.minute.toString().padLeft(2, '0')} $title';
  }
  if (date.compareTo(to) > 0 || endDate.compareTo(from) < 0) return null;
  return Event(
    uid: event.uid,
    date: date,
    endDate: endDate,
    title: title,
    color: color,
  );
}

List<Event> eventsBetweenDaysInclusive(
    List<IcsEvent> events, String from, String to, int color) {
  final overriddenStarts = <String, Set<int>>{};
  for (final e in events) {
    if (e.recurrenceId != null) {
      overriddenStarts.putIfAbsent(e.uid, () => {}).add(e.recurrenceId!.key);
    }
  }
  // Two days of slack for time zone differences.
  final limit = DateTime.parse('${to}T00:00:00Z').add(const Duration(days: 2));
  final result = <Event>[];
  for (final e in events) {
    if (e.cancelled) continue;
    var times = <IcsTime>[e.start!];
    if (e.recurrenceId == null && (e.rule != null || e.added.isNotEmpty)) {
      try {
        if (e.rule != null) times = _startTimesOfRepeated(e, limit).toList();
      } catch (_) {
        // A rule the library cannot read: show the first occurrence only.
      }
      times = [...times, ...e.added];
      final skip = {
        ...e.excluded.map((t) => t.key),
        ...?overriddenStarts[e.uid],
      };
      times = times.where((t) => !skip.contains(t.key)).toList();
    }
    for (final time in times) {
      final occurrence = _occurrence(e, time, from, to, color);
      if (occurrence != null) result.add(occurrence);
    }
  }
  return result;
}
