import 'package:supabase_flutter/supabase_flutter.dart';

// Public client settings. Authorization is enforced by Postgres RLS.
const projectUrl = 'https://rfwdpwmbocejyzsvjlzh.supabase.co';
const clientKey = 'sb_publishable_bFu0B1e-2s3d0dkuVB4pJw_ILIlCFwW';
typedef RecordMap = Map<String, dynamic>;

/// One-way adaptation of the original normalized schema. Only invoked before
/// the first planner save. Source tables are never changed.
Future<List<RecordMap>> previousEntries(SupabaseClient db, String id) async {
  if (const String.fromEnvironment('SUPABASE_URL', defaultValue: projectUrl) !=
      projectUrl)
    return [];
  Future<List<RecordMap>> read(String table) async {
    final rows = <RecordMap>[];
    for (;;) {
      final batch = await db
          .from(table)
          .select()
          .eq('user_id', id)
          .order('id')
          .range(rows.length, rows.length + 499);
      rows.addAll(batch);
      if (batch.isEmpty || batch.length < 500) return rows;
    }
  }

  final results = await Future.wait(
    [
      'tasks',
      'habits',
      'habit_logs',
      'goals',
      'journal_entries',
      'metrics',
      'metric_logs',
      'daily_check_ins',
    ].map(read),
  );
  return adapt(results);
}

List<RecordMap> adapt(List<List<RecordMap>> tables) {
  final [tasks, habits, logs, goals, journal, metrics, values, moods] = tables;
  final list = <RecordMap>[];
  String date(RecordMap x, String key) =>
      (x[key] ?? x['created_at']).toString().substring(0, 10);
  void add(
    int type,
    String day,
    String title, {
    String note = '',
    int progress = 0,
    List<String> checks = const [],
  }) {
    list.add({
      'type': type,
      'day': day,
      'title': title,
      'note': note,
      'progress': progress,
      'checks': [...checks],
    });
  }

  for (final t in tasks) {
    final day = date(t, 'due_date');
    add(
      1,
      day,
      t['title'],
      note:
          const {
            'urgent': 'High',
            'high': 'High',
            'low': 'Low',
          }[t['priority']] ??
          'Medium',
      checks: ifDone(t, day),
    );
  }
  for (final h in habits.where((x) => x['is_archived'] != true)) {
    final days = logs
        .where((x) => x['habit_id'] == h['id'] && x['completed'] == true)
        .map((x) => date(x, 'log_date'))
        .toSet()
        .toList();
    add(
      2,
      ([date(h, 'created_at'), ...days]..sort()).first,
      h['title'],
      checks: days,
    );
  }
  for (final g in goals.where((x) => x['status'] != 'archived')) {
    add(
      3,
      date(g, 'created_at'),
      g['title'],
      progress: (g['progress'] as num? ?? 0).round(),
    );
  }
  for (final j in journal) {
    add(
      4,
      date(j, 'entry_date'),
      j['title'] ?? 'Journal',
      note: j['content'] ?? '',
    );
  }
  final map = {for (final m in metrics) m['id']: m};
  for (final v in values) {
    final m = map[v['metric_id']];
    if (m != null)
      add(
        5,
        date(v, 'log_date'),
        m['name'],
        note:
            '${v["val_num"] ?? v["val_text"] ?? v["val_bool"] ?? ""} ${m["unit"] ?? ""}'
                .trim(),
      );
  }
  for (final x in moods) {
    final day = date(x, 'check_in_date');
    if (x['mood'] != null)
      add(
        6,
        day,
        'Daily check-in',
        progress: (((x['mood'] as num) / 2).ceil() - 1) * 25,
        note: x['notes'] ?? '',
      );
    for (final key in ['sleep_hours', 'energy', 'productivity', 'stress']) {
      if (x[key] != null)
        add(
          5,
          day,
          key == 'sleep_hours' ? 'Sleep' : key,
          note: '${x[key]}${key == "sleep_hours" ? " h" : ""}',
        );
    }
  }
  return list;
}

List<String> ifDone(RecordMap t, String day) =>
    t['is_completed'] == true ? [day] : [];
