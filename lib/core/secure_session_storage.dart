// ============================================================================
// ASPIRA — Penyimpanan Sesi Aman (flutter_secure_storage)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §8.3, §10.2, Lampiran A
// Dipakai pada Android, iOS, macOS, Windows, dan Linux. Web tetap memakai
// penyimpanan default browser dari supabase_flutter.
// ============================================================================

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage([
    this._storage = const FlutterSecureStorage(),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() {
    return _storage.containsKey(key: supabasePersistSessionKey);
  }

  @override
  Future<String?> accessToken() {
    return _storage.read(key: supabasePersistSessionKey);
  }

  @override
  Future<void> removePersistedSession() {
    return _storage.delete(key: supabasePersistSessionKey);
  }

  @override
  Future<void> persistSession(String persistSessionString) {
    return _storage.write(
      key: supabasePersistSessionKey,
      value: persistSessionString,
    );
  }
}
