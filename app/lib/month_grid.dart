import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'dates.dart';
import 'event.dart';

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.events,
    required this.onDayTap,
    required this.onEventTap,
    this.panelDay,
    this.panel,
  });

  final DateTime month;
  final DateTime today;
  final List<Event> events;
  final Widget? panel;
  final String? panelDay;

  final void Function(DateTime day) onDayTap;
  final void Function(Event event, DateTime day) onEventTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final weekday = DateFormat.E(locale);
    final weeks = weeksToDisplay(month.year, month.month);
    return Column(
      children: [
        Row(
          children: [
            for (final day in weeks.first)
              Expanded(
                child: Text(weekday.format(day), textAlign: TextAlign.center),
              ),
          ],
        ),
        Expanded(
          // Not a lazy list: the form must keep its text while scrolled away.
          child: SingleChildScrollView(
            // Always scrollable, so pull-to-refresh works on short months.
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final week in weeks) ...[
                  IntrinsicHeight(
                    key: ValueKey(dayKey(week.first)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final day in week)
                          Expanded(child: _cell(context, day)),
                      ],
                    ),
                  ),
                  if (panel != null &&
                      week.any((day) => dayKey(day) == panelDay))
                    KeyedSubtree(key: const ValueKey('panel'), child: panel!),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime day) {
    final colors = Theme.of(context).colorScheme;
    final key = dayKey(day);
    final isToday = key == dayKey(today);
    final inMonth = day.month == month.month;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onDayTap(day),
      child: Opacity(
        opacity: inMonth ? 1 : 0.4,
        child: Container(
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday ? colors.primaryContainer : null,
          border: Border.all(color: colors.outlineVariant, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${day.day}', style: Theme.of(context).textTheme.labelMedium),
            for (final event in events.where((e) => e.covers(key)))
              GestureDetector(
                // Like the web app, only this month's own events react. The
                // empty handler stops the tap from adding an event.
                onTap: () {
                  if (inMonth && event.color == null) onEventTap(event, day);
                },
                child: Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: event.color == null
                        ? colors.secondaryContainer
                        : Color(event.color!),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    event.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: event.color == null
                              ? colors.onSecondaryContainer
                              : ThemeData.estimateBrightnessForColor(
                                          Color(event.color!)) ==
                                      Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                        ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
    );
  }
}
