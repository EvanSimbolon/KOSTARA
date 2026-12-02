import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:belajar_dart/config/app.dart';
import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/data/services/token_session_service.dart';
import 'package:belajar_dart/domain/models/riwayat_pembayaran.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/auth/widgets/login_screen.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/ui/floating_bottom_nav.dart';
import 'package:belajar_dart/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:belajar_dart/ui/core/ui/kostara_profile_photo_viewer.dart';
import 'package:belajar_dart/ui/kalender/widgets/kalender_screen.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_language_sheet.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_notification_settings_sheet.dart';
import 'package:belajar_dart/ui/profil/widgets/pengaturan_screen.dart';
import 'package:belajar_dart/ui/profil/widgets/ubah_profil_screen.dart';
import 'package:belajar_dart/utils/formatters.dart';

void main() {
  testWidgets('Landing screen renders', (WidgetTester tester) async {
    // Memastikan widget utama dijalankan
    await tester.pumpWidget(const KostaraApp());

    // Mengecek teks selamat datang
    expect(find.text('Selamat datang di KOSTARA'), findsOneWidget);
  });

  testWidgets('Kalender screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: KalenderScreen()));

    expect(find.byType(KalenderScreen), findsOneWidget);
  });

  test('AppRoutes.dashboard tidak bentrok dengan root route', () {
    expect(AppRoutes.dashboard, isNot('/'));
    expect(AppRoutes.dashboard, '/dashboard');
  });

  test('RiwayatPembayaran.berhasil mengenali status Berhasil dan Terverifikasi', () {
    const berhasil = RiwayatPembayaran(
      bulan: 'November 2026',
      nominal: 'Rp 1.000.000',
      tanggal: '15 November 2026',
      status: 'Berhasil',
    );
    const terverifikasi = RiwayatPembayaran(
      bulan: 'November 2026',
      nominal: 'Rp 1.000.000',
      tanggal: '15 November 2026',
      status: 'Terverifikasi',
    );
    const menunggu = RiwayatPembayaran(
      bulan: 'November 2026',
      nominal: 'Rp 1.000.000',
      tanggal: '15 November 2026',
      status: 'Menunggu',
    );

    expect(berhasil.berhasil, isTrue);
    expect(terverifikasi.berhasil, isTrue);
    expect(menunggu.berhasil, isFalse);
  });

  testWidgets('KostaraPressable menghormati reduced-motion & press scale', (
    WidgetTester tester,
  ) async {
    Future<void> pumpBox({required bool disableAnimations}) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: const MaterialApp(
            home: Scaffold(
              body: Center(
                child: KostaraPressable(
                  child: SizedBox(width: 100, height: 48),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await pumpBox(disableAnimations: false);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(KostaraPressable)),
    );
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.97);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);

    await pumpBox(disableAnimations: true);
    final reducedGesture = await tester.startGesture(
      tester.getCenter(find.byType(KostaraPressable)),
    );
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
    await reducedGesture.up();
    await tester.pump();
  });

  testWidgets('FloatingBottomNav menggeser indikator aktif sesuai tab', (
    WidgetTester tester,
  ) async {
    int selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: FloatingBottomNav(
              selectedIndex: selected,
              items: const [
                FloatingNavItem(icon: Icons.home_rounded, label: 'Beranda'),
                FloatingNavItem(icon: Icons.bed_rounded, label: 'Kamar'),
                FloatingNavItem(icon: Icons.person_rounded, label: 'Profil'),
              ],
              onTap: (i) => setState(() => selected = i),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).alignment,
      const Alignment(-1.0, 0),
    );

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<AnimatedAlign>(find.byType(AnimatedAlign)).alignment,
      const Alignment(1.0, 0),
    );
  });

  testWidgets(
    'showKostaraProfilePhotoZoom menampilkan pratinjau zoom foto profil dan bisa ditutup',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    showKostaraProfilePhotoZoom(
                      context: context,
                      displayName: 'Budi Santoso',
                    );
                  },
                  child: const Text('Buka Foto'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Foto'));
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Belum ada foto profil'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Budi Santoso'), findsNothing);
    },
  );

  test(
    'NotificationPreferences menyaring kategori dan tersimpan di SharedPreferences',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = NotificationService();

      const custom = NotificationPreferences(
        aktif: true,
        pembayaran: true,
        keluhan: false,
        pemeliharaan: true,
      );

      await service.updatePreferences(custom);
      final reloaded = await service.getPreferences(forceReload: true);

      expect(reloaded.aktif, isTrue);
      expect(reloaded.pembayaran, isTrue);
      expect(reloaded.keluhan, isFalse);
      expect(reloaded.pemeliharaan, isTrue);

      expect(
        reloaded.shouldDeliver(
          judul: 'Pengingat Tagihan Kos',
          pesan: 'Jatuh tempo besok',
          tagihanId: 't-1',
        ),
        isTrue,
      );
      expect(
        reloaded.shouldDeliver(
          judul: 'Keluhan Baru',
          pesan: 'Keran air bocor',
        ),
        isFalse,
      );
      expect(
        reloaded.shouldDeliver(
          judul: 'Jadwal Maintenance AC',
          pesan: 'Servis berkala kamar A01',
          jadwalPemeliharaanId: 'm-1',
        ),
        isTrue,
      );

      final muted = reloaded.copyWith(aktif: false);
      expect(
        muted.shouldDeliver(
          judul: 'Pengingat Tagihan Kos',
          pesan: 'Jatuh tempo besok',
          tagihanId: 't-1',
        ),
        isFalse,
      );
    },
  );

  testWidgets(
    'showKostaraConfirmDialog mengembalikan hasil tombol dan memenuhi touch target >= 48dp',
    (WidgetTester tester) async {
      bool? lastResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    lastResult = await showKostaraConfirmDialog(
                      context: context,
                      title: 'Keluar dari Akun?',
                      message:
                          'Anda perlu masuk kembali untuk mengakses data kos.',
                      confirmLabel: 'Keluar',
                      cancelLabel: 'Batal',
                    );
                  },
                  child: const Text('Buka Dialog'),
                ),
              ),
            ),
          ),
        ),
      );

      // Uji tombol Batal
      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      expect(
        tester.getSize(find.widgetWithText(TextButton, 'Batal')).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.widgetWithText(ElevatedButton, 'Keluar')).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(lastResult, isFalse);

      // Uji tombol Keluar
      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(lastResult, isTrue);
    },
  );

  test(
    'KostaraLocaleService menyimpan bahasa ke SharedPreferences dan mengubah terjemahan & format tanggal',
    () async {
      SharedPreferences.setMockInitialValues({});
      final locale = KostaraLocaleService.instance;
      addTearDown(locale.resetForTest);

      locale.resetForTest();
      expect(locale.language, KostaraLanguage.id);
      expect(locale.tr('Bahasa', 'Language'), 'Bahasa');
      expect(
        Formatters.tanggalPanjang(DateTime(2026, 8, 17)),
        '17 Agustus 2026',
      );

      await locale.setLanguage(KostaraLanguage.en);
      expect(locale.language, KostaraLanguage.en);
      expect(locale.tr('Bahasa', 'Language'), 'Language');
      expect(
        Formatters.tanggalPanjang(DateTime(2026, 8, 17)),
        '17 August 2026',
      );

      // Pastikan tersimpan persisten di SharedPreferences saat dimuat ulang
      locale.resetForTest();
      final reloaded = await locale.load(forceReload: true);
      expect(reloaded, KostaraLanguage.en);
    },
  );

  testWidgets(
    'showKostaraLanguagePickerSheet mengganti bahasa aplikasi secara langsung',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final locale = KostaraLocaleService.instance;
      locale.resetForTest();
      addTearDown(locale.resetForTest);

      await tester.pumpWidget(
        AnimatedBuilder(
          animation: locale,
          builder: (context, _) => MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(locale.tr('Preferensi', 'Preferences')),
                      ElevatedButton(
                        onPressed: () =>
                            showKostaraLanguagePickerSheet(context),
                        child: Text(locale.displayLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Preferensi'), findsOneWidget);
      expect(find.text('Indonesia'), findsOneWidget);

      await tester.tap(find.text('Indonesia'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Bahasa'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(locale.language, KostaraLanguage.en);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
    },
  );

  testWidgets(
    'PengaturanScreen penghuni fokus notifikasi tanpa uji notifikasi, keamanan, dan duplikasi tentang aplikasi',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      KostaraLocaleService.instance.resetForTest();
      addTearDown(KostaraLocaleService.instance.resetForTest);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PengaturanScreen(onBack: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aktifkan Notifikasi'), findsOneWidget);
      expect(find.text('Pembayaran & Tagihan'), findsOneWidget);
      expect(find.text('Kirim Notifikasi Uji'), findsNothing);
      expect(find.text('Tentang Aplikasi'), findsNothing);
      expect(find.text('Informasi Akun'), findsNothing);
      expect(find.text('Verifikasi Nomor HP'), findsNothing);
    },
  );

  testWidgets(
    'showKostaraNotificationSettingsSheet admin tidak menampilkan tombol uji notifikasi',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      KostaraLocaleService.instance.resetForTest();
      addTearDown(KostaraLocaleService.instance.resetForTest);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showKostaraNotificationSettingsSheet(
                    context: context,
                    isAdmin: true,
                  ),
                  child: const Text('Buka Notif'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Notif'));
      await tester.pumpAndSettle();

      expect(find.text('Pengaturan Notifikasi'), findsOneWidget);
      expect(find.text('Aktifkan Notifikasi'), findsOneWidget);
      expect(find.text('Kirim Notifikasi Uji'), findsNothing);
    },
  );

  testWidgets(
    'UbahProfilScreen menampilkan Token Akses read-only yang tidak bisa diubah',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      KostaraLocaleService.instance.resetForTest();
      addTearDown(KostaraLocaleService.instance.resetForTest);

      await TokenSessionService().simpan('KST-8842-AB');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UbahProfilScreen(onBack: () {}, onSaved: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Token Akses'), findsOneWidget);
      final tokenField = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == 'KST-8842-AB',
        ),
      );
      expect(tokenField.readOnly, isTrue);
      expect(tokenField.obscureText, isTrue);

      // Pastikan tombol mata bisa membuka tampilan token namun tetap read-only
      await tester.ensureVisible(find.byIcon(Icons.visibility_off_outlined));
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pumpAndSettle();

      final revealedField = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == 'KST-8842-AB',
        ),
      );
      expect(revealedField.readOnly, isTrue);
      expect(revealedField.obscureText, isFalse);
    },
  );

  testWidgets(
    'LoginScreen admin membatalkan dialog Daftar dan Lupa Kata Sandi tanpa redscreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LoginScreen(isAdmin: true)),
      );
      await tester.pumpAndSettle();

      // Buka dialog Daftar Akun Pemilik, isi teks, lalu batalkan
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Akun Pemilik'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Nama lengkap'),
        'Budi',
      );
      await tester.tap(find.text('Batal'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Akun Pemilik'), findsNothing);
      expect(tester.takeException(), isNull);

      // Buka dialog Lupa Kata Sandi, isi teks, lalu batalkan
      await tester.ensureVisible(find.text('Lupa kata sandi?'));
      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();

      expect(find.text('Lupa Kata Sandi'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Email admin'),
        'admin@kostara.id',
      );
      await tester.tap(find.text('Batal'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Lupa Kata Sandi'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
