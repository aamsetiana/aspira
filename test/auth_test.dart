// ============================================================================
// ASPIRA — Uji Autentikasi, Validator, Layar Pembuka/Masuk/Daftar & Redirect
// ============================================================================

import 'dart:typed_data';

import 'package:aspira/app/app.dart';
import 'package:aspira/app/router.dart';
import 'package:aspira/app/theme.dart';
import 'package:aspira/core/errors.dart';
import 'package:aspira/core/supabase.dart';
import 'package:aspira/features/auth/data/auth_repository.dart';
import 'package:aspira/features/auth/data/supabase_auth_repository.dart';
import 'package:aspira/features/auth/presentation/atur_ulang_sandi_page.dart';
import 'package:aspira/features/auth/presentation/auth_validators.dart';
import 'package:aspira/features/auth/presentation/masuk_page.dart';
import 'package:aspira/shared/models/enums.dart';
import 'package:aspira/shared/widgets/aspira_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

void main() {
  group('AuthValidators', () {
    test('validateNama menolak kosong, 1 huruf, dan > 80 huruf', () {
      expect(AuthValidators.validateNama(''), isNotNull);
      expect(AuthValidators.validateNama('A'), isNotNull);
      expect(AuthValidators.validateNama('a' * 81), isNotNull);
      expect(AuthValidators.validateNama('Sari Wulandari'), isNull);
    });

    test('validateEmail menolak format salah dan menerima email valid', () {
      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('bukan-email'), isNotNull);
      expect(AuthValidators.validateEmail('a@b'), isNotNull);
      expect(AuthValidators.validateEmail('sari@desa.id'), isNull);
    });

    test('validatePassword & validateConfirmPassword', () {
      expect(AuthValidators.validatePassword(''), isNotNull);
      expect(AuthValidators.validatePassword('1234567'), isNotNull);
      expect(AuthValidators.validatePassword('12345678'), isNull);
      expect(
        AuthValidators.validateConfirmPassword('beda1234', '12345678'),
        isNotNull,
      );
      expect(
        AuthValidators.validateConfirmPassword('12345678', '12345678'),
        isNull,
      );
    });
  });

  group('InMemoryAuthRepository', () {
    test('signUp validasi nama/email/sandi dan selalu peran warga', () async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      final badPass = await repo.signUp(
        nama: 'Budi',
        email: 'budi@desa.id',
        password: '123',
      );
      expect(badPass.isFailure, isTrue);

      final ok = await repo.signUp(
        nama: 'Budi Santoso',
        email: 'budi@desa.id',
        password: 'password123',
      );
      expect(ok.isSuccess, isTrue);
      expect(ok.dataOrNull?.peran, UserRole.warga);
    });

    test('resetPassword menolak email kosong dan sukses untuk email valid', () async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      expect((await repo.resetPassword(email: '')).isFailure, isTrue);
      expect((await repo.resetPassword(email: 'sari@desa.id')).isSuccess, isTrue);
    });

    test('signInWithGoogle masuk sebagai akun warga demo', () async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      final result = await repo.signInWithGoogle();
      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull?.peran, UserRole.warga);
      expect(repo.currentProfile?.peran, UserRole.warga);
    });

    test('signIn mengenali aamsetiana27@gmail.com sebagai Admin', () async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      final result = await repo.signIn(
        email: 'aamsetiana27@gmail.com',
        password: 'password123',
      );
      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull?.peran, UserRole.admin);
      expect(result.dataOrNull?.email, 'aamsetiana27@gmail.com');
    });

    test('resolveProfileDisplayName memprioritaskan nama, full_name, name, email, lalu Warga', () {
      expect(
        resolveProfileDisplayName(
          metadata: {'nama': 'Nama Utama', 'full_name': 'Full Name', 'name': 'Name'},
          email: 'user@gmail.com',
        ),
        'Nama Utama',
      );
      expect(
        resolveProfileDisplayName(
          metadata: {'full_name': 'Budi Google', 'name': 'Budi'},
          email: 'budi@gmail.com',
        ),
        'Budi Google',
      );
      expect(
        resolveProfileDisplayName(
          metadata: {'name': 'Ani Google'},
          email: 'ani@gmail.com',
        ),
        'Ani Google',
      );
      expect(
        resolveProfileDisplayName(metadata: const {}, email: 'warga.baru@gmail.com'),
        'warga.baru',
      );
      expect(
        resolveProfileDisplayName(metadata: const {}, email: 'x@y.com'),
        'Warga',
      );
    });

    test('shouldDismissOAuthInAppBrowser hanya aktif di iOS non-web', () {
      expect(
        shouldDismissOAuthInAppBrowser(
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        isTrue,
      );
      expect(
        shouldDismissOAuthInAppBrowser(
          isWeb: true,
          platform: TargetPlatform.iOS,
        ),
        isFalse,
      );
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ]) {
        expect(
          shouldDismissOAuthInAppBrowser(isWeb: false, platform: platform),
          isFalse,
        );
      }
    });

    test('kGoogleOAuthQueryParams meminta pemilih akun Google', () {
      expect(kGoogleOAuthQueryParams['prompt'], 'select_account');
    });

    test('isNormalInAppOAuthDismissal hanya true untuk dismiss iOS non-web', () {
      expect(
        isNormalInAppOAuthDismissal(
          launched: false,
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        isTrue,
      );
      expect(
        isNormalInAppOAuthDismissal(
          launched: true,
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        isFalse,
      );
      expect(
        isNormalInAppOAuthDismissal(
          launched: false,
          isWeb: true,
          platform: TargetPlatform.iOS,
        ),
        isFalse,
      );
      for (final platform in [
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ]) {
        expect(
          isNormalInAppOAuthDismissal(
            launched: false,
            isWeb: false,
            platform: platform,
          ),
          isFalse,
        );
      }
    });
  });

  group('Pembuka & Transisi Sesi tanpa kedipan', () {
    testWidgets('loading menampilkan Pembuka lalu langsung ke Dasbor Admin', (tester) async {
      final authRepo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoAdmin,
      );
      addTearDown(authRepo.dispose);

      final authState = ValueNotifier(const AuthState(loading: true));
      addTearDown(authState.dispose);
      final router = buildRouter(authState);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
          child: MaterialApp.router(
            theme: buildLightTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Lapor Warga dan Aspirasi'), findsOneWidget);
      expect(
        find.image(const AssetImage('assets/images/aspira-cerah.png')),
        findsOneWidget,
      );
      expect(find.text('Masuk Demo sebagai Warga'), findsNothing);

      authState.value = const AuthState(
        userId: 'demo-admin-1',
        isAdmin: true,
        loading: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Dasbor Admin'), findsOneWidget);
    });
  });

  group('Alur Masuk & Daftar', () {
    testWidgets('MasukPage validasi form, toggle sandi, dan masuk sebagai Warga', (tester) async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const AspiraApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Validasi saat kosong
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      // Toggle visibilitas kata sandi
      await tester.ensureVisible(find.byTooltip('Tampilkan kata sandi'));
      expect(find.byTooltip('Tampilkan kata sandi'), findsOneWidget);
      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pump();
      expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);

      // Masuk sebagai warga
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'sari.wulandari@desa.id');
      await tester.enterText(fields.at(1), 'rahasia123');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
    });

    testWidgets('MasukPage masuk dengan aamsetiana27@gmail.com menuju Dasbor Admin', (tester) async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const AspiraApp(),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'aamsetiana27@gmail.com');
      await tester.enterText(fields.at(1), 'rahasia123');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(repo.currentProfile?.peran, UserRole.admin);
      expect(find.text('Dasbor Admin'), findsOneWidget);
    });

    testWidgets('MasukPage dialog lupa kata sandi menampilkan konfirmasi', (tester) async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const AspiraApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();
      expect(find.text('Kirim Tautan'), findsOneWidget);

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(dialogField, 'sari@desa.id');
      await tester.tap(find.text('Kirim Tautan'));
      await tester.pumpAndSettle();

      expect(
        find.text('Tautan pemulihan telah dikirim ke sari@desa.id.'),
        findsOneWidget,
      );
    });

    testWidgets('DaftarPage validasi lalu daftar akun baru sebagai Warga', (tester) async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const AspiraApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Belum punya akun? Daftar'));
      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Buat akun warga baru'), findsOneWidget);
      expect(find.textContaining('Bukan untuk keadaan darurat'), findsNothing);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'A');
      await tester.enterText(fields.at(1), 'bukan-email');
      await tester.enterText(fields.at(2), '1234');
      await tester.enterText(fields.at(3), '5678');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Buat Akun'));
      await tester.tap(find.widgetWithText(FilledButton, 'Buat Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Nama minimal terdiri dari 2 karakter.'), findsOneWidget);
      expect(find.text('Format email belum valid.'), findsOneWidget);
      expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
      expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);

      await tester.enterText(fields.at(0), 'Budi Santoso');
      await tester.enterText(fields.at(1), 'budi@desa.id');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'password123');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Buat Akun'));
      await tester.tap(find.widgetWithText(FilledButton, 'Buat Akun'));
      await tester.pumpAndSettle();

      expect(repo.currentProfile?.peran, UserRole.warga);
      expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
    });

    testWidgets(
      'MasukPage compact 390x844 sesuai FigCraft di Mode Cerah & Gelap tanpa overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = InMemoryAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(repo)],
            child: const AspiraApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AspiraOrbLogo), findsOneWidget);
        expect(find.bySemanticsLabel('ASPIRA'), findsOneWidget);
        expect(
          find.image(const AssetImage('assets/images/foto-kota.jpg')),
          findsNothing,
        );
        expect(find.text('Selamat datang'), findsOneWidget);
        expect(find.text('Masukkan email Anda'), findsOneWidget);
        expect(find.text('nama@email.com'), findsNothing);
        expect(find.text('Lupa kata sandi?'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
        expect(find.text('Atau lanjutkan dengan'), findsOneWidget);
        expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
        expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
        expect(find.textContaining('Warga dan Admin masuk lewat halaman ini'), findsNothing);
        expect(find.textContaining('Bukan untuk keadaan darurat'), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Ubah ke Mode Gelap'));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Ubah ke Mode Cerah'), findsOneWidget);
        expect(find.byType(AspiraOrbLogo), findsOneWidget);
        expect(
          find.image(const AssetImage('assets/images/foto-kota.jpg')),
          findsNothing,
        );
        expect(find.text('Selamat datang'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
        expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    for (final entry in const <String, Size>{
      'compact 360×800': Size(360, 800),
      'compact 390×844': Size(390, 844),
      'expanded 1280×800': Size(1280, 800),
    }.entries) {
      for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'MasukPage bebas overflow (${entry.key}, ${mode.name})',
          (tester) async {
            tester.view.physicalSize = entry.value;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final repo = InMemoryAuthRepository();
            addTearDown(repo.dispose);

            await tester.pumpWidget(
              ProviderScope(
                overrides: [authRepositoryProvider.overrideWithValue(repo)],
                child: MaterialApp(
                  theme: buildLightTheme(),
                  darkTheme: buildDarkTheme(),
                  themeMode: mode,
                  home: const MasukPage(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(AspiraOrbLogo), findsOneWidget);
            expect(
              find.image(const AssetImage('assets/images/foto-kota.jpg')),
              findsNothing,
            );
            expect(find.text('Selamat datang'), findsOneWidget);
            expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
            expect(find.text('Atau lanjutkan dengan'), findsOneWidget);
            expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
            expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'MasukPage tombol Lanjutkan dengan Google langsung masuk ke Beranda',
      (tester) async {
        final repo = InMemoryAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(repo)],
            child: const AspiraApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Lanjutkan dengan Google'));
        await tester.tap(find.text('Lanjutkan dengan Google'));
        await tester.pumpAndSettle();

        expect(repo.currentProfile?.peran, UserRole.warga);
        expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
      },
    );
  });

  group('Redirect OAuth Callback', () {
    testWidgets(
      'loginCallback menampilkan Pembuka bila bawa code saat belum login',
      (tester) async {
        final authRepo = InMemoryAuthRepository();
        addTearDown(authRepo.dispose);

        final authState = ValueNotifier(const AuthState(loading: false));
        addTearDown(authState.dispose);
        final router = buildRouter(
          authState,
          initialLocation: '${Routes.loginCallback}?code=pkce123',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
            child: MaterialApp.router(
              theme: buildLightTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Lapor Warga dan Aspirasi'), findsOneWidget);
      },
    );

    testWidgets(
      'loginCallback tanpa code saat belum login diarahkan ke /masuk',
      (tester) async {
        final authRepo = InMemoryAuthRepository();
        addTearDown(authRepo.dispose);

        final authState = ValueNotifier(const AuthState(loading: false));
        addTearDown(authState.dispose);
        final router = buildRouter(
          authState,
          initialLocation: Routes.loginCallback,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
            child: MaterialApp.router(
              theme: buildLightTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Selamat datang'), findsOneWidget);
      },
    );

    testWidgets(
      'loginCallback saat sudah login langsung diarahkan ke /beranda',
      (tester) async {
        final authRepo = InMemoryAuthRepository(
          initialProfile: InMemoryAuthRepository.demoWarga,
        );
        addTearDown(authRepo.dispose);

        final authState = ValueNotifier(
          const AuthState(userId: 'demo-warga-1', loading: false),
        );
        addTearDown(authState.dispose);
        final router = buildRouter(
          authState,
          initialLocation: Routes.loginCallback,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
            child: MaterialApp.router(
              theme: buildLightTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
      },
    );

    testWidgets(
      'rute akar / saat sudah login sebagai Warga diarahkan ke /beranda',
      (tester) async {
        final authRepo = InMemoryAuthRepository(
          initialProfile: InMemoryAuthRepository.demoWarga,
        );
        addTearDown(authRepo.dispose);

        final authState = ValueNotifier(
          const AuthState(userId: 'demo-warga-1', loading: false),
        );
        addTearDown(authState.dispose);
        final router = buildRouter(authState, initialLocation: '/');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
            child: MaterialApp.router(
              theme: buildLightTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Laporan terbaru di sekitar'), findsOneWidget);
      },
    );

    testWidgets(
      'rute akar / saat sudah login sebagai Admin diarahkan ke /admin',
      (tester) async {
        final authRepo = InMemoryAuthRepository(
          initialProfile: InMemoryAuthRepository.demoAdmin,
        );
        addTearDown(authRepo.dispose);

        final authState = ValueNotifier(
          const AuthState(userId: 'demo-admin-1', isAdmin: true, loading: false),
        );
        addTearDown(authState.dispose);
        final router = buildRouter(authState, initialLocation: '/');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
            child: MaterialApp.router(
              theme: buildLightTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Dasbor Admin'), findsOneWidget);
      },
    );

    testWidgets(
      'rute akar / dengan ?code= saat belum login menampilkan Pembuka (callback custom scheme iOS)',
      (tester) async {
        final authRepo = InMemoryAuthRepository();
        addTearDown(authRepo.dispose);

        final authState = ValueNotifier(const AuthState(loading: false));
        addTearDown(authState.dispose);
        final router = buildRouter(
          authState,
          initialLocation: '/?code=oauth-ios-test',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
            child: MaterialApp.router(
              theme: buildLightTheme(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Lapor Warga dan Aspirasi'), findsOneWidget);
      },
    );
  });

  group('Pemulihan Kata Sandi via Email', () {
    test('buildResetPasswordRedirectUrl memakai null di Web dan deep link di native', () {
      expect(buildResetPasswordRedirectUrl(isWeb: true), isNull);
      expect(buildResetPasswordRedirectUrl(isWeb: false), kOAuthRedirectUrl);
    });

    test('mapError memetakan kesalahan pemulihan kata sandi ke bahasa Indonesia', () {
      expect(
        mapError(const AuthException('New password should be different from the old password.'))
            .message,
        'Kata sandi baru harus berbeda dari kata sandi sebelumnya.',
      );
      expect(
        mapError(const AuthException('Email rate limit exceeded')).message,
        'Permintaan terlalu sering. Tunggu beberapa saat lalu coba lagi.',
      );
      expect(
        mapError(const AuthException('Email link is invalid or has expired'))
            .message,
        'Tautan pemulihan sudah kedaluwarsa atau tidak valid. Silakan minta tautan baru.',
      );
    });

    test('InMemoryAuthRepository updatePassword dan cancelPasswordRecovery', () async {
      final repo = InMemoryAuthRepository();
      addTearDown(repo.dispose);

      repo.triggerPasswordRecovery(profile: InMemoryAuthRepository.demoAdmin);
      expect(repo.isPasswordRecoveryPending, isTrue);

      final shortRes = await repo.updatePassword(newPassword: '123');
      expect(shortRes.isFailure, isTrue);
      expect(repo.isPasswordRecoveryPending, isTrue);

      final okRes = await repo.updatePassword(newPassword: 'passwordBaru123');
      expect(okRes.isSuccess, isTrue);
      expect(repo.isPasswordRecoveryPending, isFalse);

      repo.triggerPasswordRecovery(profile: InMemoryAuthRepository.demoWarga);
      expect(repo.isPasswordRecoveryPending, isTrue);
      final cancelRes = await repo.cancelPasswordRecovery();
      expect(cancelRes.isSuccess, isTrue);
      expect(repo.isPasswordRecoveryPending, isFalse);
      expect(repo.currentProfile, isNull);
    });

    testWidgets(
      'event passwordRecovery mengarahkan ke AturUlangSandiPage, validasi, lalu ke Dasbor Admin',
      (tester) async {
        final repo = InMemoryAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(repo)],
            child: const AspiraApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Selamat datang'), findsOneWidget);

        repo.triggerPasswordRecovery(
          profile: InMemoryAuthRepository.demoAdmin.copyWith(
            email: 'aamsetiana27@gmail.com',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Buat kata sandi baru'), findsOneWidget);
        expect(find.textContaining('aamsetiana27@gmail.com'), findsOneWidget);

        // Validasi sandi pendek & konfirmasi tidak sama.
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), '1234');
        await tester.enterText(fields.at(1), '5678');
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kata Sandi'));
        await tester.pumpAndSettle();
        expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
        expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);

        // Simpan sandi baru yang valid -> lanjut ke Dasbor Admin.
        await tester.enterText(fields.at(0), 'SandiBaru123!');
        await tester.enterText(fields.at(1), 'SandiBaru123!');
        await tester.tap(find.widgetWithText(FilledButton, 'Simpan Kata Sandi'));
        await tester.pumpAndSettle();

        expect(repo.isPasswordRecoveryPending, isFalse);
        expect(find.text('Kata sandi berhasil diperbarui.'), findsOneWidget);
        expect(find.text('Dasbor Admin'), findsOneWidget);
      },
    );

    testWidgets(
      'Batal & Kembali ke Masuk membatalkan mode pemulihan kata sandi',
      (tester) async {
        final repo = InMemoryAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(repo)],
            child: const AspiraApp(),
          ),
        );
        await tester.pumpAndSettle();

        repo.triggerPasswordRecovery(profile: InMemoryAuthRepository.demoWarga);
        await tester.pumpAndSettle();
        expect(find.text('Buat kata sandi baru'), findsOneWidget);

        await tester.tap(find.text('Batal & Kembali ke Masuk'));
        await tester.pumpAndSettle();

        expect(repo.isPasswordRecoveryPending, isFalse);
        expect(repo.currentProfile, isNull);
        expect(find.text('Selamat datang'), findsOneWidget);
      },
    );

    for (final entry in const <String, Size>{
      'compact 360×800': Size(360, 800),
      'expanded 1280×800': Size(1280, 800),
    }.entries) {
      for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'AturUlangSandiPage bebas overflow (${entry.key}, ${mode.name})',
          (tester) async {
            tester.view.physicalSize = entry.value;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final repo = InMemoryAuthRepository(
              initialProfile: InMemoryAuthRepository.demoWarga,
            );
            addTearDown(repo.dispose);

            await tester.pumpWidget(
              ProviderScope(
                overrides: [authRepositoryProvider.overrideWithValue(repo)],
                child: MaterialApp(
                  theme: buildLightTheme(),
                  darkTheme: buildDarkTheme(),
                  themeMode: mode,
                  home: const AturUlangSandiPage(),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.text('Buat kata sandi baru'), findsOneWidget);
            expect(find.text('Simpan Kata Sandi'), findsOneWidget);
          },
        );
      }
    }
  });

  group('Edit Profil Warga (Helper & Repository)', () {
    test('normalizeOptionalProfileText dan extractAvatarStoragePath bekerja benar', () {
      expect(normalizeOptionalProfileText(null), isNull);
      expect(normalizeOptionalProfileText('   '), isNull);
      expect(normalizeOptionalProfileText('  abc  '), 'abc');

      expect(extractAvatarStoragePath(null), isNull);
      expect(extractAvatarStoragePath('https://example.com/photo.jpg'), isNull);
      expect(
        extractAvatarStoragePath(
          'https://abc.supabase.co/storage/v1/object/public/avatars/uid-1/avatar_123.jpg?t=99',
        ),
        'uid-1/avatar_123.jpg',
      );
      expect(
        extractAvatarStoragePath(
          'https://abc.supabase.co/storage/v1/object/public/avatars/uid-1/foto%20profil.jpg#top',
        ),
        'uid-1/foto profil.jpg',
      );
    });

    test('InMemoryAuthRepository.updateProfile memperbarui nama, email, dan avatar tanpa mengubah peran', () async {
      final loggedOutRepo = InMemoryAuthRepository();
      addTearDown(loggedOutRepo.dispose);
      final unauthRes = await loggedOutRepo.updateProfile(
        const UpdateProfileInput(
          nama: 'Warga Tanpa Sesi',
          email: 'warga@desa.id',
        ),
      );
      expect(unauthRes.isFailure, isTrue);
      expect(unauthRes.errorOrNull?.kind, ErrorKind.unauthorized);

      final repo = InMemoryAuthRepository(
        initialProfile: InMemoryAuthRepository.demoWarga,
      );
      addTearDown(repo.dispose);

      final badNameRes = await repo.updateProfile(
        const UpdateProfileInput(nama: 'A', email: 'sari@desa.id'),
      );
      expect(badNameRes.isFailure, isTrue);
      expect(badNameRes.errorOrNull?.kind, ErrorKind.validation);

      final badEmailRes = await repo.updateProfile(
        const UpdateProfileInput(nama: 'Sari Mulyani', email: 'bukan-email'),
      );
      expect(badEmailRes.isFailure, isTrue);
      expect(badEmailRes.errorOrNull?.kind, ErrorKind.validation);

      final avatarBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
      final okRes = await repo.updateProfile(
        UpdateProfileInput(
          nama: '  Sari Mulyani  ',
          email: '  Sari.Mulyani@Desa.ID ',
          newAvatarBytes: avatarBytes,
        ),
      );
      expect(okRes.isSuccess, isTrue);
      final updated = okRes.dataOrNull!.profile;
      expect(okRes.dataOrNull!.pendingEmailConfirmation, isNull);
      expect(updated.nama, 'Sari Mulyani');
      expect(updated.email, 'sari.mulyani@desa.id');
      expect(updated.peran, UserRole.warga);
      expect(updated.avatarUrl, startsWith('data:image/jpeg;base64,'));
      expect(updated.diperbaruiPada, isNotNull);

      final clearedRes = await repo.updateProfile(
        const UpdateProfileInput(
          nama: 'Sari Mulyani',
          email: 'sari.mulyani@desa.id',
          removeAvatar: true,
        ),
      );
      expect(clearedRes.isSuccess, isTrue);
      final cleared = clearedRes.dataOrNull!.profile;
      expect(cleared.avatarUrl, isNull);
      expect(cleared.peran, UserRole.warga);
    });
  });
}
