import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart';

import 'event.dart';
import 'settings_store.dart';

// Keep in step with `fetch_events` in db.py.
const latestRowPerEventSql = '''
SELECT DISTINCT ON(event) event as uid, date::text as date,
       COALESCE(end_date, date)::text as end_date, title
FROM events ORDER BY event, timestamp DESC
''';

const _deleteSql = 'DELETE FROM events WHERE event = @uid:text';

const _insertSql = '''
INSERT INTO events (event, date, end_date, title, timestamp)
VALUES (@uid:text, CAST(@date:text AS date), CAST(@end:text AS date),
        @title:text, NOW())
''';

Future<T> _withConnection<T>(
    DatabaseSettings s, Future<T> Function(Connection) action) async {
  if (s.caCertificate.isNotEmpty) {
    SecurityContext.defaultContext
        .setTrustedCertificatesBytes(utf8.encode(s.caCertificate));
  }
  final Connection connection;
  try {
    connection = await Connection.openFromUrl(s.url);
  } on FormatException {
    throw const FormatException('Not a valid PostgreSQL URL');
  }
  try {
    return await action(connection);
  } finally {
    await connection.close();
  }
}

Future<List<Event>> _read(Connection connection) async {
  final rows = await connection.execute(latestRowPerEventSql);
  return [
    for (final row in rows.map((r) => r.toColumnMap()))
      Event(
        uid: row['uid'] as String,
        date: row['date'] as String,
        endDate: row['end_date'] as String,
        title: row['title'] as String? ?? '',
      ),
  ];
}

Future<List<Event>> fetchEvents(DatabaseSettings s) =>
    _withConnection(s, _read);

// Keep in step with `update_event` in db.py.
Future<List<Event>> saveEventAndFetchAll(DatabaseSettings s, Event event) =>
    _withConnection(s, (connection) async {
      await connection.runTx((tx) async {
        await tx.execute(Sql.named(_deleteSql),
            parameters: {'uid': event.uid});
        await tx.execute(Sql.named(_insertSql), parameters: {
          'uid': event.uid,
          'date': event.date,
          'end': event.endDate,
          'title': event.title,
        });
      });
      return _read(connection);
    });

Future<List<Event>> deleteEventAndFetchAll(DatabaseSettings s, String uid) =>
    _withConnection(s, (connection) async {
      await connection
          .execute(Sql.named(_deleteSql), parameters: {'uid': uid});
      return _read(connection);
    });
