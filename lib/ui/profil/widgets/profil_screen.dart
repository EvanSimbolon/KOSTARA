import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:belajar_dart/ui/core/ui/kostara_profile_photo_viewer.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_language_sheet.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_profile_sections.dart';

class ProfilScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onUbahProfil;
  final VoidCallback onPengaturan;

  const ProfilScreen({
    super.key,
    required this.onBack,
    required this.onUbahProfil,
    required this.onPengaturan,
  });

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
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

  Future<void> konfirmasiKeluar(BuildContext context) async {
    final tr = _locale.tr;
    final yakin = await showKostaraConfirmDialog(
      context: context,
      title: tr('Keluar dari Akun?', 'Sign Out?'),
      message: tr(
        'Anda perlu masuk kembali untuk melihat tagihan dan jadwal kos Anda.',
        'You will need to sign in again to view your bills and schedule.',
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

  @override
  Widget build(BuildContext context) {
    final tr = _locale.tr;
    final profil = _viewModel.profil;
    final fotoUrl = profil.fotoUrl?.trim();
    final telp = profil.telp.trim().isEmpty ? '-' : profil.telp.trim();
    final kamar = profil.kamar.trim().isEmpty ? '-' : profil.kamar.trim();
    final roleBadge = kamar != '-'
        ? tr('Penghuni · Kamar $kamar', 'Tenant · Room $kamar')
        : tr('Penghuni', 'Tenant');

    return Column(
      children: [
        KostaraProfileHeader(
          title: tr('Profil', 'Profile'),
          onBack: widget.onBack,
        ),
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
                    roleBadge: roleBadge,
                    fotoUrl: fotoUrl,
                    heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                        ? 'profil_penghuni_avatar'
                        : null,
                    errorMessage: _viewModel.errorMessage,
                    onPhotoTap: () => showKostaraProfilePhotoZoom(
                      context: context,
                      imageUrl: fotoUrl,
                      displayName: profil.nama.isEmpty
                          ? tr('Foto Profil', 'Profile Photo')
                          : profil.nama,
                      heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                          ? 'profil_penghuni_avatar'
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
                        onTap: widget.onUbahProfil,
                      ),
                      KostaraProfileRowItem(
                        icon: Icons.notifications_outlined,
                        label: tr('Pengaturan Notifikasi', 'Notifications'),
                        trailingValue: _notifAktif
                            ? tr('Aktif', 'Active')
                            : tr('Nonaktif', 'Off'),
                        onTap: widget.onPengaturan,
                      ),
                      KostaraProfileRowItem(
                        icon: Icons.phone_outlined,
                        label: tr('No. Telepon', 'Phone Number'),
                        trailingValue: telp,
                      ),
                      KostaraProfileRowItem(
                        icon: Icons.meeting_room_outlined,
                        label: tr('Nomor Kamar', 'Room Number'),
                        trailingValue: kamar,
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
                        onTap: () => konfirmasiKeluar(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
