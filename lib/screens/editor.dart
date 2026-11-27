import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/entry.dart';
import '../state/journal.dart';
import '../widgets/diary.dart';

class EntryEditor extends StatefulWidget {
  const EntryEditor({super.key, this.entry, this.initialDay});

  final Entry? entry;
  final DateTime? initialDay;

  @override
  State<EntryEditor> createState() => _EditorState();
}

class _EditorState extends State<EntryEditor> {
  final form = GlobalKey<FormState>();

  late final TextEditingController name;
  late final TextEditingController tag;
  late final TextEditingController notes;
  late EntryKind kind;
  late DateTime at;
  late String occasion;

  bool submitted = false;

  @override
  void initState() {
    super.initState();

    final entry = widget.entry;
    final now = DateTime.now();
    final day = widget.initialDay ?? now;

    at = entry?.at ??
        DateTime(day.year, day.month, day.day, now.hour, now.minute);
    kind = entry?.kind ?? EntryKind.meal;
    occasion = entry?.occasion ?? 'Lunch';

    name = TextEditingController(text: entry?.name);
    tag = TextEditingController(text: entry?.tag);
    notes = TextEditingController(text: entry?.notes);
  }

  @override
  void dispose() {
    name.dispose();
    tag.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> pickDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: at,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );

    if (date == null || !mounted) return;

    setState(() {
      at = DateTime(date.year, date.month, date.day, at.hour, at.minute);
    });
  }

  Future<void> pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(at),
    );

    if (time == null || !mounted) return;

    setState(() {
      at = DateTime(at.year, at.month, at.day, time.hour, time.minute);
    });
  }

  void save() {
    if (submitted || !form.currentState!.validate()) return;

    final journal = context.read<Journal>();
    final original = widget.entry;

    final entry = Entry(
      id: original?.id ?? journal.repository.newId(),
      name: name.text.trim(),
      kind: kind,
      occasion: occasion,
      tag: tag.text.trim(),
      notes: notes.text.trim(),
      at: at,
    );

    submitted = true;

    // Allow the form to close while an offline write waits for Firebase.
    unawaited(
      journal.track(
        () => journal.repository.save(entry, original: original),
        successMessage: original == null
            ? 'Entry added to your journal.'
            : 'Entry updated.',
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? 'New entry' : 'Edit entry'),
      ),
      body: Form(
        key: form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<EntryKind>(
                segments: const [
                  ButtonSegment(
                    value: EntryKind.meal,
                    label: Text('Meal'),
                    icon: Icon(Icons.restaurant),
                  ),
                  ButtonSegment(
                    value: EntryKind.drink,
                    label: Text('Drink'),
                    icon: Icon(Icons.local_cafe_outlined),
                  ),
                ],
                selected: {kind},
                onSelectionChanged: (value) {
                  setState(() => kind = value.first);
                },
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: name,
                maxLength: 80,
                decoration: InputDecoration(labelText: '${kind.label} name'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a name for this entry.';
                  }
                  return null;
                },
              ),
              Wrap(
                spacing: 6,
                children: occasions.map((item) {
                  return ChoiceChip(
                    label: Text(item),
                    selected: occasion == item,
                    onSelected: (_) => setState(() => occasion = item),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: pickDay,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(dateLabel(context, at)),
                  ),
                  OutlinedButton.icon(
                    onPressed: pickTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(timeLabel(context, at)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: tag,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Custom tag (optional)',
                ),
              ),
              Wrap(
                spacing: 6,
                children: ['Homemade', 'Takeaway', 'Campus Lunch'].map((item) {
                  return ActionChip(
                    label: Text(item),
                    onPressed: () => tag.text = item,
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: notes,
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Tasting notes (optional)',
                ),
              ),
              FilledButton.icon(
                onPressed: save,
                icon: const Icon(Icons.check),
                label: const Text('Save entry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
