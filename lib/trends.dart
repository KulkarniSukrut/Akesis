import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

typedef Entry = Map<String, dynamic>;
String stamp(DateTime day) => DateFormat('yyyy-MM-dd').format(day);
DateTime offsetDay(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

class Series {
  final String title;
  final List<double?> values;
  Series(this.title, this.values);
  double? get mean {
    final samples = values.whereType<double>();
    return samples.isEmpty
        ? null
        : samples.reduce((a, b) => a + b) / samples.length;
  }
}

({int count, double? r}) association(Series x, Series y) {
  int n = 0;
  double mx = 0, my = 0, xx = 0, yy = 0, xy = 0;
  for (int i = 0; i < x.values.length; i++) {
    final a = x.values[i], b = y.values[i];
    if (a == null || b == null) continue;
    n++;
    final dx = a - mx, dy = b - my;
    mx += dx / n;
    my += dy / n;
    xx += dx * (a - mx);
    yy += dy * (b - my);
    xy += dx * (b - my);
  }
  final r = xy / math.sqrt(xx * yy);
  return (
    count: n,
    r: n < 5 || xx <= 0 || yy <= 0 || !r.isFinite ? null : r.clamp(-1.0, 1.0),
  );
}

class Trends {
  final List<Entry> items;
  final DateTime end;
  final int length;
  late final dates = List.generate(
    length,
    (i) => stamp(offsetDay(end, 1 - length + i)),
  );
  late final habits = items
      .where((x) => x['type'] == 2 && x['day'].compareTo(dates.last) <= 0)
      .toList();
  late final tasks = items
      .where((x) => x['type'] == 1 && dates.contains(x['day']))
      .toList();
  late final series = compute();
  Trends(List<Entry> all, this.end, this.length)
    : items = all.where((e) => e['sample'] != true).toList();
  int streak(Entry habit) {
    final checked = (habit['checks'] as List).toSet();
    int n = 0;
    while (checked.contains(stamp(offsetDay(end, -n)))) {
      n++;
    }
    return n;
  }

  Map<String, Series> compute() {
    final series = <String, Series>{};
    void add(String title, List<double?> values) {
      series[title] = Series(title, values);
    }

    final byDay = <String, List<Entry>>{};
    for (final x in items) {
      (byDay[x['day']] ??= []).add(x);
    }
    final metrics = <String, Map<String, List<double>>>{};
    final mood = <double?>[],
        completion = <double?>[],
        consistency = <double?>[];
    for (final d in dates) {
      final records = byDay[d] ?? <Entry>[];
      final active = habits.where((h) => h['day'].compareTo(d) <= 0);
      final due = records.where((x) => x['type'] == 1);
      double? rate(Iterable<Entry> group) => group.isEmpty
          ? null
          : 100 *
                group.where((e) => e['checks'].contains(d)).length /
                group.length;
      consistency.add(rate(active));
      completion.add(rate(due));
      final check = records.where((e) => e['type'] == 6).firstOrNull;
      mood.add(check == null ? null : 1.0 + check['progress'] / 25);
      for (final m in records.where((e) => e['type'] == 5)) {
        final match = RegExp(r'^([+-]?(?:\d+(?:\.\d+)?|\.\d+))\s*([^\d.,]*)$')
            .firstMatch(m['note'].trim());
        if (match == null) continue;
        final number = double.tryParse(match[1]!);
        if (number == null || !number.isFinite) continue;
        final unit = match[2]!.trim();
        final label = 'Metric · ${m["title"]}${unit.isEmpty ? "" : " ($unit)"}';
        ((metrics[label] ??= {})[d] ??= []).add(number);
      }
    }
    add('Habits (%)', consistency);
    add('Tasks (%)', completion);
    add('Mood (1–5)', mood);
    for (final e in metrics.entries) {
      add(e.key, [
        for (final d in dates)
          if (e.value[d] == null)
            null
          else
            e.value[d]!.reduce((a, b) => a + b) / e.value[d]!.length,
      ]);
    }
    return series;
  }
}

class Insights extends StatefulWidget {
  final List<Entry> items;
  final DateTime end;
  final ValueChanged<DateTime> open;
  const Insights({
    required this.items,
    required this.end,
    required this.open,
    super.key,
  });
  @override
  State<Insights> createState() => _InsightsState();
}

class _InsightsState extends State<Insights> {
  int days = 28;
  String x = 'Habits (%)', y = 'Mood (1–5)';
  static const pine = Color(0xff26564b), orange = Color(0xffb6401b);
  String fmt(double? v) => v == null ? '—' : v.toStringAsFixed(1);
  Widget title(String s) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(
      s,
      style: const TextStyle(fontFamily: 'Display', fontSize: 25, color: pine),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final current = Trends(widget.items, widget.end, days),
        prior = Trends(widget.items, offsetDay(widget.end, -days), days);
    final data = current.series;
    final a = data[x] ?? data.values.first;
    final b = data[y] != null && data[y] != a
        ? data[y]!
        : data.values.firstWhere((e) => e != a);
    final relation = association(a, b);
    final numbers = a.values.whereType<double>();
    final low = numbers.fold<double>(0, math.min),
        high = numbers.fold<double>(0, math.max);
    final range = high == low ? 1.0 : high - low;
    Widget choose(Series s, bool first) => DropdownButton<String>(
      isExpanded: true,
      value: s.title,
      items: [
        for (final key in data.keys)
          if (first || key != a.title)
            DropdownMenuItem(
              value: key,
              child: Text(key, overflow: TextOverflow.ellipsis),
            ),
      ],
      onChanged: (key) => setState(() {
        if (first) {
          x = key!;
        } else {
          y = key!;
        }
      }),
    );
    final dateFormat = DateFormat.MMMd();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${dateFormat.format(offsetDay(widget.end, 1 - days))}  —  ${dateFormat.format(widget.end)}',
          style: const TextStyle(color: orange, fontWeight: FontWeight.w700),
        ),
        title('Patterns over time'),
        Wrap(
          spacing: 10,
          children: [
            for (final n in [7, 28, 90])
              ChoiceChip(
                label: Text('$n days'),
                selected: days == n,
                onSelected: (_) => setState(() => days = n),
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('Choose a measure to chart. Select a bar to open that day.'),
        choose(a, true),
        Container(
          height: 165,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xffeef0e8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              for (int i = 0; i < days; i++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final value = a.values[i],
                          date = DateTime.parse(current.dates[i]);
                      final base = (0 - low) / range * 122;
                      return Tooltip(
                        message: '${dateFormat.format(date)} · ${fmt(value)}',
                        child: InkWell(
                          onTap: () => widget.open(date),
                          child: Stack(
                            children: [
                              Positioned(
                                bottom: base + 5,
                                left: 0,
                                right: 0,
                                height: 1,
                                child: const ColoredBox(
                                  color: Color(0xffb5bfb3),
                                ),
                              ),
                              Positioned(
                                bottom:
                                    base +
                                    5 +
                                    (value == null
                                        ? 0
                                        : math.min(0.0, value / range * 122)),
                                left: 0,
                                right: 0,
                                height: value == null
                                    ? 2
                                    : math.max(4.0, value.abs() / range * 122),
                                child: FractionallySizedBox(
                                  widthFactor: .72,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      color: value == null
                                          ? const Color(0xffb5bfb3)
                                          : value < 0
                                          ? orange
                                          : pine,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Average  ${fmt(a.mean)}    ·    ${numbers.length} of $days days with data',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        title('Compared with the previous $days days'),
        for (final s in data.values)
          Builder(
            builder: (_) {
              final past = prior.series[s.title]?.mean;
              final now = s.mean;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.title),
                subtitle: Text(
                  'Previous  ${fmt(past)}     Current  ${fmt(now)}',
                ),
                trailing: Text(
                  now == null || past == null
                      ? '—'
                      : '${now > past ? "+" : ""}${fmt(now - past)}',
                  style: const TextStyle(color: pine, fontSize: 18),
                ),
                onTap: () => setState(() => x = s.title),
              );
            },
          ),
        const Text(
          'Daily averages exclude missing days and sample entries. Rates use scheduled tasks and active daily habits. Numeric measurements with matching names and units are averaged within each day.',
        ),
        title('Do they move together?'),
        Text('Compare ${a.title} with'),
        choose(b, false),
        Text(
          relation.r == null
              ? 'Need at least five matching days and variation in both measures.'
              : 'Pearson r = ${relation.r!.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 19,
            color: pine,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          '${relation.count} paired days. Correlation does not establish cause.',
        ),
        title('Habit streaks'),
        if (current.habits.isEmpty)
          const Text('Add a daily habit to track streaks.'),
        for (final h in current.habits)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(h['title']),
            subtitle: Text(
              '${current.dates.where((d) => h["checks"].contains(d)).length} of ${current.dates.where((d) => d.compareTo(h["day"]) >= 0).length} scheduled days',
            ),
            trailing: Text('${current.streak(h)} in a row'),
          ),
      ],
    );
  }
}
