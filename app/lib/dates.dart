String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

List<List<DateTime>> weeksToDisplay(int year, int month) {
  final first = DateTime.utc(year, month, 1);
  final lead = first.weekday - DateTime.monday;
  final days = DateTime.utc(year, month + 1, 0).day;
  final weeks = (lead + days + 6) ~/ 7;
  return [
    for (var w = 0; w < weeks; w++)
      [
        for (var d = 0; d < 7; d++)
          DateTime.utc(year, month, 1 - lead + w * 7 + d),
      ],
  ];
}
