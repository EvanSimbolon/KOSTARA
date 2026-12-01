import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:belajar_dart/config/app.dart';
import 'package:belajar_dart/domain/models/riwayat_pembayaran.dart';
import 'package:belajar_dart/routing/app_routes.dart';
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
}
