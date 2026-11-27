import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/entry.dart';
import '../state/journal.dart';
import '../widgets/diary.dart';
import 'editor.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen(this.id, {super.key});

  final String id;

  Future<void> remove(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete this entry?'),
          content: const Text('This removes it from your journal.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final journal = context.read<Journal>();

    unawaited(
      journal.track(
        () => journal.repository.delete(id),
        successMessage: 'Entry deleted from your journal.',
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<Journal>();
    final index = journal.entries.indexWhere((entry) => entry.id == id);
    final entry = index < 0 ? null : journal.entries[index];

    if (entry == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entry details')),
        body: const Center(
          child: Text('This entry is no longer available.'),
        ),
      );
    }

    final syncStatus = entry.pending
        ? 'Pending sync'
        : journal.cached
            ? 'Cached copy'
            : 'Synced';

    return Scaffold(
      appBar: AppBar(title: const Text('Entry details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DiaryCover(entry.name, '${entry.kind.label} · ${entry.occasion}'),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(dateLabel(context, entry.at)),
            subtitle: Text(timeLabel(context, entry.at)),
          ),
          if (entry.tag.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.sell_outlined),
              title: Text(entry.tag),
            ),
          if (entry.notes.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(entry.notes),
            ),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: Text(syncStatus),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => EntryEditor(entry: entry),
                ),
              );
            },
            icon: const Icon(Icons.edit),
            label: const Text('Edit entry'),
          ),
          TextButton.icon(
            onPressed: () => remove(context),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete entry'),
          ),
        ],
      ),
    );
  }
}
