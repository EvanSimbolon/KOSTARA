import 'package:flutter/material.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:belajar_dart/ui/core/ui/kostara_profile_photo_viewer.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';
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

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
    _viewModel.load();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> konfirmasiKeluar(BuildContext context) async {
    final yakin = await showKostaraConfirmDialog(
      context: context,
      title: 'Keluar dari Akun?',
      message:
          'Anda perlu masuk kembali untuk melihat tagihan dan jadwal kos Anda.',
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

  @override
  Widget build(BuildContext context) {
    final profil = _viewModel.profil;
    final fotoUrl = profil.fotoUrl?.trim();
    final telp = profil.telp.trim().isEmpty ? '-' : profil.telp.trim();
    final kamar = profil.kamar.trim().isEmpty ? '-' : profil.kamar.trim();
    final roleBadge = kamar != '-' ? 'Penghuni · Kamar $kamar' : 'Penghuni';

    return Column(
      children: [
        KostaraProfileHeader(
          title: 'Profil',
          onBack: widget.onBack,
        ),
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
                          ? 'Foto Profil'
                          : profil.nama,
                      heroTag: (fotoUrl != null && fotoUrl.isNotEmpty)
                          ? 'profil_penghuni_avatar'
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
                        onTap: widget.onUbahProfil,
                      ),
                      KostaraProfileRowItem(
                        icon: Icons.lock_outline_rounded,
                        label: 'Pengaturan & Keamanan',
                        onTap: widget.onPengaturan,
                      ),
                      KostaraProfileRowItem(
                        icon: Icons.phone_outlined,
                        label: 'No. Telepon',
                        trailingValue: telp,
                      ),
                      KostaraProfileRowItem(
                        icon: Icons.meeting_room_outlined,
                        label: 'Nomor Kamar',
                        trailingValue: kamar,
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
