import 'dart:async';
import 'dart:convert';

import 'package:askesis/backend.dart';
import 'package:askesis/main.dart';
import 'package:askesis/planner_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class SharedPlanner implements PlannerStore {
  int version = 1;
  late List<RecordMap> data = [
    {
      'type': 1,
      'day': keyOf(DateTime.now()),
      'checks': <String>[],
      'title': 'Home',
      'note': 'Low',
    },
  ];
  Completer<Snapshot>? waiting;
  @override
  Future<Snapshot?> read(int? since) async {
    if (waiting != null) return waiting!.future;
    return since == version
        ? null
        : (
            version: version,
            rows: (jsonDecode(jsonEncode(data)) as List).cast<RecordMap>(),
          );
  }

  @override
  Future<int> save(int revision, List<RecordMap> rows) async {
    if (revision != version) throw StateError('stale');
    data = (jsonDecode(jsonEncode(rows)) as List).cast<RecordMap>();
    return ++version;
  }
}

void main() {
  testWidgets(
    'Phone reads web edits, conflicts reload the latest revision, delayed responses do not roll back saves',
    (t) async {
      final shared = SharedPlanner();
      await t.pumpWidget(
        MaterialApp(
          home: Desk(user: 'fixture', store: shared),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      shared.data.single['title'] = 'Edited on web';
      shared.version++;
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      expect(find.text('Edited on web'), findsOneWidget);
      shared.data.single['title'] = 'New on web';
      shared.version++;
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Complete task'));
      await t.pumpAndSettle();
      expect(find.text('New on web'), findsOneWidget);
      expect(find.byTooltip('Complete task'), findsOneWidget);
      shared.waiting = Completer<Snapshot>();
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Complete task'));
      await t.pumpAndSettle();
      expect(shared.version, 4);
      shared.waiting!.complete((version: 3, rows: <RecordMap>[]));
      await t.pumpAndSettle();
      expect(find.byTooltip('Reopen task'), findsOneWidget);
      expect(find.text('Cloud · v4'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
}
