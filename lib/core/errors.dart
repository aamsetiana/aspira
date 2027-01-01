// ============================================================================
// ASPIRA — Pemetaan error ke pesan bahasa Indonesia
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §6.2, §10, §13, Lampiran B
// ============================================================================

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

enum ErrorKind {
  unauthorized,
  forbidden,
  notFound,
  validation,
  conflict,
  network,
  timeout,
  storage,
  unknown,
}

class AppError implements Exception {
  const AppError({
    required this.kind,
    required this.message,
    this.code,
    this.cause,
  });

  final ErrorKind kind;
  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => 'AppError(${kind.name}${code != null ? ':$code' : ''}): $message';
}

/// Memetakan exception dari Supabase, jaringan, atau validasi ke [AppError]
/// berbahasa Indonesia yang aman ditampilkan ke pengguna.
AppError mapError(Object error) {
  if (error is AppError) return error;

  if (error is TimeoutException) {
    return AppError(
      kind: ErrorKind.timeout,
      message: 'Koneksi terlalu lama merespons. Periksa sinyal internet lalu coba lagi.',
      cause: error,
    );
  }

  if (error is AuthException) {
    final lower = error.message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return AppError(
        kind: ErrorKind.unauthorized,
        message: 'Email atau kata sandi tidak sesuai.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (lower.contains('already registered') || lower.contains('user already exists')) {
      return AppError(
        kind: ErrorKind.conflict,
        message: 'Email ini sudah terdaftar. Silakan masuk.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (lower.contains('provider is not enabled') ||
        lower.contains('unsupported provider')) {
      return AppError(
        kind: ErrorKind.unauthorized,
        message:
            'Masuk dengan Google belum diaktifkan di server Supabase. Hubungi admin atau gunakan email dan kata sandi.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (lower.contains('different from the old password') ||
        lower.contains('same password')) {
      return AppError(
        kind: ErrorKind.validation,
        message: 'Kata sandi baru harus berbeda dari kata sandi sebelumnya.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (lower.contains('rate limit') ||
        lower.contains('too many requests') ||
        lower.contains('for security purposes')) {
      return AppError(
        kind: ErrorKind.validation,
        message: 'Permintaan terlalu sering. Tunggu beberapa saat lalu coba lagi.',
        code: error.statusCode,
        cause: error,
      );
    }
    if (lower.contains('expired') ||
        lower.contains('otp_expired') ||
        lower.contains('invalid recovery')) {
      return AppError(
        kind: ErrorKind.unauthorized,
        message:
            'Tautan pemulihan sudah kedaluwarsa atau tidak valid. Silakan minta tautan baru.',
        code: error.statusCode,
        cause: error,
      );
    }
    return AppError(
      kind: ErrorKind.unauthorized,
      message: 'Gagal memverifikasi akun. Silakan coba lagi.',
      code: error.statusCode,
      cause: error,
    );
  }

  if (error is PostgrestException) {
    return switch (error.code) {
      '42501' => AppError(
        kind: ErrorKind.forbidden,
        message: 'Anda tidak memiliki izin untuk melakukan tindakan ini.',
        code: error.code,
        cause: error,
      ),
      'P0002' => AppError(
        kind: ErrorKind.notFound,
        message: 'Data yang diminta tidak ditemukan.',
        code: error.code,
        cause: error,
      ),
      '23505' => AppError(
        kind: ErrorKind.conflict,
        message: 'Data sudah ada atau tindakan ini sudah pernah dilakukan.',
        code: error.code,
        cause: error,
      ),
      '23514' => AppError(
        kind: ErrorKind.validation,
        message: error.message.isNotEmpty
            ? error.message
            : 'Isian belum memenuhi aturan yang diwajibkan.',
        code: error.code,
        cause: error,
      ),
      _ => AppError(
        kind: ErrorKind.unknown,
        message: 'Gagal memproses data di server. Silakan coba lagi.',
        code: error.code,
        cause: error,
      ),
    };
  }

  if (error is StorageException) {
    return AppError(
      kind: ErrorKind.storage,
      message: 'Foto gagal diunggah atau diambil. Coba ulangi beberapa saat lagi.',
      code: error.statusCode,
      cause: error,
    );
  }

  final raw = error.toString().toLowerCase();
  if (raw.contains('socketexception') ||
      raw.contains('failed host lookup') ||
      raw.contains('connection refused') ||
      raw.contains('network')) {
    return AppError(
      kind: ErrorKind.network,
      message: 'Tidak ada koneksi internet. Simpan sebagai draf atau coba lagi nanti.',
      cause: error,
    );
  }

  return AppError(
    kind: ErrorKind.unknown,
    message: 'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.',
    cause: error,
  );
}
