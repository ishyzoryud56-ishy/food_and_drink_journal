import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_and_drink_journal/data/entry.dart';
import 'package:food_and_drink_journal/screens/editor.dart';
import 'package:food_and_drink_journal/widgets/diary.dart';

void main() {
  final monday = DateTime(2026, 11, 23);
  Entry meal(int offset, {String tag = 'Homemade'}) => Entry(
      id: '$offset',
      name: 'Rice',
      kind: EntryKind.meal,
      at: offsetDay(monday, offset),
      occasion: 'Lunch',
      tag: tag);
  final sample = [meal(-1), meal(0), meal(0, tag: 'Campus'), meal(6), meal(7)];
  test('Monday starts its own week', () => expect(mondayOf(monday), monday));
  test('Sunday belongs to preceding Monday',
      () => expect(mondayOf(offsetDay(monday, 6)), monday));
  test('Week spans a year boundary',
      () => expect(mondayOf(DateTime(2027, 1, 1)), DateTime(2026, 12, 28)));
  test('Both week boundaries are respected',
      () => expect(entriesForWeek(sample, monday).length, 3));
  test('Filters by local calendar day',
      () => expect(entriesForDay(sample, monday).length, 2));
  test('Tag filtering ignores case',
      () => expect(entriesForDay(sample, monday, 'campus').length, 1));
  test('Empty date returns no entries',
      () => expect(entriesForDay(sample, offsetDay(monday, 4)), isEmpty));
  testWidgets('Calendar selection returns tapped date', (tester) async {
    DateTime? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WeekStrip(
                day: monday, entries: sample, onDay: (d) => selected = d))));
    await tester.tap(find.text('26'));
    expect(selected, DateTime(2026, 11, 26));
  });
  testWidgets('Drink selector changes the name field', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EntryEditor()));
    await tester.tap(find.text('Drink'));
    await tester.pumpAndSettle();
    expect(find.text('Drink name'), findsOneWidget);
  });
  testWidgets('Blank entry is rejected before writing', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EntryEditor()));
    await tester.ensureVisible(find.text('Save entry'));
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enter a name for this entry.'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name for this entry.'), findsOneWidget);
  });
}
