import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/discovered_item.dart';
import '../models/entry.dart';
import '../services/food_discovery_api.dart';
import '../theme/app_theme.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../widgets/custom_charts.dart';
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
  late final TextEditingController _venue;
  late final TextEditingController _calories;
  late final TextEditingController _volumeMl;
  late final TextEditingController _price;
  late final TextEditingController _notes;

  late EntryKind _kind;
  late DateTime _at;
  late String _occasion;
  late int _rating;
  late bool _isFavorite;
  late FlavourProfile _flavour;

  bool _submitted = false;
  bool _showFlavour = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    final discovery = widget.prefillDiscovery;
    final now = DateTime.now();
    final day = widget.initialDay ?? now;

    _at = entry?.at ??
        DateTime(day.year, day.month, day.day, now.hour, now.minute);
    _kind = entry?.kind ?? discovery?.kind ?? EntryKind.meal;
    _occasion = entry?.occasion ?? (_kind == EntryKind.drink ? 'Other' : 'Lunch');
    _rating = entry?.rating ?? 4;
    _isFavorite = entry?.isFavorite ?? false;
    _flavour = entry?.flavour ?? const FlavourProfile();
    _showFlavour = _flavour.hasValues;

    _name = TextEditingController(text: entry?.name ?? discovery?.name);
    _tag = TextEditingController(text: entry?.tag ?? discovery?.category ?? '');
    _venue = TextEditingController(text: entry?.venue ?? '');
    _calories = TextEditingController(
      text: (entry?.calories ?? discovery?.suggestedCalories ?? 0) > 0
          ? '${entry?.calories ?? discovery?.suggestedCalories}'
          : '',
    );
    _volumeMl = TextEditingController(
      text: (entry?.volumeMl ?? discovery?.suggestedVolumeMl ?? 0) > 0
          ? '${entry?.volumeMl ?? discovery?.suggestedVolumeMl}'
          : '',
    );
    _price = TextEditingController(
      text: (entry?.price ?? 0) > 0 ? entry!.price.toStringAsFixed(2) : '',
    );

    final prefillNotes = discovery == null
        ? null
        : [
            if (discovery.originOrGlass.isNotEmpty)
              'Style: ${discovery.originOrGlass}',
            if (discovery.ingredients.isNotEmpty)
              'Key ingredients: ${discovery.ingredients.take(6).join(", ")}',
          ].join(' · ');
    _notes = TextEditingController(text: entry?.notes ?? prefillNotes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _tag.dispose();
    _venue.dispose();
    _calories.dispose();
    _volumeMl.dispose();
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(1900),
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

  Future<void> _openApiLookupSheet() async {
    final picked = await showModalBottomSheet<DiscoveredItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _QuickApiLookupSheet(initialKind: _kind),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _kind = picked.kind;
      _name.text = picked.name;
      if (_tag.text.trim().isEmpty) {
        _tag.text = picked.category;
      }
      if (picked.suggestedCalories > 0) {
        _calories.text = '${picked.suggestedCalories}';
      }
      if (picked.suggestedVolumeMl > 0) {
        _volumeMl.text = '${picked.suggestedVolumeMl}';
      }
      if (_notes.text.trim().isEmpty && picked.ingredients.isNotEmpty) {
        _notes.text =
            'Ingredients: ${picked.ingredients.take(6).join(", ")}';
      }
    });
  }

  String? _validateIntField(String? raw, int max, String label) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    if (parsed == null || parsed < 0 || parsed > max) {
      return 'Enter 0–$max for $label.';
    }
    return null;
  }

  String? _validatePrice(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < 0 || parsed > 100000) {
      return 'Enter a valid price.';
    }
    return null;
  }

  void _save() {
    if (_submitted || !_form.currentState!.validate()) return;

    final journal = context.read<JournalViewModel>();
    final original = widget.entry;

    final entry = Entry(
      id: original?.id ?? journal.repository.newEntryId(),
      name: _name.text.trim(),
      kind: _kind,
      occasion: _occasion,
      tag: _tag.text.trim(),
      venue: _venue.text.trim(),
      rating: _rating,
      isFavorite: _isFavorite,
      calories: int.tryParse(_calories.text.trim()) ?? 0,
      volumeMl: int.tryParse(_volumeMl.text.trim()) ?? 0,
      price: double.tryParse(_price.text.trim()) ?? 0.0,
      flavour: _flavour,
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
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<EntryKind>(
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
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _openApiLookupSheet,
                    icon: const Icon(Icons.travel_explore, size: 18),
                    label: const Text('API Lookup'),
                  ),
                ],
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
              const SizedBox(height: 6),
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
                      validator: (v) => _validateIntField(v, 10000, 'calories'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _volumeMl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _kind == EntryKind.drink
                            ? 'Hydration (ml)'
                            : 'Volume (ml)',
                      ),
                      validator: (v) => _validateIntField(v, 10000, 'volume'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Cost',
                      ),
                      validator: _validatePrice,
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
                controller: _venue,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Venue or place (optional)',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  'Home Kitchen',
                  'Campus Café',
                  'Restaurant',
                  'Takeaway',
                ].map((spot) {
                  return ActionChip(
                    label: Text(spot),
                    onPressed: () => _venue.text = spot,
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tag,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Custom tag (optional)',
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
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () =>
                            setState(() => _showFlavour = !_showFlavour),
                        child: Row(
                          children: [
                            const Icon(Icons.radar, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sensory Flavour Profile (${_flavour.dominantLabel})',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Icon(
                              _showFlavour
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                            ),
                          ],
                        ),
                      ),
                      if (_showFlavour) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: FlavourRadarChart(
                            profile: _flavour,
                            size: 185,
                          ),
                        ),
                        _FlavourSlider(
                          label: 'Sweet',
                          value: _flavour.sweet,
                          onChanged: (v) => setState(
                            () => _flavour = _flavour.copyWith(sweet: v),
                          ),
                        ),
                        _FlavourSlider(
                          label: 'Savoury',
                          value: _flavour.savoury,
                          onChanged: (v) => setState(
                            () => _flavour = _flavour.copyWith(savoury: v),
                          ),
                        ),
                        _FlavourSlider(
                          label: 'Spicy',
                          value: _flavour.spicy,
                          onChanged: (v) => setState(
                            () => _flavour = _flavour.copyWith(spicy: v),
                          ),
                        ),
                        _FlavourSlider(
                          label: 'Rich',
                          value: _flavour.rich,
                          onChanged: (v) => setState(
                            () => _flavour = _flavour.copyWith(rich: v),
                          ),
                        ),
                        _FlavourSlider(
                          label: 'Refreshing',
                          value: _flavour.refreshing,
                          onChanged: (v) => setState(
                            () => _flavour = _flavour.copyWith(refreshing: v),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Tasting notes (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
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

class _FlavourSlider extends StatelessWidget {
  const _FlavourSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Slider(
            value: value.toDouble(),
            min: 0,
            max: 5,
            divisions: 5,
            label: '$value',
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        SizedBox(
          width: 22,
          child: Text(
            '$value',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
      ],
    );
  }
}

class _QuickApiLookupSheet extends StatefulWidget {
  const _QuickApiLookupSheet({required this.initialKind});
  final EntryKind initialKind;

  @override
  State<_QuickApiLookupSheet> createState() => _QuickApiLookupSheetState();
}

class _QuickApiLookupSheetState extends State<_QuickApiLookupSheet> {
  final _api = FoodDiscoveryApiService();
  final _query = TextEditingController();
  late EntryKind _kind;
  List<DiscoveredItem> _items = [];
  bool _loading = true;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _runSearch();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    setState(() => _loading = true);
    final res = await _api.search(kind: _kind, query: _query.text);
    if (!mounted) return;
    setState(() {
      _items = res.items;
      _notice = res.notice;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SizedBox(
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Auto-Fill from ${_kind == EntryKind.meal ? "TheMealDB" : "TheCocktailDB"} API',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _query,
              onSubmitted: (_) => _runSearch(),
              decoration: InputDecoration(
                hintText: 'Search food or drink…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _runSearch,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            if (_notice != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _notice!,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? const Center(child: Text('No matching catalog items.'))
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return ListTile(
                              leading: Icon(item.kind.icon),
                              title: Text(item.name),
                              subtitle: Text(
                                [
                                  item.category,
                                  if (item.suggestedCalories > 0)
                                    '~${item.suggestedCalories} kcal',
                                  if (item.suggestedVolumeMl > 0)
                                    '${item.suggestedVolumeMl} ml',
                                ].join(' · '),
                              ),
                              trailing: const Icon(Icons.download_done),
                              onTap: () => Navigator.pop(context, item),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
