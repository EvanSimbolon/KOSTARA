import 'package:flutter/material.dart';

import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/admin_dashboard/widgets/dashboard_admin_screen.dart';
import 'package:kostara/ui/auth/widgets/landing_screen.dart';
import 'package:kostara/ui/auth/widgets/login_screen.dart';
import 'package:kostara/ui/auth/widgets/reset_password_screen.dart';
import 'package:kostara/ui/dashboard/widgets/dashboard_screen.dart';
import 'package:kostara/ui/fasilitas_kamar/fasilitas_kamar_screen.dart';
import 'package:kostara/ui/kalender/widgets/kalender_screen.dart';
import 'package:kostara/ui/kamar/widgets/kamar_screen.dart';
import 'package:kostara/ui/keluhan/widgets/admin_keluhan_screen.dart';
import 'package:kostara/ui/keluhan/widgets/ajukan_keluhan_screen.dart';
import 'package:kostara/ui/maintenance/maintenance_screen.dart';
import 'package:kostara/ui/pembayaran/widgets/bukti_pembayaran_screen.dart';
import 'package:kostara/ui/pembayaran/widgets/pembayaran_screen.dart';
import 'package:kostara/ui/pembayaran/widgets/riwayat_pembayaran_screen.dart';
import 'package:kostara/ui/pembayaran/widgets/verif_pembayaran_screen.dart';
import 'package:kostara/ui/penghuni/widgets/form_penghuni_screen.dart';
import 'package:kostara/ui/penghuni/widgets/penghuni_screen.dart';
import 'package:kostara/ui/profil/widgets/admin_pengaturan_screen.dart';
import 'package:kostara/ui/profil/widgets/admin_profil_screen.dart';
import 'package:kostara/ui/profil/widgets/admin_ubah_profil_screen.dart';
import 'package:kostara/ui/profil/widgets/pengaturan_screen.dart';
import 'package:kostara/ui/profil/widgets/profil_screen.dart';
import 'package:kostara/ui/profil/widgets/ubah_profil_screen.dart';

class AppRouter {
  static const Color _background = Color(0xFFFFF7D4);

  static Widget _shell(Widget child) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(child: child),
    );
  }

  static Map<String, WidgetBuilder> get routes => {
    // ---------- Auth ----------
    AppRoutes.landing: (context) => const LandingScreen(),
    AppRoutes.login: (context) => const LoginScreen(),
    AppRoutes.resetPassword: (context) => const ResetPasswordScreen(),

    // ---------- Penghuni ----------
    AppRoutes.dashboard: (context) => const DashboardPage(),
    AppRoutes.kalender: (context) => const KalenderScreen(),
    AppRoutes.tenantKeluhan: (context) => _shell(
      AjukanKeluhanScreen(onBack: () => Navigator.of(context).maybePop()),
    ),
    AppRoutes.tenantRiwayat: (context) => _shell(
      RiwayatPembayaranScreen(onBack: () => Navigator.of(context).maybePop()),
    ),
    AppRoutes.tenantBuktiPembayaran: (context) => _shell(
      BuktiPembayaranScreen(onBack: () => Navigator.of(context).maybePop()),
    ),
    AppRoutes.tenantProfil: (context) => _shell(
      ProfilScreen(
        onBack: () => Navigator.of(context).maybePop(),
        onUbahProfil: () =>
            Navigator.of(context).pushNamed(AppRoutes.tenantUbahProfil),
        onPengaturan: () =>
            Navigator.of(context).pushNamed(AppRoutes.tenantPengaturan),
      ),
    ),
    AppRoutes.tenantUbahProfil: (context) => _shell(
      UbahProfilScreen(
        onBack: () => Navigator.of(context).maybePop(),
        onSaved: () => Navigator.of(context).maybePop(),
      ),
    ),
    AppRoutes.tenantPengaturan: (context) => _shell(
      PengaturanScreen(onBack: () => Navigator.of(context).maybePop()),
    ),

    // ---------- Admin ----------
    AppRoutes.adminDashboard: (context) => const DashboardAdminScreen(),
    AppRoutes.dataKamar: (context) => const DataKamarPage(),
    AppRoutes.dataFasilitasKamar: (context) => const FasilitasKamarPage(),
    AppRoutes.dataPembayaran: (context) => const DataPembayaranPage(),
    AppRoutes.verifPembayaran: (context) => const verif_pembayaran(),
    AppRoutes.dataPenghuni: (context) => const data_penghuni(),
    AppRoutes.formPenghuni: (context) => const FormPenghuniScreen(),
    AppRoutes.maintenance: (context) => const MaintenancePage(),
    AppRoutes.adminKeluhan: (context) => const AdminKeluhanScreen(),

    // ---------- Profil admin ----------
    AppRoutes.profil: (context) => const ProfilPage(),
    AppRoutes.ubahProfil: (context) => const UbahProfilPage(),
    AppRoutes.pengaturan: (context) => const PengaturanPage(),
  };
}
