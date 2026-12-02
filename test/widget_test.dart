import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:belajar_dart/config/app.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/domain/models/riwayat_pembayaran.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/ui/floating_bottom_nav.dart';
import 'package:belajar_dart/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:belajar_dart/ui/core/ui/kostara_profile_photo_viewer.dart';
import 'package:belajar_dart/ui/kalender/widgets/kalender_screen.dart';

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
}
