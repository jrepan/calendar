import 'dart:math';

String newUid() {
  final random = Random.secure();
  return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
}

class Event {
  const Event({
    required this.uid,
    required this.date,
    required this.endDate,
    required this.title,
    this.color,
  });

  final String uid;
  final String date;  // `YYYY-MM-DD`
  final String endDate;
  final String title;
  final int? color;  // for subscriptions

  bool covers(String day) =>
      date.compareTo(day) <= 0 && endDate.compareTo(day) >= 0;
}
