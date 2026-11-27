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
  late final TextEditingController name, tag, notes;
  late EntryKind kind;
  late DateTime at;
  late String occasion;
  bool submitted = false;
  @override
  void initState() {
    super.initState();
    final e = widget.entry, now = DateTime.now();
    final day = widget.initialDay ?? now;
    at = e?.at ?? DateTime(day.year, day.month, day.day, now.hour, now.minute);
    kind = e?.kind ?? EntryKind.meal;
    occasion = e?.occasion ?? 'Lunch';
    name = TextEditingController(text: e?.name);
    tag = TextEditingController(text: e?.tag);
    notes = TextEditingController(text: e?.notes);
  }

  @override
  void dispose() {
    name.dispose();
    tag.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> pickDay() async {
    final d = await showDatePicker(
        context: context,
        initialDate: at,
        firstDate: DateTime(1900),
        lastDate: DateTime(2100, 12, 31));
    if (d != null && mounted)
      setState(() => at = DateTime(d.year, d.month, d.day, at.hour, at.minute));
  }

  Future<void> pickTime() async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(at));
    if (t != null && mounted)
      setState(
          () => at = DateTime(at.year, at.month, at.day, t.hour, t.minute));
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
        at: at);
    submitted = true;
    unawaited(journal
        .track(() => journal.repository.save(entry, original: original)));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Text(widget.entry == null ? 'New entry' : 'Edit entry')),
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
                              icon: Icon(Icons.restaurant)),
                          ButtonSegment(
                              value: EntryKind.drink,
                              label: Text('Drink'),
                              icon: Icon(Icons.local_cafe_outlined))
                        ],
                        selected: {
                          kind
                        },
                        onSelectionChanged: (v) =>
                            setState(() => kind = v.first)),
                    const SizedBox(height: 18),
                    TextFormField(
                        controller: name,
                        maxLength: 80,
                        decoration:
                            InputDecoration(labelText: '${kind.label} name'),
                        validator: (s) => s == null || s.trim().isEmpty
                            ? 'Enter a name for this entry.'
                            : null),
                    Wrap(
                        spacing: 6,
                        children: occasions
                            .map((s) => ChoiceChip(
                                label: Text(s),
                                selected: occasion == s,
                                onSelected: (_) =>
                                    setState(() => occasion = s)))
                            .toList()),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, children: [
                      OutlinedButton.icon(
                          onPressed: pickDay,
                          icon: const Icon(Icons.calendar_month),
                          label: Text(dateLabel(context, at))),
                      OutlinedButton.icon(
                          onPressed: pickTime,
                          icon: const Icon(Icons.schedule),
                          label: Text(timeLabel(context, at)))
                    ]),
                    const SizedBox(height: 14),
                    TextFormField(
                        controller: tag,
                        maxLength: 30,
                        decoration: const InputDecoration(
                            labelText: 'Custom tag (optional)')),
                    Wrap(
                        spacing: 6,
                        children: ['Homemade', 'Takeaway', 'Campus Lunch']
                            .map((s) => ActionChip(
                                label: Text(s), onPressed: () => tag.text = s))
                            .toList()),
                    const SizedBox(height: 16),
                    TextFormField(
                        controller: notes,
                        maxLength: 500,
                        minLines: 2,
                        maxLines: 5,
                        decoration: const InputDecoration(
                            labelText: 'Tasting notes (optional)')),
                    FilledButton.icon(
                        onPressed: save,
                        icon: const Icon(Icons.check),
                        label: const Text('Save entry'))
                  ]))));
}
