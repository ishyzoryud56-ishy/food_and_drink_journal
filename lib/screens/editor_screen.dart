import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/discovered_item.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/diary_header.dart';

class EntryEditorScreen extends StatefulWidget {
  const EntryEditorScreen({
    super.key,
    this.entry,
    this.initialDay,
    this.prefillDiscovery,
  });

  final Entry? entry;
  final DateTime? initialDay;
  final DiscoveredItem? prefillDiscovery;

  @override
  State<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends State<EntryEditorScreen> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _tag;
  late final TextEditingController _calories;
  late final TextEditingController _volumeMl;
  late final TextEditingController _notes;

  late EntryKind _kind;
  late DateTime _at;
  late String _occasion;
  late int _rating;
  late bool _isFavorite;

  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    final idea = widget.prefillDiscovery;
    final now = DateTime.now();
    final day = widget.initialDay ?? now;

    _at = entry?.at ??
        DateTime(
          day.year,
          day.month,
          day.day,
          now.hour,
          now.minute,
          now.second,
          now.millisecond,
        );
    _kind = entry?.kind ?? idea?.kind ?? EntryKind.meal;
    _occasion =
        entry?.occasion ?? (_kind == EntryKind.drink ? 'Other' : 'Lunch');
    _rating = entry?.rating ?? 4;
    _isFavorite = entry?.isFavorite ?? false;

    _name = TextEditingController(text: entry?.name ?? idea?.name);
    _tag = TextEditingController(text: entry?.tag ?? idea?.category ?? '');
    _calories = TextEditingController(
      text: (entry?.calories ?? idea?.suggestedCalories ?? 0) > 0
          ? '${entry?.calories ?? idea?.suggestedCalories}'
          : '',
    );
    _volumeMl = TextEditingController(
      text: (entry?.volumeMl ?? idea?.suggestedVolumeMl ?? 0) > 0
          ? '${entry?.volumeMl ?? idea?.suggestedVolumeMl}'
          : '',
    );

    final prefillNotes = (idea != null && idea.ingredients.isNotEmpty)
        ? 'Ingredients: ${idea.ingredients.take(6).join(", ")}'
        : '';
    _notes = TextEditingController(text: entry?.notes ?? prefillNotes);
  }

  @override
  void dispose() {
    _name.dispose();
    _tag.dispose();
    _calories.dispose();
    _volumeMl.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (date == null || !mounted) return;
    setState(() {
      _at = DateTime(date.year, date.month, date.day, _at.hour, _at.minute);
    });
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
    );
    if (time == null || !mounted) return;
    setState(() {
      _at = DateTime(_at.year, _at.month, _at.day, time.hour, time.minute);
    });
  }

  String? _validateNumber(String? raw, int max, String label) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    if (parsed == null || parsed < 0 || parsed > max) {
      return 'Enter 0–$max for $label.';
    }
    return null;
  }

  void _save() {
    if (_submitted || !_form.currentState!.validate()) return;

    final journal = context.read<JournalViewModel>();
    final original = widget.entry;
    final cleanName = _name.text.trim();

    final entry = Entry(
      id: original?.id ?? journal.repository.createEntryId(cleanName, _at),
      name: cleanName,
      kind: _kind,
      occasion: _occasion,
      tag: _tag.text.trim(),
      rating: _rating,
      isFavorite: _isFavorite,
      calories: int.tryParse(_calories.text.trim()) ?? 0,
      volumeMl: int.tryParse(_volumeMl.text.trim()) ?? 0,
      notes: _notes.text.trim(),
      at: _at,
    );

    _submitted = true;
    unawaited(
      journal.track(
        () => journal.repository.saveEntry(entry, original: original),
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
        actions: [
          IconButton(
            tooltip: _isFavorite ? 'Remove favourite' : 'Mark as favourite',
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? AppColors.berry : null,
            ),
          ),
        ],
      ),
      body: Form(
        key: _form,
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
                selected: {_kind},
                onSelectionChanged: (value) {
                  setState(() => _kind = value.first);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: '${_kind.label} name',
                  prefixIcon: Icon(_kind.icon),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a name for this entry.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    'Rating:',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(5, (index) {
                    final star = index + 1;
                    return IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: '$star stars',
                      onPressed: () => setState(() => _rating = star),
                      icon: Icon(
                        star <= _rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: AppColors.honey,
                        size: 28,
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: occasions.map((item) {
                  return ChoiceChip(
                    label: Text(item),
                    selected: _occasion == item,
                    onSelected: (_) => setState(() => _occasion = item),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickDay,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(dateLabel(context, _at)),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(timeLabel(context, _at)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _calories,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Calories (kcal)',
                      ),
                      validator: (v) => _validateNumber(v, 10000, 'calories'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _volumeMl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _kind == EntryKind.drink
                            ? 'Amount (ml)'
                            : 'Drink / soup (ml)',
                      ),
                      validator: (v) => _validateNumber(v, 10000, 'volume'),
                    ),
                  ),
                ],
              ),
              if (_kind == EntryKind.drink) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [200, 250, 330, 500].map((ml) {
                    return ActionChip(
                      label: Text('$ml ml'),
                      onPressed: () => setState(() => _volumeMl.text = '$ml'),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _tag,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Tag (optional)',
                  prefixIcon: Icon(Icons.sell_outlined),
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  'Homemade',
                  'Takeaway',
                  'Campus Lunch',
                  'Hydration',
                  'Healthy',
                ].map((item) {
                  return ActionChip(
                    label: Text(item),
                    onPressed: () => _tag.text = item,
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _save,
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
