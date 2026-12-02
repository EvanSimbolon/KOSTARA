import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/ui/floating_bottom_nav.dart';
import 'package:belajar_dart/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:belajar_dart/ui/core/ui/kostara_profile_photo_viewer.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';
import 'package:belajar_dart/ui/profil/widgets/admin_pengaturan_screen.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_language_sheet.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_notification_settings_sheet.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_profile_sections.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final ProfilViewModel _viewModel = ProfilViewModel();
  final KostaraLocaleService _locale = KostaraLocaleService.instance;
  final NotificationService _notificationService = NotificationService();
  bool _notifAktif = true;

  @override
  void initState() {
    super.initState();
    _notifAktif = _notificationService.currentPreferences.aktif;
    _viewModel.addListener(_onChanged);
    _locale.addListener(_onChanged);
    _notificationService.preferencesListenable.addListener(_onNotifPrefsChanged);
    _viewModel.load();
    _muatStatusNotifikasi();
  }

  Future<void> _muatStatusNotifikasi() async {
    final prefs = await _notificationService.getPreferences();
    if (!mounted) return;
    setState(() => _notifAktif = prefs.aktif);
  }

  void _onNotifPrefsChanged() {
    if (!mounted) return;
    setState(() {
      _notifAktif = _notificationService.preferencesListenable.value.aktif;
    });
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
    _locale.removeListener(_onChanged);
    _notificationService.preferencesListenable.removeListener(
      _onNotifPrefsChanged,
    );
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
    final tr = _locale.tr;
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
            KostaraProfileHeader(title: tr('Profil', 'Profile')),
            Expanded(
              child: RefreshIndicator(
                color: KostaraProfileColors.brandBrown,
                onRefresh: () async {
                  await _viewModel.load();
                  await _muatStatusNotifikasi();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KostaraProfileIdentityCard(
                        name: profil.nama,
                        email: profil.email,
                        roleBadge: tr('Admin · Pemilik', 'Admin · Owner'),
                        fotoUrl: fotoUrl,
                        heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                            ? 'profil_admin_avatar'
                            : null,
                        errorMessage: _viewModel.errorMessage,
                        onPhotoTap: () => showKostaraProfilePhotoZoom(
                          context: context,
                          imageUrl: fotoUrl,
                          displayName: profil.nama.isEmpty
                              ? tr('Foto Profil', 'Profile Photo')
                              : profil.nama,
                          heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                              ? 'profil_admin_avatar'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 20),
                      KostaraProfileSection(
                        title: tr('Akun', 'Account'),
                        items: [
                          KostaraProfileRowItem(
                            icon: Icons.account_circle_outlined,
                            label: tr('Kelola Profil', 'Manage Profile'),
                            onTap: _bukaUbahProfil,
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.lock_outline_rounded,
                            label: tr('Ubah Kata Sandi', 'Change Password'),
                            onTap: () => showAdminUbahSandiDialog(context),
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.mark_email_read_outlined,
                            label: tr('Lupa Kata Sandi', 'Forgot Password'),
                            onTap: () => showAdminLupaSandiDialog(context),
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.notifications_outlined,
                            label: tr('Notifikasi', 'Notifications'),
                            trailingValue: _notifAktif
                                ? tr('Aktif', 'Active')
                                : tr('Nonaktif', 'Off'),
                            onTap: _bukaPengaturanNotifikasi,
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.phone_outlined,
                            label: tr('No. Telepon', 'Phone Number'),
                            trailingValue: telp,
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.location_on_outlined,
                            label: tr('Alamat', 'Address'),
                            trailingValue: alamat,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      KostaraProfileSection(
                        title: tr('Preferensi', 'Preferences'),
                        items: [
                          KostaraProfileRowItem(
                            icon: Icons.translate_rounded,
                            label: tr('Bahasa', 'Language'),
                            trailingValue: _locale.displayLabel,
                            onTap: () => showKostaraLanguagePickerSheet(context),
                          ),
                          KostaraProfileRowItem(
                            icon: Icons.info_outline_rounded,
                            label: tr('Tentang Aplikasi', 'About App'),
                            trailingValue: 'v1.0.0',
                            onTap: () {
                              showAboutDialog(
                                context: context,
                                applicationName: 'KOSTARA',
                                applicationVersion: '1.0.0',
                                applicationLegalese: tr(
                                  'Aplikasi manajemen kos untuk pemilik dan penghuni.',
                                  'Boarding house management app for owners and tenants.',
                                ),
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
                            label: tr('Keluar dari Akun', 'Sign Out'),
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
        items: [
          FloatingNavItem(
            icon: Icons.home_rounded,
            label: tr('Beranda', 'Home'),
          ),
          FloatingNavItem(
            icon: Icons.bed_rounded,
            label: tr('Kamar', 'Rooms'),
          ),
          FloatingNavItem(
            icon: Icons.credit_card_rounded,
            label: tr('Pembayaran', 'Payments'),
          ),
          const FloatingNavItem(
            icon: Icons.handyman_rounded,
            label: 'Maintenance',
          ),
          FloatingNavItem(
            icon: Icons.person_rounded,
            label: tr('Profil', 'Profile'),
          ),
        ],
        onTap: _onNavTap,
      ),
    );
  }

  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final tr = _locale.tr;
    final yakin = await showKostaraConfirmDialog(
      context: context,
      title: tr('Keluar dari Akun?', 'Sign Out?'),
      message: tr(
        'Anda perlu masuk kembali untuk mengakses data kos dan menerima notifikasi.',
        'You will need to sign in again to access boarding house data and alerts.',
      ),
      confirmLabel: tr('Keluar', 'Sign Out'),
      cancelLabel: tr('Batal', 'Cancel'),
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
