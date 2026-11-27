enum EntryKind { meal, drink }

extension KindLabel on EntryKind {
  String get label => this == EntryKind.meal ? 'Meal' : 'Drink';
}

const occasions = ['Breakfast', 'Lunch', 'Dinner', 'Snack', 'Other'];

DateTime dayOf(DateTime date) => DateTime(date.year, date.month, date.day);
DateTime offsetDay(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);
DateTime mondayOf(DateTime date) => offsetDay(date, 1 - date.weekday);

class Entry {
  const Entry(
      {required this.id,
      required this.name,
      required this.kind,
      required this.at,
      required this.occasion,
      this.tag = '',
      this.notes = '',
      this.pending = false});
  final String id, name, occasion, tag, notes;
  final EntryKind kind;
  final DateTime at;
  final bool pending;
}

List<Entry> entriesForDay(List<Entry> entries, DateTime day,
        [String tag = '']) =>
    entries
        .where((e) =>
            dayOf(e.at) == dayOf(day) &&
            (tag.isEmpty || e.tag.toLowerCase() == tag.toLowerCase()))
        .toList();

List<Entry> entriesForWeek(List<Entry> entries, DateTime day) {
  final start = mondayOf(day);
  final end = offsetDay(start, 7);
  return entries
      .where((e) => !e.at.isBefore(start) && e.at.isBefore(end))
      .toList();
}
