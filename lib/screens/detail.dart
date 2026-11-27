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
    final yes = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
                title: const Text('Delete this entry?'),
                content: const Text('This removes it from your journal.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Keep')),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Delete'))
                ]));
    if (yes != true || !context.mounted) return;
    final journal = context.read<Journal>();
    unawaited(journal.track(() => journal.repository.delete(id)));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final j = context.watch<Journal>();
    final index = j.entries.indexWhere((entry) => entry.id == id);
    final e = index < 0 ? null : j.entries[index];
    return Scaffold(
        appBar: AppBar(title: const Text('Entry details')),
        body: e == null
            ? const Center(child: Text('This entry is no longer available.'))
            : ListView(padding: const EdgeInsets.all(20), children: [
                DiaryCover(e.name, '${e.kind.label} · ${e.occasion}'),
                ListTile(
                    leading: const Icon(Icons.schedule),
                    title: Text(dateLabel(context, e.at)),
                    subtitle: Text(timeLabel(context, e.at))),
                if (e.tag.isNotEmpty)
                  ListTile(
                      leading: const Icon(Icons.sell_outlined),
                      title: Text(e.tag)),
                if (e.notes.isNotEmpty)
                  ListTile(
                      leading: const Icon(Icons.edit_note),
                      title: Text(e.notes)),
                ListTile(
                    leading: const Icon(Icons.cloud_outlined),
                    title: Text(e.pending
                        ? 'Pending sync'
                        : j.cached
                            ? 'Cached copy'
                            : 'Synced')),
                FilledButton.icon(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => EntryEditor(entry: e))),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit entry')),
                TextButton.icon(
                    onPressed: () => remove(context),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete entry'))
              ]));
  }
}
