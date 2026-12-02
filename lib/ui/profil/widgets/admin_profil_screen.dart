import 'package:flutter/material.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/ui/floating_bottom_nav.dart';
import 'package:belajar_dart/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:belajar_dart/ui/core/ui/kostara_profile_photo_viewer.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';
import 'package:belajar_dart/ui/profil/widgets/admin_pengaturan_screen.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_notification_settings_sheet.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_profile_sections.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final ProfilViewModel _viewModel = ProfilViewModel();
  bool _notifAktif = true;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onChanged);
    _viewModel.load();
    _muatStatusNotifikasi();
  }

  Future<void> _muatStatusNotifikasi() async {
    final prefs = await NotificationService().getPreferences();
    if (!mounted) return;
    setState(() => _notifAktif = prefs.aktif);
  }

  Future<void> _bukaPengaturanNotifikasi() async {
    final updated = await showKostaraNotificationSettingsSheet(
      context: context,
      isAdmin: true,
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() => _notifAktif = updated.aktif);
    } else {
      await _muatStatusNotifikasi();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onChanged);
    _viewModel.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;
      case 1:
        Navigator.of(context).pushReplacementNamed(AppRoutes.dataKamar);
        break;
      case 2:
        Navigator.of(context).pushReplacementNamed(AppRoutes.dataPembayaran);
        break;
      case 3:
        Navigator.of(context).pushReplacementNamed(AppRoutes.maintenance);
        break;
      case 4:
        break;
    }
  }

  Future<void> _bukaUbahProfil() async {
    await Navigator.of(context).pushNamed(AppRoutes.ubahProfil);
    if (mounted) _viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final profil = _viewModel.profil;
    final fotoUrl = profil.fotoUrl?.trim();
    final alamat = (profil.alamat == null || profil.alamat!.trim().isEmpty)
        ? '-'
        : profil.alamat!.trim();
    final telp = profil.telp.trim().isEmpty ? '-' : profil.telp.trim();

    return Scaffold(
      backgroundColor: KostaraProfileColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const KostaraProfileHeader(title: 'Profil'),
            Expanded(
              child: RefreshIndicator(
                color: KostaraProfileColors.brandBrown,
                onRefresh: _viewModel.load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KostaraProfileIdentityCard(
                        name: profil.nama,
                        email: profil.email,
                        roleBadge: 'Admin · Pemilik',
                        fotoUrl: fotoUrl,
                        heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                            ? 'profil_admin_avatar'
                            : null,
                        errorMessage: _viewModel.errorMessage,
                        onPhotoTap: () => showKostaraProfilePhotoZoom(
                          context: context,
                          imageUrl: fotoUrl,
                          displayName: profil.nama.isEmpty
                              ? 'Foto Profil'
                              : profil.nama,
                          heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                              ? 'profil_admin_avatar'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 20),
                      KostaraProfileSection(
                        title: 'Akun',
                        items: [
                          KostaraProfileRowItem(
                            icon: Icons.account_circle_outlined,
                            label: 'Kelola Profil',
                            onTap: _bukaUbahProfil,
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.lock_outline_rounded,
                            label: 'Ubah Kata Sandi',
                            onTap: () => showAdminUbahSandiDialog(context),
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.mark_email_read_outlined,
                            label: 'Lupa Kata Sandi',
                            onTap: () => showAdminLupaSandiDialog(context),
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.notifications_outlined,
                            label: 'Notifikasi',
                            trailingValue: _notifAktif ? 'Aktif' : 'Nonaktif',
                            onTap: _bukaPengaturanNotifikasi,
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.phone_outlined,
                            label: 'No. Telepon',
                            trailingValue: telp,
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.location_on_outlined,
                            label: 'Alamat',
                            trailingValue: alamat,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      KostaraProfileSection(
                        title: 'Preferensi',
                        items: [
                          KostaraProfileRowItem(
                            icon: Icons.translate_rounded,
                            label: 'Bahasa',
                            trailingValue: 'Indonesia',
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Bahasa aplikasi: Indonesia'),
                                ),
                              );
                            },
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.info_outline_rounded,
                            label: 'Tentang Aplikasi',
                            trailingValue: 'v1.0.0',
                            onTap: () {
                              showAboutDialog(
                                context: context,
                                applicationName: 'KOSTARA',
                                applicationVersion: '1.0.0',
                                applicationLegalese:
                                    'Aplikasi manajemen kos untuk pemilik dan penghuni.',
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      KostaraProfileSection(
                        items: [
                          KostaraProfileRowItem(
                            icon: Icons.logout_rounded,
                            label: 'Keluar dari Akun',
                            isDestructive: true,
                            onTap: () => _konfirmasiKeluar(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FloatingBottomNav(
        selectedIndex: 4,
        items: const [
          FloatingNavItem(icon: Icons.home_rounded, label: 'Beranda'),
          FloatingNavItem(icon: Icons.bed_rounded, label: 'Kamar'),
          FloatingNavItem(icon: Icons.credit_card_rounded, label: 'Pembayaran'),
          FloatingNavItem(icon: Icons.handyman_rounded, label: 'Maintenance'),
          FloatingNavItem(icon: Icons.person_rounded, label: 'Profil'),
        ],
        onTap: _onNavTap,
      ),
    );
  }

  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final yakin = await showKostaraConfirmDialog(
      context: context,
      title: 'Keluar dari Akun?',
      message:
          'Anda perlu masuk kembali untuk mengakses data kos dan menerima notifikasi.',
      confirmLabel: 'Keluar',
      cancelLabel: 'Batal',
      tone: KostaraDialogTone.destructive,
      icon: Icons.logout_rounded,
    );
    if (yakin != true || !mounted) return;

    final navigator = Navigator.of(this.context);
    try {
      await const AuthService().logout();
    } catch (_) {}
    if (!mounted) return;
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.landing,
      (route) => false,
    );
  }
}
