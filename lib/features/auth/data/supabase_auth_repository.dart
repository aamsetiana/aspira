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
import '../../../services/camera_service.dart';
import '../../../services/jpeg_exif_stripper.dart';
import '../../../shared/models/models.dart';
import '../presentation/auth_validators.dart';
import 'auth_repository.dart';

/// Mengekstrak jalur objek di bucket `avatars` dari URL publik Supabase
/// Storage. Mengembalikan `null` jika URL bukan milik bucket tersebut.
String? extractAvatarStoragePath(String? publicUrl) {
  final raw = publicUrl?.trim();
  if (raw == null || raw.isEmpty) return null;
  const marker = '/storage/v1/object/public/avatars/';
  final idx = raw.indexOf(marker);
  if (idx < 0) return null;
  var path = raw.substring(idx + marker.length);
  final queryIdx = path.indexOf('?');
  if (queryIdx >= 0) path = path.substring(0, queryIdx);
  final fragIdx = path.indexOf('#');
  if (fragIdx >= 0) path = path.substring(0, fragIdx);
  if (path.isEmpty) return null;
  try {
    return Uri.decodeFull(path);
  } catch (_) {
    return path;
  }
}

bool _isMissingProfileColumnError(Object error) {
  return error is PostgrestException &&
      (error.code == '42703' || error.code == 'PGRST204');
}

String? _readMetadataString(Map<String, dynamic>? metadata, String key) {
  final value = metadata?[key];
  if (value is! String) return null;
  return normalizeOptionalProfileText(value);
}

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
  static const String avatarBucket = 'avatars';
  static const String _fullProfileColumns =
      'id, nama, peran, dibuat_pada, avatar_url, diperbarui_pada';
  static const String _baseProfileColumns = 'id, nama, peran, dibuat_pada';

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
    Map<String, Object?>? row;
    bool usedMetadataFallback = false;
    try {
      final fetched = await _client
          .from('profiles')
          .select(_fullProfileColumns)
          .eq('id', user.id)
          .maybeSingle();
      if (fetched != null) {
        row = Map<String, Object?>.from(fetched);
      }
    } catch (error) {
      if (!_isMissingProfileColumnError(error)) rethrow;
      usedMetadataFallback = true;
      final fetched = await _client
          .from('profiles')
          .select(_baseProfileColumns)
          .eq('id', user.id)
          .maybeSingle();
      if (fetched != null) {
        row = Map<String, Object?>.from(fetched);
      }
    }

    final metadata = user.userMetadata;
    if (row == null) {
      return Profile(
        id: user.id,
        nama: resolveProfileDisplayName(
          metadata: metadata,
          email: user.email,
        ),
        peran: UserRole.warga,
        dibuatPada: DateTime.now(),
        email: user.email,
        avatarUrl: _readMetadataString(metadata, 'avatar_url'),
      );
    }

    if (usedMetadataFallback) {
      return Profile.fromJson({
        ...row,
        'email': user.email,
        'avatar_url': _readMetadataString(metadata, 'avatar_url'),
      });
    }

    return Profile.fromJson({
      ...row,
      'email': user.email,
    });
  }

  Future<void> _bestEffortRemoveAvatar(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      await _client.storage.from(avatarBucket).remove([path]);
    } catch (_) {
      // Pembersihan avatar lama bersifat best-effort.
    }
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
  Future<Result<ProfileUpdateResult>> updateProfile(
    UpdateProfileInput input,
  ) async {
    final namaErr = AuthValidators.validateNama(input.nama);
    final emailErr = AuthValidators.validateEmail(input.email);
    final firstError = namaErr ?? emailErr;
    if (firstError != null) {
      return Failure(
        AppError(kind: ErrorKind.validation, message: firstError),
      );
    }

    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(
        AppError(
          kind: ErrorKind.unauthorized,
          message: 'Sesi tidak aktif. Silakan masuk kembali.',
        ),
      );
    }

    final cleanNama = input.nama.trim();
    final cleanEmail = input.email.trim().toLowerCase();
    final currentEmail = (user.email ?? '').trim().toLowerCase();
    final previousAvatarUrl = _current?.avatarUrl ??
        _readMetadataString(user.userMetadata, 'avatar_url');

    String? nextAvatarUrl = previousAvatarUrl;
    String? uploadedPath;

    if (input.removeAvatar) {
      nextAvatarUrl = null;
    } else if (input.newAvatarBytes != null &&
        input.newAvatarBytes!.isNotEmpty) {
      var bytes = input.newAvatarBytes!;
      if (!isJpegBytes(bytes)) {
        return const Failure(
          AppError(
            kind: ErrorKind.validation,
            code: 'unsupported_image_format',
            message:
                'Format foto profil harus JPEG (.jpg/.jpeg) agar bebas metadata EXIF.',
          ),
        );
      }
      try {
        bytes = stripJpegExif(bytes);
      } on FormatException catch (error) {
        return Failure(
          AppError(
            kind: ErrorKind.validation,
            code: 'invalid_jpeg',
            message: 'Berkas foto profil rusak atau tidak dapat diproses.',
            cause: error,
          ),
        );
      }
      if (hasExifOrMetadata(bytes)) {
        return const Failure(
          AppError(
            kind: ErrorKind.validation,
            code: 'exif_strip_failed',
            message:
                'Metadata EXIF gagal dihapus dari foto profil. Pilih foto lain.',
          ),
        );
      }
      if (bytes.length > PickedPhoto.hardMaxBytes) {
        return const Failure(
          AppError(
            kind: ErrorKind.validation,
            code: 'photo_too_large',
            message:
                'Ukuran foto profil melebihi batas 500 KB setelah dikompresi.',
          ),
        );
      }

      uploadedPath =
          '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      try {
        await _client.storage.from(avatarBucket).uploadBinary(
              uploadedPath,
              bytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );
        nextAvatarUrl =
            _client.storage.from(avatarBucket).getPublicUrl(uploadedPath);
      } on StorageException catch (error) {
        final msg = error.message.toLowerCase();
        if (error.statusCode == '404' || msg.contains('bucket not found')) {
          return Failure(
            AppError(
              kind: ErrorKind.storage,
              code: error.statusCode,
              message:
                  'Bucket foto profil belum tersedia di Supabase. Jalankan migrasi 0011_warga_profile_fields.sql terlebih dahulu.',
              cause: error,
            ),
          );
        }
        return Failure(mapError(error));
      } catch (error) {
        return Failure(mapError(error));
      }
    }

    // `peran` sengaja TIDAK pernah dikirim dari klien (dijaga RLS & trigger).
    final payload = <String, Object?>{
      'nama': cleanNama,
      'avatar_url': nextAvatarUrl,
    };

    Profile savedProfile;
    try {
      final updated = await _client
          .from('profiles')
          .update(payload)
          .eq('id', user.id)
          .select(_fullProfileColumns)
          .single();

      savedProfile = Profile.fromJson({
        ...Map<String, Object?>.from(updated),
        'email': user.email,
      });
    } catch (error) {
      if (_isMissingProfileColumnError(error)) {
        try {
          await _client
              .from('profiles')
              .update({'nama': cleanNama})
              .eq('id', user.id);

          final authRes = await _client.auth.updateUser(
            UserAttributes(
              data: <String, Object?>{
                'nama': cleanNama,
                'avatar_url': nextAvatarUrl,
              },
            ),
          );

          final base = _current ?? await _fetchProfile(authRes.user ?? user);
          savedProfile = base.copyWith(
            nama: cleanNama,
            avatarUrl: nextAvatarUrl,
            email: authRes.user?.email ?? user.email,
            diperbaruiPada: DateTime.now(),
          );
        } catch (fallbackError) {
          if (uploadedPath != null) {
            unawaited(_bestEffortRemoveAvatar(uploadedPath));
          }
          return Failure(mapError(fallbackError));
        }
      } else {
        if (uploadedPath != null) {
          unawaited(_bestEffortRemoveAvatar(uploadedPath));
        }
        return Failure(mapError(error));
      }
    }

    final oldPath = extractAvatarStoragePath(previousAvatarUrl);
    if ((uploadedPath != null || input.removeAvatar) &&
        oldPath != null &&
        oldPath != uploadedPath) {
      unawaited(_bestEffortRemoveAvatar(oldPath));
    }

    _current = savedProfile;
    _controller.add(_current);

    String? pendingEmailConfirmation;
    if (cleanEmail != currentEmail) {
      try {
        final authRes = await _client.auth.updateUser(
          UserAttributes(email: cleanEmail),
          emailRedirectTo: buildResetPasswordRedirectUrl(isWeb: kIsWeb),
        );
        final updatedAuthEmail = authRes.user?.email?.trim().toLowerCase();
        if (updatedAuthEmail == cleanEmail) {
          savedProfile = savedProfile.copyWith(email: cleanEmail);
          _current = savedProfile;
          _controller.add(_current);
        } else {
          pendingEmailConfirmation = cleanEmail;
        }
      } catch (error) {
        return Failure(mapError(error));
      }
    }

    return Success(
      ProfileUpdateResult(
        profile: savedProfile,
        pendingEmailConfirmation: pendingEmailConfirmation,
      ),
    );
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
