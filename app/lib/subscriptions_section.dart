import 'package:flutter/material.dart';

import 'settings_store.dart';
import 'subscription.dart';
import 'ui_helpers.dart';

const _colors = [
  0xFF1E88E5,
  0xFF43A047,
  0xFFE53935,
  0xFF8E24AA,
  0xFFFB8C00,
  0xFF00897B,
];

class SubscriptionsSection extends StatefulWidget {
  const SubscriptionsSection({super.key, required this.store});

  final SettingsStore store;

  @override
  State<SubscriptionsSection> createState() => _SubscriptionsSectionState();
}

class _SubscriptionsSectionState extends State<SubscriptionsSection> {
  // Null until loaded, so an early tap cannot overwrite the stored list.
  List<Subscription>? _list;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final list = await widget.store.loadSubscriptions();
      if (mounted) setState(() => _list = list);
    } catch (e) {
      _showIfMounted('Could not read subscriptions: $e');
    }
  }

  void _showIfMounted(String text) {
    if (mounted) showMessage(context, text);
  }

  Future<void> _saveAndShow(List<Subscription> list) async {
    try {
      await widget.store.saveSubscriptions(list);
      if (mounted) setState(() => _list = list);
    } catch (e) {
      _showIfMounted('Could not save: $e');
    }
  }

  Future<void> _edit([Subscription? old]) async {
    final result = await showDialog<Subscription>(
      context: context,
      builder: (_) => _EditDialog(old: old, startingColorIndex: _list!.length),
    );
    if (result == null || !mounted) return;
    await _saveAndShow([
      for (final s in _list!) s.id == result.id ? result : s,
      if (old == null) result,
    ]);
  }

  Future<void> _remove(Subscription s) async {
    final confirmed = await askForConfirmation(
      context,
      question: 'Remove ${s.name}?',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;
    await _saveAndShow([
      for (final other in _list!)
        if (other.id != s.id) other,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Subscriptions', style: Theme.of(context).textTheme.titleMedium),
        for (final s in list ?? <Subscription>[])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: Color(s.color), radius: 10),
            title: Text(s.name),
            onTap: () => _edit(s),
            trailing: IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Remove',
              onPressed: () => _remove(s),
            ),
          ),
        OutlinedButton.icon(
          onPressed: list == null ? null : () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Add calendar link'),
        ),
      ],
    );
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({this.old, required this.startingColorIndex});

  final Subscription? old;

  final int startingColorIndex;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _form = GlobalKey<FormState>();
  var _urlVisible = false;
  late final _name = TextEditingController(text: widget.old?.name ?? '');
  late final _url = TextEditingController(text: widget.old?.url ?? '');
  late var _color =
      widget.old?.color ?? _colors[widget.startingColorIndex % _colors.length];

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    super.dispose();
  }

  void _done() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      Subscription(
        id: widget.old?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
        name: _name.text.trim(),
        url: _url.text.trim(),
        color: _color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.old == null ? 'Add calendar' : 'Edit calendar'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: requireText,
              ),
              TextFormField(
                controller: _url,
                decoration: InputDecoration(
                  labelText: 'Link (https or webcal)',
                  suffixIcon: IconButton(
                    icon: Icon(
                        _urlVisible ? Icons.visibility_off : Icons.visibility),
                    tooltip: _urlVisible ? 'Hide link' : 'Show link',
                    onPressed: () =>
                        setState(() => _urlVisible = !_urlVisible),
                  ),
                ),
                // Google's address is a secret.
                obscureText: !_urlVisible,
                autocorrect: false,
                enableSuggestions: false,
                validator: (v) =>
                    parseCalendarLinkOrNull(v ?? '') == null
                        ? 'Enter a calendar link'
                        : null,
              ),
              const SizedBox(height: 12),
              Wrap(
                children: [
                  for (final color in _colors)
                    IconButton(
                      icon: Icon(
                        color == _color ? Icons.check_circle : Icons.circle,
                        color: Color(color),
                      ),
                      onPressed: () => setState(() => _color = color),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(onPressed: _done, child: const Text('Save')),
      ],
    );
  }
}
