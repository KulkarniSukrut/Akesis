import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:askesis/planner_store.dart';

void main() {
  test('Chrome client reads and writes only its local test planner', () async {
    const key = String.fromEnvironment('SUPABASE_ANON_KEY');
    const stage = String.fromEnvironment('PHASE');
    final db = SupabaseClient('http://127.0.0.1:54321', key);
    addTearDown(db.dispose);
    final session = await db.auth.signInWithPassword(
      email: 'sync@example.com',
      password: 'Local-test-only-4359',
    );
    final store = CloudStore(db, session.user!.id);
    if (stage == 'before') {
      expect(
        await store.save(0, [
          {
            'type': 1,
            'title': 'From Chrome',
            'note': 'High',
            'day': DateTime.now().toUtc().toIso8601String().substring(0, 10),
            'checks': <String>[],
            'progress': 0,
          },
        ]),
        1,
      );
    } else {
      final updated = await store.read(1);
      expect(updated!.version, 2);
      expect(updated.rows.single['checks'], [updated.rows.single['day']]);
      await expectLater(store.save(1, []), throwsA(isA<PostgrestException>()));
      expect((await store.read(null))!.rows.length, 1);
    }
  });
}
