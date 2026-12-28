// ============================================================================
// ASPIRA — Validator Formulir Autentikasi (bahasa Indonesia sederhana)
// ============================================================================

abstract final class AuthValidators {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validateNama(String? value) {
    final clean = value?.trim() ?? '';
    if (clean.isEmpty) return 'Nama lengkap wajib diisi.';
    if (clean.length < 2) return 'Nama minimal terdiri dari 2 karakter.';
    if (clean.length > 80) return 'Nama maksimal 80 karakter.';
    return null;
  }

  static String? validateEmail(String? value) {
    final clean = value?.trim() ?? '';
    if (clean.isEmpty) return 'Email wajib diisi.';
    if (!_emailPattern.hasMatch(clean)) return 'Format email belum valid.';
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Kata sandi wajib diisi.';
    if (value.length < 8) return 'Kata sandi minimal 8 karakter.';
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (value != password) return 'Konfirmasi kata sandi tidak sama.';
    return null;
  }
}
