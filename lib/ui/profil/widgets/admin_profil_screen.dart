import 'package:flutter/material.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/themes/app_colors.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:belajar_dart/ui/core/ui/floating_bottom_nav.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  static const Color _background = Color(0xFFFFF7D4);
  static const Color _headerBrown = Color(0xFF854836);
  static const Color _primaryText = Color(0xFF4C3D3D);
  static const Color _accentText = Color(0xFFC07F00);
  static const Color _cardBackground = Color(0xFFFFFCF5);
  static const Color _cardBorder = Color(0xFFDEC8A3);
  static const Color _avatarBackground = Color(0xFFF3E4D2);

  final ProfilViewModel _viewModel = ProfilViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onChanged);
    _viewModel.load();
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

  @override
  Widget build(BuildContext context) {
    final profil = _viewModel.profil;
    final topPadding = MediaQuery.of(context).padding.top;
    final fotoUrl = profil.fotoUrl?.trim();
    final alamat = (profil.alamat == null || profil.alamat!.trim().isEmpty)
        ? '-'
        : profil.alamat!.trim();

    return Scaffold(
      backgroundColor: _background,
      body: SingleChildScrollView(
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              height: topPadding + 170,
              color: _headerBrown,
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 38,
                          height: 38,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            splashRadius: 20,
                            icon: const Icon(
                              Icons.chevron_left,
                              size: 30,
                              color: Color(0xFFF7F7F7),
                            ),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Profil',
                          style: TextStyle(
                            color: Color(0xFFF7F7F7),
                            fontSize: 20,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 56),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 48, 20, 14),
                          decoration: BoxDecoration(
                            color: _cardBackground,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _cardBorder),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                profil.nama,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _primaryText,
                                  fontSize: 17,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Admin',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _accentText,
                                  fontSize: 12,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Divider(color: _cardBorder, height: 1),
                              const SizedBox(height: 12),
                              _buildInfoRow(
                                icon: Icons.email_outlined,
                                label: 'Email',
                                value: profil.email,
                              ),
                              _buildInfoRow(
                                icon: Icons.phone_outlined,
                                label: 'No. Telepon',
                                value: profil.telp,
                              ),
                              _buildInfoRow(
                                icon: Icons.location_on_outlined,
                                label: 'Alamat',
                                value: alamat,
                              ),
                              if (_viewModel.errorMessage != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    _viewModel.errorMessage!,
                                    style: const TextStyle(
                                      color: redLogout,
                                      fontSize: 11,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                              const Divider(color: _cardBorder, height: 1),
                              const SizedBox(height: 4),
                              _buildMenuRow(
                                icon: Icons.person_outline,
                                label: 'Ubah Profil',
                                onTap: () async {
                                  await Navigator.of(
                                    context,
                                  ).pushNamed(AppRoutes.ubahProfil);
                                  if (mounted) _viewModel.load();
                                },
                              ),
                              _buildMenuRow(
                                icon: Icons.settings_outlined,
                                label: 'Pengaturan',
                                onTap: () => Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.pengaturan),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: -38,
                          child: Container(
                            width: 76,
                            height: 76,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _avatarBackground,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _accentText,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: (fotoUrl == null || fotoUrl.isEmpty)
                                  ? const Icon(
                                      Icons.person,
                                      size: 40,
                                      color: _accentText,
                                    )
                                  : Image.network(
                                      fotoUrl,
                                      width: 76,
                                      height: 76,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.person,
                                        size: 40,
                                        color: _accentText,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: LogoutButton(
                      onPressed: () => _konfirmasiKeluar(context),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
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

  void _konfirmasiKeluar(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: redLogout),
            onPressed: () async {
              final navigator = Navigator.of(context);
              Navigator.pop(dialogContext);
              try {
                await const AuthService().logout();
              } catch (_) {}
              if (!mounted) return;
              navigator.pushNamedAndRemoveUntil(
                AppRoutes.landing,
                (route) => false,
              );
            },
            child: const Text(
              'Keluar',
              style: TextStyle(
                color: redLogout,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: _primaryText),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: _primaryText,
                fontSize: 13,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _primaryText,
                fontSize: 13,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: _primaryText),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _primaryText,
                  fontSize: 13,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, size: 22, color: _primaryText),
          ],
        ),
      ),
    );
  }
}
