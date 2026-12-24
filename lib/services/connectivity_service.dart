// ============================================================================
// ASPIRA — Kontrak ConnectivityService (implementasi asli: @Ers8, Issue #12)
// ============================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class ConnectivityService {
  Future<bool> get isOnline;
  Stream<bool> watchOnline();
}

class StubConnectivityService implements ConnectivityService {
  @override
  Future<bool> get isOnline async => true;

  @override
  Stream<bool> watchOnline() => Stream.value(true);
}

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => StubConnectivityService(),
);
