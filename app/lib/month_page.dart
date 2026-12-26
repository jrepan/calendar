import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'database.dart';
import 'dates.dart';
import 'event.dart';
import 'event_panel.dart';
import 'ics.dart';
import 'month_grid.dart';
import 'settings_page.dart';
import 'settings_store.dart';
import 'subscription.dart';
import 'sync.dart';
import 'theme.dart';
import 'ui_helpers.dart';

final _headerButtonStyle = IconButton.styleFrom(
  backgroundColor: headerButtonColor,
  foregroundColor: headerButtonTextColor,
);

class MonthPage extends StatefulWidget {
  const MonthPage({super.key});

  @override
  State<MonthPage> createState() => _MonthPageState();
}

class _MonthPageState extends State<MonthPage> with WidgetsBindingObserver {
  final _store = SettingsStore();
  var _month = DateTime.utc(DateTime.now().year, DateTime.now().month);
  var _database = <Event>[];
  var _calendars = <(Subscription, List<IcsEvent>)>[];
  var _hiddenIds = <String>{};
  String? _message;
  var _loading = false;
  var _canEdit = false;

  Event? _selected;
  String? _selectedDay;
  var _editing = false;

  var _latestLoadNumber = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final loadNumber = ++_latestLoadNumber;
    bool stale() => !mounted || loadNumber != _latestLoadNumber;
    setState(() => _loading = true);
    try {
      final canEdit = (await _store.load()).isComplete;
      if (stale()) return;
      _canEdit = canEdit;
      final hiddenIds = await _store.loadHiddenSubscriptionIds();
      if (stale()) return;
      _hiddenIds = hiddenIds;
      final loaded = await loadDatabaseAndCalendars(_store);
      if (stale()) return;
      // A calendar that failed keeps what it showed before.
      final old = {for (final (s, events) in _calendars) s.url: events};
      setState(() {
        _database = loaded.database ?? _database;
        _calendars = [
          for (final (s, events) in loaded.calendars)
            (s, events ?? old[s.url] ?? <IcsEvent>[]),
        ];
        _message = loaded.errors.isNotEmpty
            ? loaded.errors.join('\n')
            : !_canEdit && _calendars.isEmpty
                ? 'Open Settings to add your database or a calendar.'
                : null;
        _loading = false;
      });
    } catch (e) {
      if (stale()) return;
      setState(() {
        _message = 'Could not load events: $e';
        _loading = false;
      });
    }
  }

  List<Event> _visibleEventsSortedByTitle(String from, String to) {
    return [
      ..._database,
      for (final (subscription, events) in _calendars)
        if (!_hiddenIds.contains(subscription.id))
          ...eventsBetweenDaysInclusive(events, from, to, subscription.color),
    ]..sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  Future<void> _setSubscriptionVisible(String id, bool visible) async {
    setState(() {
      _hiddenIds = {..._hiddenIds};
      visible ? _hiddenIds.remove(id) : _hiddenIds.add(id);
    });
    try {
      await _store.saveHiddenSubscriptionIds(_hiddenIds);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save: $e');
    }
  }

  Widget _subscriptionToggles() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final (subscription, _) in _calendars)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: CircleAvatar(
                    backgroundColor: Color(subscription.color)),
                label: Text(subscription.name),
                selected: !_hiddenIds.contains(subscription.id),
                onSelected: (visible) =>
                    _setSubscriptionVisible(subscription.id, visible),
              ),
            ),
        ],
      ),
    );
  }

  void _close() => setState(() {
        _selected = null;
        _selectedDay = null;
        _editing = false;
      });

  void _onDayTap(DateTime day) {
    // Do not throw away a half-typed event.
    if (_editing) return;
    if (!_canEdit) {
      showMessage(context, 'Add your database in Settings to add events.');
      return;
    }
    final key = dayKey(day);
    setState(() {
      // The ID is chosen now, so trying again after a lost reply cannot
      // create a second copy.
      _selected = Event(uid: newUid(), date: key, endDate: key, title: '');
      _selectedDay = key;
      _editing = true;
    });
  }

  void _onEventTap(Event event, DateTime day) {
    if (_editing) return;
    setState(() {
      _selected = event;
      _selectedDay = dayKey(day);
    });
  }

  Future<bool> _tryDatabaseWrite(
      Future<List<Event>> Function(DatabaseSettings) change) async {
    try {
      final settings = await _store.load();
      final events = await change(settings);
      if (mounted) setState(() => _database = events);
    } catch (e) {
      if (mounted) {
        showMessage(context, 'Could not save: $e');
      }
      return false;
    }
    if (mounted) {
      _close();
      _load();
    }
    return true;
  }

  Future<void> _delete(Event event) async {
    final confirmed = await askForConfirmation(
      context,
      question: 'Delete event "${event.title}" on $_selectedDay?',
      confirmLabel: 'Delete',
    );
    if (confirmed) {
      await _tryDatabaseWrite((s) => deleteEventAndFetchAll(s, event.uid));
    }
  }

  Widget? _panel() {
    final event = _selected;
    if (event == null) return null;
    if (!_editing) {
      return EventActions(
        event: event,
        onEdit: () => setState(() => _editing = true),
        onDelete: () => _delete(event),
        onClose: _close,
      );
    }
    return EventForm(
      key: ValueKey(event.uid),
      event: event,
      trySave: (changed) =>
          _tryDatabaseWrite((s) => saveEventAndFetchAll(s, changed)),
      onCancel: _close,
    );
  }

  Future<void> _openSettings() async {
    _close();
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SettingsPage(store: _store),
    ));
    // The events in memory may belong to a different database.
    if (changed == true) _database = [];
    if (mounted) await _load();
  }

  void _shift(int months) {
    // A swipe inside the form must not change the month.
    if (_editing) return;
    _close();
    setState(() => _month = DateTime.utc(_month.year, _month.month + months));
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat.yMMMM(locale).format(_month)),
        actions: [
          IconButton.filled(
            style: _headerButtonStyle,
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous month',
            onPressed: () => _shift(-1),
          ),
          IconButton.filled(
            style: _headerButtonStyle,
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next month',
            onPressed: () => _shift(1),
          ),
          IconButton.filled(
            style: _headerButtonStyle,
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Keeps its height, so loading does not change the number of weeks.
            SizedBox(
              height: 4,
              child: _loading ? const LinearProgressIndicator() : null,
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_message!, maxLines: 6),
              ),
            Expanded(
              child: GestureDetector(
                onHorizontalDragEnd: (details) {
                  final speed = details.primaryVelocity ?? 0;
                  if (speed != 0) _shift(speed > 0 ? -1 : 1);
                },
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: MonthGrid(
                    month: _month,
                    today: DateTime.utc(now.year, now.month, now.day),
                    eventsBetween: _visibleEventsSortedByTitle,
                    keyboardHeight: MediaQuery.viewInsetsOf(context).bottom,
                    onDayTap: _onDayTap,
                    onEventTap: _onEventTap,
                    panelDay: _selectedDay,
                    panel: _panel(),
                  ),
                ),
              ),
            ),
            if (_calendars.isNotEmpty) _subscriptionToggles(),
          ],
        ),
      ),
    );
  }
}
