import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Migrate the existing Android session only after a successful protected write.
class AndroidSessions extends LocalStorage {
  final String key;
  AndroidSessions(this.key);
  final vault = const FlutterSecureStorage();
  @override
  Future<void> initialize() async {
    final previous = SharedPreferencesLocalStorage(persistSessionKey: key);
    await previous.initialize();
    final raw = await previous.accessToken();
    if (raw != null) {
      if (await accessToken() == null) await persistSession(raw);
      await previous.removePersistedSession();
    }
  }

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<String?> accessToken() => vault.read(key: key);
  @override
  Future<void> removePersistedSession() => vault.delete(key: key);
  @override
  Future<void> persistSession(String persistSessionString) =>
      vault.write(key: key, value: persistSessionString);
}
