import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/daily_goals.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../viewmodels/journal_viewmodel.dart';
import '../viewmodels/theme_viewmodel.dart';
import '../widgets/diary_header.dart';

class GoalsPresetsScreen extends StatefulWidget {
  const GoalsPresetsScreen({super.key});

  @override
  State<GoalsPresetsScreen> createState() => _GoalsPresetsScreenState();
}

class _GoalsPresetsScreenState extends State<GoalsPresetsScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    if (_signingOut) return;
    final journal = context.read<JournalViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    if (journal.hasPendingChanges) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Reconnect and let pending changes sync before signing out.',
          ),
        ),
      );
      return;
    }

    setState(() => _signingOut = true);
    try {
      await FirebaseAuth.instance.signOut();
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('You have signed out.')),
        );
      }
    } catch (e) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(explainError(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  Future<void> _editGoalsDialog(
    BuildContext context,
    JournalViewModel journal,
  ) async {
    final current = journal.goals;
    final waterCtrl = TextEditingController(text: '${current.waterTargetMl}');
    final kcalCtrl = TextEditingController(text: '${current.calorieTarget}');
    final mealCtrl = TextEditingController(text: '${current.mealTarget}');
    var currency = current.currency;
    final formKey = GlobalKey<FormState>();

    final updated = await showDialog<DailyGoals>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Daily Targets'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: waterCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Daily hydration target (ml)',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 250 || n > 15000) {
                            return 'Enter 250–15000 ml.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: kcalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Daily energy target (kcal)',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 500 || n > 15000) {
                            return 'Enter 500–15000 kcal.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: mealCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Daily meal target (1–12)',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n < 1 || n > 12) {
                            return 'Enter 1–12 meals.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue:
                            const ['£', '\$', '€', 'Rs'].contains(currency)
                                ? currency
                                : '£',
                        decoration: const InputDecoration(
                          labelText: 'Currency symbol',
                        ),
                        items: const ['£', '\$', '€', 'Rs']
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => currency = val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(
                      dialogContext,
                      DailyGoals(
                        waterTargetMl: int.parse(waterCtrl.text.trim()),
                        calorieTarget: int.parse(kcalCtrl.text.trim()),
                        mealTarget: int.parse(mealCtrl.text.trim()),
                        currency: currency,
                      ),
                    );
                  },
                  child: const Text('Save targets'),
                ),
              ],
            );
          },
        );
      },
    );

    if (updated != null) {
      await journal.track(
        () => journal.repository.saveGoals(updated),
        successMessage: 'Daily wellness targets updated.',
      );
    }
  }

  Future<void> _openPresetEditor(
    BuildContext context,
    JournalViewModel journal, {
    QuickPreset? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final tagCtrl = TextEditingController(text: existing?.tag ?? '');
    final venueCtrl = TextEditingController(text: existing?.venue ?? '');
    final kcalCtrl = TextEditingController(
      text: (existing?.calories ?? 0) > 0 ? '${existing!.calories}' : '',
    );
    final mlCtrl = TextEditingController(
      text: (existing?.volumeMl ?? 0) > 0 ? '${existing!.volumeMl}' : '',
    );
    var kind = existing?.kind ?? EntryKind.drink;
    var occasion = existing?.occasion ?? 'Breakfast';
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<QuickPreset>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'New Quick-Log Preset' : 'Edit Preset',
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SegmentedButton<EntryKind>(
                        segments: const [
                          ButtonSegment(
                            value: EntryKind.meal,
                            label: Text('Meal'),
                          ),
                          ButtonSegment(
                            value: EntryKind.drink,
                            label: Text('Drink'),
                          ),
                        ],
                        selected: {kind},
                        onSelectionChanged: (s) =>
                            setDialogState(() => kind = s.first),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameCtrl,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Preset name',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'Enter a preset name.'
                                : null,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: occasion,
                        decoration: const InputDecoration(
                          labelText: 'Default occasion',
                        ),
                        items: occasions
                            .map(
                              (o) => DropdownMenuItem(value: o, child: Text(o)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => occasion = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: kcalCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Calories',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: mlCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Volume (ml)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: tagCtrl,
                        maxLength: 30,
                        decoration: const InputDecoration(
                          labelText: 'Tag (optional)',
                        ),
                      ),
                      TextFormField(
                        controller: venueCtrl,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          labelText: 'Venue (optional)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(
                      dialogContext,
                      QuickPreset(
                        id: existing?.id ?? journal.repository.newPresetId(),
                        name: nameCtrl.text.trim(),
                        kind: kind,
                        occasion: occasion,
                        tag: tagCtrl.text.trim(),
                        venue: venueCtrl.text.trim(),
                        calories:
                            (int.tryParse(kcalCtrl.text.trim()) ?? 0).clamp(0, 10000),
                        volumeMl:
                            (int.tryParse(mlCtrl.text.trim()) ?? 0).clamp(0, 10000),
                        createdAt: existing?.createdAt ?? DateTime.now(),
                      ),
                    );
                  },
                  child: const Text('Save preset'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != null) {
      await journal.track(
        () => journal.repository.savePreset(saved),
        successMessage: existing == null
            ? 'Created preset "${saved.name}".'
            : 'Updated preset "${saved.name}".',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalViewModel>();
    final themeVm = context.watch<ThemeViewModel>();
    final goals = journal.goals;
    String? userEmail;
    try {
      userEmail = FirebaseAuth.instance.currentUser?.email;
    } catch (_) {
      userEmail = null;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        DiaryCover(
          'Goals, Presets & Sync',
          userEmail ?? 'Personalise daily targets, templates & appearance.',
          badge: 'Settings & Offline Center',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Daily Targets',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _editGoalsDialog(context, journal),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Edit'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Hydration goal: ${goals.waterTargetMl} ml / day'),
                Text('Calorie goal: ${goals.calorieTarget} kcal / day'),
                Text(
                  'Meal goal: ${goals.mealTarget} meals / day  ·  Currency: ${goals.currency}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Quick-Log Presets (${journal.presets.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            FilledButton.icon(
              onPressed: () => _openPresetEditor(context, journal),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Preset'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (journal.presets.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No presets created yet. Add your favourite coffee, breakfast, or water bottle above for 1-tap logging on Today.',
              ),
            ),
          )
        else
          ...journal.presets.map((preset) {
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: preset.kind == EntryKind.meal
                      ? AppColors.softRust
                      : AppColors.softHydration,
                  child: Icon(
                    preset.kind.icon,
                    color: preset.kind == EntryKind.meal
                        ? AppColors.rust
                        : AppColors.hydration,
                  ),
                ),
                title: Text(
                  preset.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    preset.kind.label,
                    preset.occasion,
                    if (preset.volumeMl > 0) '${preset.volumeMl} ml',
                    if (preset.calories > 0) '${preset.calories} kcal',
                    if (preset.pending) 'Pending sync',
                  ].join(' · '),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Log now',
                      onPressed: () => journal.logFromPreset(preset),
                      icon: const Icon(Icons.add_task),
                    ),
                    IconButton(
                      tooltip: 'Edit preset',
                      onPressed: () => _openPresetEditor(
                        context,
                        journal,
                        existing: preset,
                      ),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete preset',
                      onPressed: () => journal.track(
                        () => journal.repository.deletePreset(preset.id),
                        successMessage: 'Deleted preset "${preset.name}".',
                      ),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto_outlined),
                    ),
                  ],
                  selected: {themeVm.mode},
                  onSelectionChanged: (s) => themeVm.setMode(s.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cloud Firestore & Offline Sync Inspector',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Status: ${journal.hasPendingChanges ? "Pending Sync (${journal.pendingCount} queued)" : journal.cached ? "Offline Cache Active" : "Online & Synced"}',
                ),
                Text(
                  'Total entries: ${journal.entries.length}  ·  Presets: ${journal.presets.length}  ·  Offline bookmarks: ${journal.bookmarks.length}',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: journal.listen,
                      icon: const Icon(Icons.sync),
                      label: const Text('Refresh Sync Listener'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _signingOut ? null : _signOut,
                      icon: const Icon(Icons.logout),
                      label: Text(_signingOut ? 'Signing out…' : 'Sign out'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
