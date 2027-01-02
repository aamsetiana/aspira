// ============================================================================
// ASPIRA — Kontrak Autentikasi & Stub Demo In-Memory
// ----------------------------------------------------------------------------
// Pemilik implementasi Supabase live: @aamsetiana (Issue #2)
// UI hanya boleh memakai provider ini — dilarang impor supabase_flutter.
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors.dart';
import '../../../core/result.dart';
import '../../../core/supabase.dart';
import '../../../shared/models/models.dart';
import '../presentation/auth_validators.dart';
import 'supabase_auth_repository.dart';

/// Menormalkan kolom profil opsional: memangkas spasi dan mengubah string
/// kosong menjadi `null`.
String? normalizeOptionalProfileText(String? value) {
  final clean = value?.trim() ?? '';
  return clean.isEmpty ? null : clean;
}

class UpdateProfileInput {
  const UpdateProfileInput({
    required this.nama,
    required this.email,
    this.newAvatarBytes,
    this.removeAvatar = false,
  });

  final String nama;
  final String email;
  final Uint8List? newAvatarBytes;
  final bool removeAvatar;
}

class ProfileUpdateResult {
  const ProfileUpdateResult({
    required this.profile,
    this.pendingEmailConfirmation,
  });

  final Profile profile;
  final String? pendingEmailConfirmation;
}

abstract interface class AuthRepository {
  Profile? get currentProfile;

  bool get isPasswordRecoveryPending;

  /// Stream perubahan sesi/profil pengguna (null bila belum masuk).
  Stream<Profile?> watchAuthProfile();

  /// Stream penanda apakah pengguna baru saja membuka tautan pemulihan kata sandi.
  Stream<bool> watchPasswordRecovery();

  Future<Result<Profile>> signIn({
    required String email,
    required String password,
  });

  /// Masuk/daftar lewat Google OAuth (Supabase PKCE) atau warga demo lokal.
  /// Pada alur OAuth live, mengembalikan `Success(null)` setelah halaman
  /// otorisasi dibuka; sesi aktif diterima via [watchAuthProfile].
  Future<Result<Profile?>> signInWithGoogle();

  Future<Result<Profile>> signUp({
    required String nama,
    required String email,
    required String password,
  });

  Future<Result<void>> resetPassword({required String email});

  Future<Result<void>> updatePassword({required String newPassword});

  Future<Result<ProfileUpdateResult>> updateProfile(UpdateProfileInput input);

  Future<Result<void>> cancelPasswordRecovery();

  Future<Result<void>> signOut();
}

/// Implementasi in-memory agar seluruh anggota tim bisa menjalankan & menguji
/// UI Warga maupun Admin secara paralel tanpa menunggu setup Supabase live.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({Profile? initialProfile})
      : _current = initialProfile {
    _controller = StreamController<Profile?>.broadcast(
      onListen: () => _controller.add(_current),
    );
  }

  static final demoWarga = Profile(
    id: 'demo-warga-1',
    nama: 'Sari Wulandari',
    peran: UserRole.warga,
    dibuatPada: DateTime(2026, 5, 1),
    email: 'sari.wulandari@desa.id',
  );

  static const primaryAdminEmail = 'aamsetiana27@gmail.com';

  static final demoAdmin = Profile(
    id: 'demo-admin-1',
    nama: 'Admin Desa Cantilan',
    peran: UserRole.admin,
    dibuatPada: DateTime(2026, 4, 15),
    email: 'admin@desa.id',
  );

  late final StreamController<Profile?> _controller;
  final StreamController<bool> _recoveryController =
      StreamController<bool>.broadcast();
  Profile? _current;
  bool _passwordRecoveryPending = false;

  @override
  Profile? get currentProfile => _current;

  @override
  bool get isPasswordRecoveryPending => _passwordRecoveryPending;

  @override
  Stream<Profile?> watchAuthProfile() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Stream<bool> watchPasswordRecovery() async* {
    yield _passwordRecoveryPending;
    yield* _recoveryController.stream;
  }

  /// Memicu state pemulihan kata sandi pada mode demo/pengujian.
  void triggerPasswordRecovery({Profile? profile}) {
    _passwordRecoveryPending = true;
    _current = profile ?? _current ?? demoWarga;
    _recoveryController.add(true);
    _controller.add(_current);
  }

  @override
  Future<Result<Profile>> signIn({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.isEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Email dan kata sandi wajib diisi.',
        ),
      );
    }

    final isAdminEmail =
        normalized == primaryAdminEmail || normalized.contains('admin');
    _current = isAdminEmail
        ? demoAdmin.copyWith(email: normalized)
        : demoWarga.copyWith(email: normalized);
    _controller.add(_current);
    return Success(_current!);
  }

  @override
  Future<Result<Profile?>> signInWithGoogle() async {
    _current = demoWarga;
    _controller.add(_current);
    return Success(_current);
  }

  @override
  Future<Result<Profile>> signUp({
    required String nama,
    required String email,
    required String password,
  }) async {
    final cleanName = nama.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Nama minimal terdiri dari 2 karakter.',
        ),
      );
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Format email belum valid.',
        ),
      );
    }
    if (password.length < 8) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Kata sandi minimal 8 karakter.',
        ),
      );
    }
    _current = Profile(
      id: 'demo-warga-baru',
      nama: cleanName,
      peran: UserRole.warga, // Peran selalu warga (RANCANGAN §4, §10.2)
      dibuatPada: DateTime.now(),
      email: cleanEmail,
    );
    _controller.add(_current);
    return Success(_current!);
  }

  @override
  Future<Result<void>> resetPassword({required String email}) async {
    if (email.trim().isEmpty) {
      return const Failure(
        AppError(
          kind: ErrorKind.validation,
          message: 'Masukkan email yang terdaftar terlebih dahulu.',
        ),
      );
    }
    return const Success(null);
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
    _passwordRecoveryPending = false;
    _recoveryController.add(false);
    return const Success(null);
  }

  @override
  Future<Result<ProfileUpdateResult>> updateProfile(
    UpdateProfileInput input,
  ) async {
    final current = _current;
    if (current == null) {
      return const Failure(
        AppError(
          kind: ErrorKind.unauthorized,
          message: 'Sesi tidak aktif. Silakan masuk kembali.',
        ),
      );
    }
    final namaErr = AuthValidators.validateNama(input.nama);
    final emailErr = AuthValidators.validateEmail(input.email);
    final firstError = namaErr ?? emailErr;
    if (firstError != null) {
      return Failure(
        AppError(kind: ErrorKind.validation, message: firstError),
      );
    }

    String? nextAvatarUrl = current.avatarUrl;
    if (input.removeAvatar) {
      nextAvatarUrl = null;
    } else if (input.newAvatarBytes != null &&
        input.newAvatarBytes!.isNotEmpty) {
      nextAvatarUrl =
          'data:image/jpeg;base64,${base64Encode(input.newAvatarBytes!)}';
    }

    _current = current.copyWith(
      nama: input.nama.trim(),
      email: input.email.trim().toLowerCase(),
      avatarUrl: nextAvatarUrl,
      diperbaruiPada: DateTime.now(),
    );
    _controller.add(_current);
    return Success(ProfileUpdateResult(profile: _current!));
  }

  @override
  Future<Result<void>> cancelPasswordRecovery() async {
    _passwordRecoveryPending = false;
    _recoveryController.add(false);
    _current = null;
    _controller.add(null);
    return const Success(null);
  }

  @override
  Future<Result<void>> signOut() async {
    _passwordRecoveryPending = false;
    _recoveryController.add(false);
    _current = null;
    _controller.add(null);
    return const Success(null);
  }

  void dispose() {
    _recoveryController.close();
    _controller.close();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (kDemoMode || !isSupabaseConfigured) {
    final repo = InMemoryAuthRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  final repo = SupabaseAuthRepository(supabase);
  ref.onDispose(repo.dispose);
  return repo;
});

final authProfileStreamProvider = StreamProvider<Profile?>((ref) {
  return ref.watch(authRepositoryProvider).watchAuthProfile();
});

final passwordRecoveryStreamProvider = StreamProvider<bool>((ref) {
  return ref.watch(authRepositoryProvider).watchPasswordRecovery();
});

final currentProfileProvider = Provider<Profile?>((ref) {
  return ref.watch(authProfileStreamProvider).value ??
      ref.watch(authRepositoryProvider).currentProfile;
});
