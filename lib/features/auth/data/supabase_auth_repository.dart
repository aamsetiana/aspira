// ============================================================================
// ASPIRA — Implementasi AuthRepository berbasis Supabase
// ----------------------------------------------------------------------------
// Pemilik: @aamsetiana (Issue #2)
// Rujukan: RANCANGAN.md §4, §8.4, §10.1, §10.2
//
// Peran dibaca dari tabel `profiles` (BUKAN user_metadata), karena
// user_metadata bisa diubah sendiri oleh pengguna.
// ============================================================================

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../shared/models/models.dart';
import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client) {
    _controller = StreamController<Profile?>.broadcast();
    _subscription = _client.auth.onAuthStateChange.listen(
      (event) async {
        final user = event.session?.user;
        if (user == null) {
          _current = null;
          _controller.add(null);
          return;
        }
        try {
          _current = await _fetchProfile(user);
          _controller.add(_current);
        } catch (error) {
          _controller.addError(mapError(error));
        }
      },
      onError: (Object error) => _controller.addError(mapError(error)),
    );
  }

  final SupabaseClient _client;
  late final StreamController<Profile?> _controller;
  late final StreamSubscription<AuthState> _subscription;
  Profile? _current;

  @override
  Profile? get currentProfile => _current;

  Future<Profile> _fetchProfile(User user) async {
    final row = await _client
        .from('profiles')
        .select('id, nama, peran, dibuat_pada')
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) {
      final fallbackName = (user.email ?? '').split('@').first.trim();
      return Profile(
        id: user.id,
        nama: fallbackName.length >= 2 ? fallbackName : 'Warga',
        peran: UserRole.warga,
        dibuatPada: DateTime.now(),
        email: user.email,
      );
    }

    return Profile.fromJson({
      ...Map<String, Object?>.from(row),
      'email': user.email,
    });
  }

  @override
  Stream<Profile?> watchAuthProfile() async* {
    final user = _client.auth.currentUser;
    if (user == null) {
      _current = null;
      yield null;
    } else {
      try {
        _current = await _fetchProfile(user);
        yield _current;
      } catch (error) {
        yield* Stream<Profile?>.error(mapError(error));
      }
    }
    yield* _controller.stream;
  }

  @override
  Future<Result<Profile>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return const Failure(
          AppError(
            kind: ErrorKind.unauthorized,
            message: 'Email atau kata sandi tidak sesuai.',
          ),
        );
      }
      _current = await _fetchProfile(user);
      _controller.add(_current);
      return Success(_current!);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<Profile>> signUp({
    required String nama,
    required String email,
    required String password,
  }) async {
    try {
      final cleanName = nama.trim();
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        // Trigger `aspira_handle_new_user` membaca `nama` dan selalu menetapkan peran 'warga'.
        data: {'nama': cleanName},
      );
      final user = response.user;
      if (user == null) {
        return const Failure(
          AppError(
            kind: ErrorKind.unknown,
            message: 'Pendaftaran belum berhasil. Silakan coba lagi.',
          ),
        );
      }
      if (response.session == null) {
        return const Failure(
          AppError(
            kind: ErrorKind.unauthorized,
            code: 'email_confirmation_required',
            message:
                'Pendaftaran berhasil. Silakan cek email Anda untuk konfirmasi akun sebelum masuk.',
          ),
        );
      }
      _current = await _fetchProfile(user);
      _controller.add(_current);
      return Success(_current!);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<void>> resetPassword({required String email}) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _client.auth.signOut();
      _current = null;
      _controller.add(null);
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  void dispose() {
    _subscription.cancel();
    _controller.close();
  }
}
