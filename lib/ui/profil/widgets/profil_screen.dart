import 'package:flutter/material.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/themes/app_colors.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';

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
            width: 102,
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
    required VoidCallback onTap,
  }) {
    return KostaraPressable(
      pressedScale: 0.98,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0D4),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: _headerBrown),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 13.5,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: _primaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void konfirmasiKeluar(BuildContext context) {
    showDialog(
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
              navigator.pop();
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

  @override
  Widget build(BuildContext context) {
    final profil = _viewModel.profil;
    final fotoUrl = profil.fotoUrl?.trim();

    return SingleChildScrollView(
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            height: 172,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFDF871F), _headerBrown],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
              boxShadow: [
                BoxShadow(
                  color: _headerBrown.withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: PageHeader(
                  'Profil',
                  onBack: widget.onBack,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 52),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                      decoration: BoxDecoration(
                        color: _cardBackground,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _cardBorder, width: 1.1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 12,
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
                              fontSize: 18,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF0D4),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _accentText.withValues(alpha: 0.3),
                                ),
                              ),
                              child: const Text(
                                'Penghuni',
                                style: TextStyle(
                                  color: _accentText,
                                  fontSize: 11.5,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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
                            icon: Icons.meeting_room_outlined,
                            label: 'Nomor Kamar',
                            value: profil.kamar,
                          ),
                          if (_viewModel.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _viewModel.errorMessage!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: redLogout,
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
                            onTap: widget.onUbahProfil,
                          ),
                          _buildMenuRow(
                            icon: Icons.settings_outlined,
                            label: 'Pengaturan',
                            onTap: widget.onPengaturan,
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
                child: KostaraPressable(
                  pressedScale: 0.97,
                  child: LogoutButton(
                    onPressed: () => konfirmasiKeluar(context),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ],
      ),
    );
  }
}
