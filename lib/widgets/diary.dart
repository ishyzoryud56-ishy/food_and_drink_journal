import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/entry.dart';

const ink = Color(0xff263e33),
    paper = Color(0xfffff9ee),
    rust = Color(0xffa43f23),
    mint = Color(0xffdeebdb);
const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String dateLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date);
String timeLabel(BuildContext context, DateTime date) =>
    TimeOfDay.fromDateTime(date).format(context);

class DiaryCover extends StatelessWidget {
  const DiaryCover(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration:
            BoxDecoration(color: ink, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        color: paper,
                        fontFamily: 'serif',
                        fontWeight: FontWeight.w700,
                        fontSize: 32)),
                const SizedBox(height: 8),
                Text(subtitle,
                    style:
                        const TextStyle(color: Color(0xffe0e7d4), height: 1.4)),
              ])),
          const SizedBox(width: 10),
          const CustomPaint(size: Size(72, 84), painter: CitrusPainter())
        ]),
      );
}

// An orange cross-section and leaf drawn in logical pixels at any density.
class CitrusPainter extends CustomPainter {
  const CitrusPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final c = Offset(size.width * .48, size.height * .60);
    canvas.drawOval(
        Rect.fromLTWH(37, 4, 29, 13), paint..color = const Color(0xff9dbb87));
    canvas.drawCircle(c, 33, paint..color = const Color(0xffe79b5a));
    canvas.drawCircle(c, 29, paint..color = const Color(0xffffe6bd));
    for (var i = 0; i < 9; i++) {
      canvas.drawArc(
          Rect.fromCircle(center: c, radius: 26),
          i * 2 * math.pi / 9 + .05,
          2 * math.pi / 9 - .10,
          true,
          paint..color = const Color(0xffda7341));
    }
    canvas.drawCircle(c, 3, paint..color = const Color(0xffffe6bd));
  }

  @override
  bool shouldRepaint(CitrusPainter oldDelegate) => false;
}

class WeekStrip extends StatelessWidget {
  const WeekStrip(
      {super.key,
      required this.day,
      required this.entries,
      required this.onDay});
  final DateTime day;
  final List<Entry> entries;
  final ValueChanged<DateTime> onDay;
  @override
  Widget build(BuildContext context) {
    final start = mondayOf(day);
    return Row(
        children: List.generate(7, (i) {
      final date = offsetDay(start, i);
      final selected = date == dayOf(day);
      final marked = entriesForDay(entries, date).isNotEmpty;
      final color = selected ? paper : ink;
      return Expanded(
          child: Semantics(
              button: true,
              selected: selected,
              label:
                  '${dateLabel(context, date)}${marked ? ", has entries" : ""}',
              child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onDay(date),
                  child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                          color: selected ? ink : paper,
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Text(weekdays[i].substring(0, 1),
                            style: TextStyle(color: color)),
                        Text('${date.day}',
                            style: TextStyle(
                                color: color, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        CircleAvatar(
                            radius: 2.5,
                            backgroundColor: marked
                                ? (selected ? paper : rust)
                                : Colors.transparent),
                      ])))));
    }));
  }
}

class EntryTile extends StatelessWidget {
  const EntryTile(this.entry, this.open, {super.key});
  final Entry entry;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) {
    final meal = entry.kind == EntryKind.meal;
    return Card(
        child: ListTile(
            onTap: open,
            leading: CircleAvatar(
                backgroundColor: meal ? const Color(0xffffe4ce) : mint,
                child: Icon(meal ? Icons.restaurant : Icons.local_cafe_outlined,
                    color: meal ? rust : ink)),
            title:
                Text(entry.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text([
              entry.kind.label,
              entry.occasion,
              timeLabel(context, entry.at),
              if (entry.tag.isNotEmpty) entry.tag,
              if (entry.pending) 'Pending sync'
            ].join(' · ')),
            trailing: const Icon(Icons.chevron_right)));
  }
}
