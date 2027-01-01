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

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart' show closeInAppWebView;

import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../core/supabase.dart';
import '../../../shared/models/models.dart';
import 'auth_repository.dart';

/// Mengambil nama tampilan yang aman (2..80 karakter) dari metadata OAuth/auth
/// atau bagian lokal email, dengan fallback `'Warga'`.
String resolveProfileDisplayName({
  Map<String, dynamic>? metadata,
  String? email,
}) {
  final candidates = <Object?>[
    metadata?['nama'],
    metadata?['full_name'],
    metadata?['name'],
    (email ?? '').split('@').first,
  ];
  for (final raw in candidates) {
    if (raw is! String) continue;
    final clean = raw.trim();
    if (clean.length >= 2) {
      return clean.length > 80 ? clean.substring(0, 80) : clean;
    }
  }
  return 'Warga';
}

/// Memaksa Google selalu menampilkan pemilih akun (*account chooser*)
/// agar pengguna bisa memilih email dan tidak langsung masuk otomatis.
const Map<String, String> kGoogleOAuthQueryParams = <String, String>{
  'prompt': 'select_account',
};

/// URL tujuan tautan pemulihan kata sandi (null di Web agar memakai origin aktif).
String? buildResetPasswordRedirectUrl({required bool isWeb}) =>
    isWeb ? null : kOAuthRedirectUrl;

/// Di iOS, OAuth memakai `SFSafariViewController` yang tidak menutup otomatis
/// saat redirect ke custom URL scheme sehingga harus ditutup eksplisit.
bool shouldDismissOAuthInAppBrowser({
  required bool isWeb,
  required TargetPlatform platform,
}) => !isWeb && platform == TargetPlatform.iOS;

/// Di iOS, `url_launcher_ios` mengembalikan `false` untuk
/// `InAppLoadResult.dismissed` (pengguna menutup sheet dengan tombol X atau
/// sheet ditutup otomatis sebelum semua subresource halaman selesai).
/// Kegagalan buka halaman yang sebenarnya melempar `PlatformException`.
bool isNormalInAppOAuthDismissal({
  required bool launched,
  required bool isWeb,
  required TargetPlatform platform,
}) =>
    !launched &&
    shouldDismissOAuthInAppBrowser(isWeb: isWeb, platform: platform);

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client) {
    _controller = StreamController<Profile?>.broadcast();
    _subscription = _client.auth.onAuthStateChange.listen(
      (event) async {
        final user = event.session?.user;
        if (event.event == AuthChangeEvent.passwordRecovery) {
          _passwordRecoveryPending = true;
          _recoveryController.add(true);
        } else if (user == null || event.event == AuthChangeEvent.signedOut) {
          _passwordRecoveryPending = false;
          _recoveryController.add(false);
        }
        if (user == null) {
          _current = null;
          _controller.add(null);
          return;
        }
        unawaited(_dismissOAuthBrowser());
        try {
          _current = await _fetchProfile(user);
          _controller.add(_current);
        } catch (error) {
          _controller.addError(mapError(error));
        }
      },
      onError: (Object error) {
        unawaited(_dismissOAuthBrowser());
        _controller.addError(mapError(error));
      },
    );
  }

  Future<void> _dismissOAuthBrowser() async {
    if (!shouldDismissOAuthInAppBrowser(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    )) {
      return;
    }
    try {
      await closeInAppWebView();
    } catch (_) {
      // Aman diabaikan bila tidak ada SFSafariViewController yang aktif.
    }
  }

  final SupabaseClient _client;
  late final StreamController<Profile?> _controller;
  final StreamController<bool> _recoveryController =
      StreamController<bool>.broadcast();
  late final StreamSubscription<AuthState> _subscription;
  Profile? _current;
  bool _passwordRecoveryPending = false;

  @override
  Profile? get currentProfile => _current;

  @override
  bool get isPasswordRecoveryPending => _passwordRecoveryPending;

  @override
  Stream<bool> watchPasswordRecovery() async* {
    yield _passwordRecoveryPending;
    yield* _recoveryController.stream;
  }

  Future<Profile> _fetchProfile(User user) async {
    final row = await _client
        .from('profiles')
        .select('id, nama, peran, dibuat_pada')
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) {
      return Profile(
        id: user.id,
        nama: resolveProfileDisplayName(
          metadata: user.userMetadata,
          email: user.email,
        ),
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
      unawaited(_dismissOAuthBrowser());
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
  Future<Result<Profile?>> signInWithGoogle() async {
    try {
      final launched = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : kOAuthRedirectUrl,
        authScreenLaunchMode: LaunchMode.platformDefault,
        queryParams: kGoogleOAuthQueryParams,
      );
      if (!launched &&
          !isNormalInAppOAuthDismissal(
            launched: launched,
            isWeb: kIsWeb,
            platform: defaultTargetPlatform,
          )) {
        return const Failure(
          AppError(
            kind: ErrorKind.unknown,
            message:
                'Tidak dapat membuka halaman masuk Google. Silakan coba lagi.',
          ),
        );
      }
      return const Success(null);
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
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: buildResetPasswordRedirectUrl(isWeb: kIsWeb),
      );
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<void>> updatePassword({required String newPassword}) async {
    if (newPassword.length < 8) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Kata sandi minimal 8 karakter.',
        ),
      );
    }
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      _passwordRecoveryPending = false;
      _recoveryController.add(false);
      final user = _client.auth.currentUser;
      if (user != null) {
        _current = await _fetchProfile(user);
        _controller.add(_current);
      }
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  @override
  Future<Result<void>> cancelPasswordRecovery() async {
    _passwordRecoveryPending = false;
    _recoveryController.add(false);
    return signOut();
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _client.auth.signOut();
      _passwordRecoveryPending = false;
      _recoveryController.add(false);
      _current = null;
      _controller.add(null);
      return const Success(null);
    } catch (error) {
      return Failure(mapError(error));
    }
  }

  void dispose() {
    _subscription.cancel();
    _recoveryController.close();
    _controller.close();
  }
}
