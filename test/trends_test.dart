import 'package:askesis/trends.dart';
import 'package:askesis/backend.dart';
import 'package:askesis/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('pairwise complete Pearson, sample floor and zero variance', () {
    final a = Series('a', [1, 2, 3, 4, 5, null]);
    expect(
      association(a, Series('b', [10, 8, 6, 4, 2, 100])).r,
      closeTo(-1, 1e-10),
    );
    expect(association(a, Series('b', [1, 2, 3, null, 4, 5])).r, isNull);
    expect(association(a, Series('b', [1, 1, 1, 1, 1, 1])).r, isNull);
  });
  test('daily means keep units separate, omit missing values and samples', () {
    final data = Trends(
      [
        for (final v in ['3 h', '7 h', '120 min', 'text'])
          {'type': 5, 'day': '2026-03-01', 'note': v, 'title': 'Study'},
        {
          'type': 5,
          'day': '2026-03-01',
          'note': '100 h',
          'title': 'Study',
          'sample': true,
        },
        {
          'type': 2,
          'day': '2026-02-28',
          'checks': ['2026-02-28', '2026-03-01'],
        },
      ],
      DateTime(2026, 3, 1),
      7,
    );
    expect(data.series['Metric · Study (h)']!.mean, 5);
    expect(data.series['Metric · Study (min)']!.mean, 120);
    expect(data.series['Habits (%)']!.mean, 100);
    expect(data.streak(data.habits.single), 2);
  });
  test('legacy records adapt without mutating originals', () {
    final data = adapt([
      [
        {
          'created_at': '2026-01-01T00:00:00',
          'is_completed': true,
          'priority': 'urgent',
          'title': 'Test',
        },
      ],
      [],
      [],
      [],
      [],
      [],
      [],
      [
        {'check_in_date': '2026-01-02', 'mood': 9, 'sleep_hours': 8},
      ],
    ]);
    expect(data[0]['checks'], ['2026-01-01']);
    expect(data[0]['note'], 'High');
    expect(data[1]['progress'], 100);
    expect(data[2]['note'], '8 h');
  });
  testWidgets('Insights changes time range on phone', (t) async {
    t.view.physicalSize = const Size(390, 880);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: Desk(initial: 7)));
    await t.pumpAndSettle();
    await t.tap(find.text('90 days'));
    await t.pumpAndSettle();
    expect(find.textContaining('previous 90 days'), findsOneWidget);
  });
}
