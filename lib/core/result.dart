// ============================================================================
// ASPIRA — Tipe hasil terstruktur (Sukses / Gagal)
// ----------------------------------------------------------------------------
// Rujukan: RANCANGAN.md §8.2, Lampiran B
// ============================================================================

import 'errors.dart';

/// Hasil operasi repository/service agar lapisan UI menangani sukses dan gagal
/// secara eksplisit tanpa menebak tipe exception.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get dataOrNull => switch (this) {
    Success<T>(:final data) => data,
    Failure<T>() => null,
  };

  AppError? get errorOrNull => switch (this) {
    Success<T>() => null,
    Failure<T>(:final error) => error,
  };

  R when<R>({
    required R Function(T data) success,
    required R Function(AppError error) failure,
  }) {
    return switch (this) {
      Success<T>(:final data) => success(data),
      Failure<T>(:final error) => failure(error),
    };
  }

  Result<R> map<R>(R Function(T data) transform) {
    return switch (this) {
      Success<T>(:final data) => Success<R>(transform(data)),
      Failure<T>(:final error) => Failure<R>(error),
    };
  }
}

final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);

  final AppError error;
}
