// ============================================================================
// ASPIRA — Layar Edit Profil Warga (Ringkas: Foto, Nama & Email)
// ----------------------------------------------------------------------------
// Tidak mengimpor `supabase_flutter`. Semua perubahan dikirim lewat
// `authRepositoryProvider.updateProfile`. Foto profil diproses melalui
// `cameraServiceProvider` sehingga otomatis terkompresi dan bebas EXIF/GPS.
// ============================================================================

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/result.dart';
import '../../../services/camera_service.dart';
import '../../reports/presentation/widgets/warga_glass_ui.dart';
import '../data/auth_repository.dart';
import 'auth_validators.dart';

/// Membuka layar penuh Edit Profil pada navigator root agar menutupi dock
/// bawah. Mengembalikan [ProfileUpdateResult] bila berhasil disimpan.
Future<ProfileUpdateResult?> openEditProfilPage(BuildContext context) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return Navigator.of(context, rootNavigator: true).push<ProfileUpdateResult>(
    PageRouteBuilder<ProfileUpdateResult>(
      transitionDuration: Duration(milliseconds: reduceMotion ? 100 : 280),
      reverseTransitionDuration: Duration(
        milliseconds: reduceMotion ? 100 : 220,
      ),
      pageBuilder: (_, _, _) => const EditProfilPage(),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        if (reduceMotion) {
          return FadeTransition(opacity: curved, child: child);
        }
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class EditProfilPage extends ConsumerStatefulWidget {
  const EditProfilPage({super.key});

  @override
  ConsumerState<EditProfilPage> createState() => _EditProfilPageState();
}

class _EditProfilPageState extends ConsumerState<EditProfilPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _emailController;

  late final String _initialNama;
  late final String _initialEmail;
  late final String? _initialAvatarUrl;

  Uint8List? _pendingAvatarBytes;
  bool _removeAvatar = false;
  bool _saving = false;
  bool _pickingPhoto = false;
  bool _allowPop = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(currentProfileProvider);
    _initialNama = profile?.nama ?? '';
    _initialEmail = profile?.email ?? '';
    _initialAvatarUrl = profile?.avatarUrl;

    _namaController = TextEditingController(text: _initialNama);
    _emailController = TextEditingController(text: _initialEmail);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    return _namaController.text.trim() != _initialNama.trim() ||
        _emailController.text.trim().toLowerCase() !=
            _initialEmail.trim().toLowerCase() ||
        _pendingAvatarBytes != null ||
        _removeAvatar;
  }

  bool get _hasVisibleAvatar {
    if (_pendingAvatarBytes != null) return true;
    if (_removeAvatar) return false;
    return (_initialAvatarUrl?.trim().isNotEmpty ?? false);
  }

  Future<void> _handleBackPressed() async {
    if (_saving) return;
    if (!_hasUnsavedChanges) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final discard = await _confirmDiscardChanges();
    if (discard && mounted) {
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<bool> _confirmDiscardChanges() async {
    final p = WargaPalette.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.glassBorder),
        ),
        title: Text(
          'Buang perubahan?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Perubahan profil yang belum disimpan akan hilang.',
          style: TextStyle(color: p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lanjut mengedit'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _pickAvatar() async {
    if (_pickingPhoto || _saving) return;
    final camera = ref.read(cameraServiceProvider);

    if (!camera.supportsDirectCamera) {
      await _pickFromGallery(camera);
      return;
    }

    final p = WargaPalette.of(context);
    final choice = await showModalBottomSheet<_PhotoSourceChoice>(
      context: context,
      backgroundColor: p.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ubah foto profil',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                minVerticalPadding: 14,
                leading: Icon(Icons.photo_camera_outlined, color: p.textPrimary),
                title: Text(
                  'Ambil foto',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop(_PhotoSourceChoice.camera),
              ),
              ListTile(
                minVerticalPadding: 14,
                leading: Icon(Icons.photo_library_outlined, color: p.textPrimary),
                title: Text(
                  'Pilih dari galeri',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop(_PhotoSourceChoice.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == _PhotoSourceChoice.camera) {
      await _takeWithCamera(camera);
    } else {
      await _pickFromGallery(camera);
    }
  }

  Future<void> _takeWithCamera(CameraService camera) async {
    setState(() {
      _pickingPhoto = true;
      _errorMessage = null;
    });
    final res = await camera.takePhoto();
    if (!mounted) return;
    setState(() => _pickingPhoto = false);
    res.when(
      success: (photo) {
        if (photo == null) return;
        final bytes = photo.bytes;
        if (bytes == null || bytes.isEmpty) {
          setState(() {
            _errorMessage = 'Foto tidak dapat dibaca. Coba pilih foto lain.';
          });
          return;
        }
        setState(() {
          _pendingAvatarBytes = bytes;
          _removeAvatar = false;
        });
      },
      failure: (error) => setState(() => _errorMessage = error.message),
    );
  }

  Future<void> _pickFromGallery(CameraService camera) async {
    setState(() {
      _pickingPhoto = true;
      _errorMessage = null;
    });
    final res = await camera.pickFromGallery(maxCount: 1);
    if (!mounted) return;
    setState(() => _pickingPhoto = false);
    res.when(
      success: (photos) {
        if (photos.isEmpty) return;
        final bytes = photos.first.bytes;
        if (bytes == null || bytes.isEmpty) {
          setState(() {
            _errorMessage = 'Foto tidak dapat dibaca. Coba pilih foto lain.';
          });
          return;
        }
        setState(() {
          _pendingAvatarBytes = bytes;
          _removeAvatar = false;
        });
      },
      failure: (error) => setState(() => _errorMessage = error.message),
    );
  }

  void _clearAvatar() {
    setState(() {
      _pendingAvatarBytes = null;
      _removeAvatar = true;
      _errorMessage = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    final result = await ref.read(authRepositoryProvider).updateProfile(
          UpdateProfileInput(
            nama: _namaController.text,
            email: _emailController.text,
            newAvatarBytes: _pendingAvatarBytes,
            removeAvatar: _removeAvatar,
          ),
        );

    if (!mounted) return;
    switch (result) {
      case Success<ProfileUpdateResult>(:final data):
        setState(() {
          _saving = false;
          _allowPop = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop(data);
        });
      case Failure<ProfileUpdateResult>(:final error):
        setState(() {
          _saving = false;
          _errorMessage = error.message;
        });
    }
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String label,
    required IconData icon,
    String? hint,
    String? helper,
  }) {
    final p = WargaPalette.of(context);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 2,
      prefixIcon: Icon(icon, size: 20, color: p.textMuted),
      filled: true,
      fillColor: p.glassStrong.withValues(alpha: 0.72),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.accent, width: 1.5),
      ),
      errorMaxLines: 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AspiraThemeTokens.of(context);
    final p = WargaPalette.of(context);
    final previewName = _namaController.text.trim().isEmpty
        ? (_initialNama.isEmpty ? 'Warga' : _initialNama)
        : _namaController.text.trim();

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackPressed();
        }
      },
      child: Scaffold(
        backgroundColor: p.background,
        resizeToAvoidBottomInset: true,
        body: WargaAmbientBackdrop(
          child: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          WargaGlassIconButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Kembali',
                            onPressed: _handleBackPressed,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Edit profil',
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Perbarui nama, email, dan foto akun Anda',
                                  style: TextStyle(
                                    color: p.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      WargaGlassCard(
                        padding: const EdgeInsets.all(18),
                        borderRadius: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                WargaInitialsAvatar(
                                  name: previewName,
                                  size: 76,
                                  avatarUrl:
                                      _removeAvatar ? null : _initialAvatarUrl,
                                  avatarBytes: _pendingAvatarBytes,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      FilledButton.tonalIcon(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(0, 48),
                                          shape: const StadiumBorder(),
                                          backgroundColor: p.accentContainer,
                                          foregroundColor: p.onAccentContainer,
                                        ),
                                        onPressed: _pickingPhoto || _saving
                                            ? null
                                            : _pickAvatar,
                                        icon: _pickingPhoto
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.photo_camera_outlined,
                                                size: 18,
                                              ),
                                        label: const Text('Ganti foto'),
                                      ),
                                      if (_hasVisibleAvatar)
                                        OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(0, 48),
                                            shape: const StadiumBorder(),
                                            foregroundColor: tokens.destructive,
                                            side: BorderSide(
                                              color: tokens.destructive
                                                  .withValues(alpha: 0.45),
                                            ),
                                          ),
                                          onPressed: _saving
                                              ? null
                                              : _clearAvatar,
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                          ),
                                          label: const Text('Hapus foto'),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Format JPEG otomatis dikompresi (maks. 500 KB) dan dibersihkan dari metadata EXIF/lokasi demi privasi.',
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      WargaGlassCard(
                        padding: const EdgeInsets.all(18),
                        borderRadius: 24,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                key: const ValueKey('edit-profil-nama'),
                                controller: _namaController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                maxLength: 80,
                                decoration: _inputDecoration(
                                  context,
                                  label: 'Nama lengkap *',
                                  hint: 'Masukkan nama lengkap Anda',
                                  icon: Icons.person_outline_rounded,
                                ),
                                validator: AuthValidators.validateNama,
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                key: const ValueKey('edit-profil-email'),
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                textInputAction: TextInputAction.done,
                                decoration: _inputDecoration(
                                  context,
                                  label: 'Email *',
                                  hint: 'Masukkan email Anda',
                                  icon: Icons.email_outlined,
                                  helper:
                                      'Jika email diubah, tautan konfirmasi akan dikirim ke email baru.',
                                ),
                                validator: AuthValidators.validateEmail,
                                onFieldSubmitted: (_) => _save(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: tokens.destructive.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: tokens.destructive.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                size: 20,
                                color: tokens.destructive,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const ValueKey('edit-profil-simpan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          minimumSize: const Size.fromHeight(52),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: p.onAccent,
                                ),
                              )
                            : const Text(
                                'Simpan perubahan',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _saving ? null : _handleBackPressed,
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _PhotoSourceChoice { camera, gallery }
