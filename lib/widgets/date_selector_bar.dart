import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/entry.dart';
import '../theme/app_theme.dart';

/// Prominent interactive Date Selector widget combining:
/// 1. One-tap Material Calendar Date Picker ("Select Date")
/// 2. Expandable Week / Full Month calendar grid with meal & drink dots
/// 3. Previous / Next day & period navigation + instant "Today" reset chip
class DateSelectorBar extends StatefulWidget {
  const DateSelectorBar({
    super.key,
    required this.selectedDate,
    required this.entries,
    required this.onDateSelected,
    this.initiallyExpandedMonth = false,
  });

  final DateTime selectedDate;
  final List<Entry> entries;
  final ValueChanged<DateTime> onDateSelected;
  final bool initiallyExpandedMonth;

  @override
  State<DateSelectorBar> createState() => _DateSelectorBarState();
}

class _DateSelectorBarState extends State<DateSelectorBar> {
  late bool _monthView;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _monthView = widget.initiallyExpandedMonth;
    _visibleMonth = firstOfMonth(widget.selectedDate);
  }

  @override
  void didUpdateWidget(covariant DateSelectorBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (dayOf(oldWidget.selectedDate) != dayOf(widget.selectedDate)) {
      _visibleMonth = firstOfMonth(widget.selectedDate);
    }
  }

  Future<void> _openCalendarPicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.selectedDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Select journal date',
      confirmText: 'View journal',
    );
    if (picked != null) {
      widget.onDateSelected(dayOf(picked));
    }
  }

  void _stepPeriod(int direction) {
    if (_monthView) {
      setState(() {
        _visibleMonth = DateTime(
          _visibleMonth.year,
          _visibleMonth.month + direction,
          1,
        );
      });
    } else {
      widget.onDateSelected(offsetDay(widget.selectedDate, direction * 7));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = dayOf(DateTime.now());
    final selected = dayOf(widget.selectedDate);
    final isToday = selected == today;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fullDate = DateFormat('EEE, d MMM yyyy').format(selected);
    final monthTitle = DateFormat('MMMM yyyy').format(
      _monthView ? _visibleMonth : selected,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('select_date_picker_btn'),
                  onPressed: _openCalendarPicker,
                  icon: const Icon(Icons.calendar_month, size: 19),
                  label: Text('Select Date · $fullDate'),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isToday)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          key: const Key('jump_today_chip'),
                          avatar: const Icon(Icons.today, size: 16),
                          label: const Text('Today'),
                          onPressed: () => widget.onDateSelected(today),
                        ),
                      ),
                    OutlinedButton.icon(
                      key: const Key('toggle_calendar_mode_btn'),
                      onPressed: () => setState(() => _monthView = !_monthView),
                      icon: Icon(
                        _monthView
                            ? Icons.view_week_outlined
                            : Icons.calendar_view_month,
                        size: 18,
                      ),
                      label: Text(_monthView ? 'Week' : 'Month'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  tooltip: _monthView ? 'Previous month' : 'Previous week',
                  onPressed: () => _stepPeriod(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Previous day',
                  onPressed: () =>
                      widget.onDateSelected(offsetDay(selected, -1)),
                  icon: const Icon(Icons.keyboard_arrow_left, size: 20),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _monthView
                          ? monthTitle
                          : 'Week of ${DateFormat('d MMM yyyy').format(mondayOf(selected))}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next day',
                  onPressed: () =>
                      widget.onDateSelected(offsetDay(selected, 1)),
                  icon: const Icon(Icons.keyboard_arrow_right, size: 20),
                ),
                IconButton(
                  tooltip: _monthView ? 'Next month' : 'Next week',
                  onPressed: () => _stepPeriod(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (_monthView)
              _MonthCalendarGrid(
                visibleMonth: _visibleMonth,
                selectedDate: selected,
                today: today,
                entries: widget.entries,
                onDaySelected: widget.onDateSelected,
              )
            else
              WeekStrip(
                day: selected,
                entries: widget.entries,
                onDay: widget.onDateSelected,
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LegendDot(
                  color: isDark ? AppColors.darkRust : AppColors.rust,
                  label: 'Meal logged',
                ),
                const SizedBox(width: 16),
                _LegendDot(
                  color: isDark ? AppColors.darkHydration : AppColors.hydration,
                  label: 'Drink logged',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 3.5, backgroundColor: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}

class _MonthCalendarGrid extends StatelessWidget {
  const _MonthCalendarGrid({
    required this.visibleMonth,
    required this.selectedDate,
    required this.today,
    required this.entries,
    required this.onDaySelected,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final DateTime today;
  final List<Entry> entries;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final cells = daysInMonthGrid(visibleMonth);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Row(
          children: weekdays
              .map(
                (label) => Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        label.substring(0, 2),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cells.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 44,
          ),
          itemBuilder: (context, index) {
            final date = cells[index];
            final inMonth = date.month == visibleMonth.month;
            final isSelected = date == selectedDate;
            final isToday = date == today;
            final dayEntries = entriesForDay(entries, date);
            final hasMeal = dayEntries.any((e) => e.kind == EntryKind.meal);
            final hasDrink = dayEntries.any((e) => e.kind == EntryKind.drink);

            final fgColor = isSelected
                ? scheme.onPrimary
                : inMonth
                    ? scheme.onSurface
                    : scheme.onSurface.withValues(alpha: 0.35);

            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onDaySelected(date),
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? scheme.primary
                      : isToday
                          ? scheme.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isToday && !isSelected
                      ? Border.all(color: scheme.primary, width: 1.2)
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: fgColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (hasMeal)
                          Container(
                            width: 4.5,
                            height: 4.5,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? scheme.onPrimary
                                  : (isDark
                                      ? AppColors.darkRust
                                      : AppColors.rust),
                            ),
                          ),
                        if (hasDrink)
                          Container(
                            width: 4.5,
                            height: 4.5,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? scheme.onPrimary
                                  : (isDark
                                      ? AppColors.darkHydration
                                      : AppColors.hydration),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Custom 7-day Monday-to-Sunday selectable strip with separate Meal and Drink
/// activity dots and full accessibility semantics.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.day,
    required this.entries,
    required this.onDay,
  });

  final DateTime day;
  final List<Entry> entries;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final start = mondayOf(day);
    final today = dayOf(DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: List.generate(7, (i) {
        final date = offsetDay(start, i);
        final selected = date == dayOf(day);
        final isToday = date == today;
        final dayEntries = entriesForDay(entries, date);
        final hasMeal = dayEntries.any((e) => e.kind == EntryKind.meal);
        final hasDrink = dayEntries.any((e) => e.kind == EntryKind.drink);
        final marked = dayEntries.isNotEmpty;
        final color = selected ? scheme.onPrimary : scheme.onSurface;

        return Expanded(
          child: Semantics(
            button: true,
            selected: selected,
            label:
                '${MaterialLocalizations.of(context).formatMediumDate(date)}'
                '${marked ? ", has entries" : ""}',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onDay(date),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primary
                      : isToday
                          ? scheme.primary.withValues(alpha: 0.10)
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: isToday && !selected
                      ? Border.all(color: scheme.primary, width: 1.2)
                      : null,
                ),
                child: Column(
                  children: [
                    Text(
                      weekdays[i].substring(0, 1),
                      style: TextStyle(
                        color: color.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 6,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (hasMeal)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? scheme.onPrimary
                                    : (isDark
                                        ? AppColors.darkRust
                                        : AppColors.rust),
                              ),
                            ),
                          if (hasDrink)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? scheme.onPrimary
                                    : (isDark
                                        ? AppColors.darkHydration
                                        : AppColors.hydration),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
