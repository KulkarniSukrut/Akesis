import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';

typedef Snapshot = ({int version, List<RecordMap> rows});

abstract interface class PlannerStore {
  Future<Snapshot?> read(int? since);
  Future<int> save(int revision, List<RecordMap> rows);
}

class GuestStore implements PlannerStore {
  static const key = 'akesis.v1';
  @override
  Future<Snapshot> read(int? since) async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    return (
      version: 0,
      rows: raw == null
          ? <RecordMap>[]
          : (jsonDecode(raw) as List).cast<RecordMap>(),
    );
  }

  @override
  Future<int> save(int revision, List<RecordMap> rows) async {
    if (!await (await SharedPreferences.getInstance()).setString(
      key,
      jsonEncode(rows),
    ))
      throw StateError('Storage unavailable');
    return revision + 1;
  }
}

class CloudStore implements PlannerStore {
  final SupabaseClient client;
  final String owner;
  CloudStore(this.client, this.owner);
  void check() {
    if (client.auth.currentUser?.id != owner)
      throw StateError('Session changed');
  }

  @override
  Future<Snapshot?> read(int? since) async {
    check();
    var query = client
        .from('planners')
        .select('revision,entries')
        .eq('owner', owner);
    if (since != null) query = query.gt('revision', since);
    final record = await query.maybeSingle();
    check();
    if (record == null) {
      if (since != null) return null;
      final initial = await previousEntries(client, owner);
      check();
      return (version: 0, rows: initial);
    }
    return (
      version: record['revision'] as int,
      rows: (record['entries'] as List).cast<RecordMap>(),
    );
  }

  @override
  Future<int> save(int revision, List<RecordMap> rows) async {
    check();
    final table = client.from('planners');
    final values = {'entries': rows, 'revision': revision + 1};
    if (revision == 0) {
      await table.insert({...values, 'owner': owner});
    } else {
      await table
          .update(values)
          .eq('owner', owner)
          .eq('revision', revision)
          .select('revision')
          .single();
    }
    check();
    return revision + 1;
  }
}
