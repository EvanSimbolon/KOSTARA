import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:belajar_dart/config/app.dart';
import 'package:belajar_dart/domain/models/riwayat_pembayaran.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/ui/floating_bottom_nav.dart';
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
}
