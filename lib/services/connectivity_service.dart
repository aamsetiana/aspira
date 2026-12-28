// ============================================================================
// ASPIRA — Layanan Konektivitas (implementasi: @Ers8, Issue #12)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §3.2, §12
//
// Memakai `connectivity_plus` v7 (`List<ConnectivityResult>`).
// Catatan: status radio "online" tidak menjamin server dapat dijangkau; layer
// repository tetap harus menangani error jaringan dan fallback draf offline.
// ============================================================================

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/supabase.dart';

typedef CheckConnectivityFn = Future<List<ConnectivityResult>> Function();
typedef ConnectivityStreamFn = Stream<List<ConnectivityResult>> Function();

abstract interface class ConnectivityService {
  Future<bool> get isOnline;
  Stream<bool> watchOnline();
}

/// Mengubah daftar [ConnectivityResult] menjadi status boolean daring.
/// Mengembalikan `false` bila daftar kosong atau hanya berisi `none`.
bool hasActiveConnectivity(List<ConnectivityResult> results) {
  return results.any((result) => result != ConnectivityResult.none);
}

class PlatformConnectivityService implements ConnectivityService {
  PlatformConnectivityService({
    CheckConnectivityFn? checkConnectivity,
    ConnectivityStreamFn? onConnectivityChanged,
  })  : _checkConnectivity = checkConnectivity ?? _defaultCheck,
        _onConnectivityChanged = onConnectivityChanged ?? _defaultWatch;

  final CheckConnectivityFn _checkConnectivity;
  final ConnectivityStreamFn _onConnectivityChanged;

  static Future<List<ConnectivityResult>> _defaultCheck() {
    return Connectivity().checkConnectivity();
  }

  static Stream<List<ConnectivityResult>> _defaultWatch() {
    return Connectivity().onConnectivityChanged;
  }

  @override
  Future<bool> get isOnline async {
    try {
      final results = await _checkConnectivity();
      return hasActiveConnectivity(results);
    } catch (_) {
      // Bila pemeriksaan status radio sendiri gagal di platform tertentu,
      // jangan mengunci pengguna dalam mode offline secara keliru; kegagalan
      // kirim sungguhan tetap ditangkap oleh lapisan repository (§12).
      return true;
    }
  }

  @override
  Stream<bool> watchOnline() {
    return _onConnectivityChanged().map(hasActiveConnectivity).distinct();
  }
}

class StubConnectivityService implements ConnectivityService {
  @override
  Future<bool> get isOnline async => true;

  @override
  Stream<bool> watchOnline() => Stream.value(true);
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  if (kDemoMode) return StubConnectivityService();
  return PlatformConnectivityService();
});
