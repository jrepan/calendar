import 'package:flutter/material.dart';

import 'dates.dart';
import 'event.dart';
import 'theme.dart';

class EventActions extends StatelessWidget {
  const EventActions({
    super.key,
    required this.event,
    required this.onEdit,
    required this.onDelete,
    required this.onClose,
  });

  final Event event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(event.title),
        subtitle: Text(event.date == event.endDate
            ? event.date
            : '${event.date} to ${event.endDate}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
                icon: const Icon(Icons.edit, color: editColor),
                tooltip: 'Edit event',
                onPressed: onEdit),
            IconButton(
                icon: const Icon(Icons.delete, color: deleteColor),
                tooltip: 'Remove event',
                onPressed: onDelete),
            IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Close',
                onPressed: onClose),
          ],
        ),
      ),
    );
  }
}

class EventForm extends StatefulWidget {
  const EventForm({
    super.key,
    required this.event,
    required this.trySave,
    required this.onCancel,
  });

  final Event event;

  final Future<bool> Function(Event) trySave;
  final VoidCallback onCancel;

  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  late final _title = TextEditingController(text: widget.event.title);
  late var _date = widget.event.date;
  late var _endDate = widget.event.endDate;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick(String current, void Function(String) assign) async {
    final initial = DateTime.parse(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      // Wide enough for any stored date.
      firstDate: DateTime(initial.year < 1900 ? initial.year : 1900),
      lastDate: DateTime(initial.year > 2200 ? initial.year : 2200, 12, 31),
    );
    if (picked != null && mounted) setState(() => assign(dayKey(picked)));
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _title.text.trim();
    final error = title.isEmpty
        ? 'Provide a date and a title'
        : _endDate.compareTo(_date) < 0
            ? 'End date must be after or equal to start date'
            : null;
    setState(() {
      _error = error;
      _saving = error == null;
    });
    if (error != null) return;
    final saved = await widget.trySave(Event(
      uid: widget.event.uid,
      date: _date,
      endDate: _endDate,
      title: title,
    ));
    if (!saved && mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => _pick(_date, (d) => _date = d),
                  child: Text(_date),
                ),
                const Text('to'),
                OutlinedButton(
                  onPressed: () => _pick(_endDate, (d) => _endDate = d),
                  child: Text(_endDate),
                ),
              ],
            ),
            TextField(
              controller: _title,
              autofocus: true,
              decoration:
                  InputDecoration(labelText: 'Title', errorText: _error),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                    onPressed: _saving ? null : widget.onCancel,
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Save')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
