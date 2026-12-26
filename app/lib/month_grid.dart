import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'dates.dart';
import 'event.dart';
import 'theme.dart';

const _minimumDayHeight = 88.0;
const _maximumDayHeight = 130.0;

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.eventsBetween,
    required this.keyboardHeight,
    required this.onDayTap,
    required this.onEventTap,
    this.panelDay,
    this.panel,
  });

  final DateTime month;
  final DateTime today;
  final List<Event> Function(String from, String to) eventsBetween;
  final double keyboardHeight;
  final Widget? panel;
  final String? panelDay;

  final void Function(DateTime day) onDayTap;
  final void Function(Event event, DateTime day) onEventTap;

  int _weeksFilling(double height) {
    final filling = (height / _maximumDayHeight).ceil();
    final open = panelDay;
    if (open == null) return filling;
    final gridStart = weeksToDisplay(month.year, month.month).first.first;
    // The open form must not vanish when the screen gets shorter.
    final openDay = DateTime.parse('${open}T00:00:00Z');
    return max(filling, openDay.difference(gridStart).inDays ~/ 7 + 1);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final weekday = DateFormat.E(locale);
    return Column(
      children: [
        Container(
          color: weekdayColor,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              for (final day in weeksToDisplay(month.year, month.month).first)
                Expanded(
                  child: Text(
                    weekday.format(day),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: weekdayTextColor),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _weekList(context, constraints.maxHeight + keyboardHeight),
          ),
        ),
      ],
    );
  }

  Widget _weekList(BuildContext context, double height) {
    final weeks = weeksToDisplay(month.year, month.month,
        atLeast: _weeksFilling(height));
    final events =
        eventsBetween(dayKey(weeks.first.first), dayKey(weeks.last.last));
    final dayHeight = max(height / weeks.length, _minimumDayHeight);
    // Not a lazy list: the form must keep its text while scrolled away.
    return SingleChildScrollView(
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
                    Expanded(child: _cell(context, day, events, dayHeight)),
                ],
              ),
            ),
            if (panel != null && week.any((day) => dayKey(day) == panelDay))
              KeyedSubtree(key: const ValueKey('panel'), child: panel!),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, DateTime day, List<Event> events,
      double height) {
    final key = dayKey(day);
    final isToday = key == dayKey(today);
    final inMonth = day.month == month.month;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onDayTap(day),
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: inMonth ? dayColor : otherMonthColor,
          border: isToday
              ? Border.all(color: todayBorderColor, width: 2)
              : Border.all(color: dayBorderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${day.day}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isToday
                        ? todayNumberColor
                        : inMonth
                            ? dayNumberColor
                            : otherMonthTextColor,
                  ),
            ),
            for (final event in events.where((e) => e.covers(key)))
              GestureDetector(
                // Like the web app, only this month's own events react. The
                // empty handler stops the tap from adding an event.
                onTap: () {
                  if (inMonth && event.color == null) onEventTap(event, day);
                },
                child: _eventLabel(context, event, inMonth),
              ),
          ],
        ),
      ),
    );
  }

  Widget _eventLabel(BuildContext context, Event event, bool inMonth) {
    final Color background;
    final Color foreground;
    if (event.color == null) {
      background = inMonth ? eventColor : otherMonthEventColor;
      foreground = inMonth ? eventTextColor : otherMonthEventTextColor;
    } else {
      background = Color(event.color!);
      foreground =
          ThemeData.estimateBrightnessForColor(background) == Brightness.dark
              ? Colors.white
              : Colors.black;
    }
    return Opacity(
      opacity: inMonth || event.color == null ? 1 : 0.4,
      child: Container(
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          event.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
