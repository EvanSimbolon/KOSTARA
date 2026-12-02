import 'package:flutter/material.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_notification_settings_sheet.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  static const Color _background = Color(0xFFFFF7D4);
  static const Color _headerBrown = Color(0xFF854836);
  static const Color _primaryText = Color(0xFF4C3D3D);
  static const Color _cardBackground = Color(0xFFFFFCF5);
  static const Color _cardBorder = Color(0xFFDEC8A3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: Container(
            width: 428,
            height: 926,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(color: _background),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: -8,
                  child: Container(
                    width: 428,
                    height: 120,
                    color: _headerBrown,
                  ),
                ),
                Positioned(
                  left: 8,
                  top: 42,
                  child: SizedBox(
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
                ),
                const Positioned(
                  left: 46,
                  top: 49,
                  child: SizedBox(
                    width: 250,
                    height: 31,
                    child: Text(
                      'Pengaturan',
                      style: TextStyle(
                        color: Color(0xFFF7F7F7),
                        fontSize: 20,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 140,
                  child: Container(
                    width: 396,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _cardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSettingItem(
                          context,
                          icon: Icons.notifications_outlined,
                          title: 'Notifikasi',
                          subtitle: 'Atur pemberitahuan aplikasi',
                          onTap: () => showKostaraNotificationSettingsSheet(
                            context: context,
                            isAdmin: true,
                          ),
                        ),
                        const Divider(height: 24, color: _cardBorder),
                        _buildSettingItem(
                          context,
                          icon: Icons.language_outlined,
                          title: 'Bahasa',
                          subtitle: 'Indonesia',
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Bahasa: Indonesia'),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 24, color: _cardBorder),
                        _buildSettingItem(
                          context,
                          icon: Icons.lock_outline,
                          title: 'Keamanan',
                          subtitle: 'Ubah atau reset kata sandi akun',
                          onTap: () => _bukaKeamanan(context),
                        ),
                        const Divider(height: 24, color: _cardBorder),
                        _buildSettingItem(
                          context,
                          icon: Icons.info_outline,
                          title: 'Tentang Aplikasi',
                          subtitle: 'Versi 1.0.0',
                          onTap: () {
                            showAboutDialog(
                              context: context,
                              applicationName: 'Kostara',
                              applicationVersion: '1.0.0',
                              applicationLegalese:
                                  '© 2026 KOSTARA — Aplikasi Manajemen Kos',
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _bukaKeamanan(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.password_outlined),
              title: const Text('Ubah Kata Sandi'),
              onTap: () {
                Navigator.pop(sheetContext);
                _dialogUbahSandi(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Lupa Kata Sandi'),
              subtitle: const Text('Kirim tautan reset ke email admin'),
              onTap: () {
                Navigator.pop(sheetContext);
                _dialogLupaSandi(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _dialogUbahSandi(BuildContext context) {
    return showAdminUbahSandiDialog(context);
  }

  Future<void> _dialogLupaSandi(BuildContext context) {
    return showAdminLupaSandiDialog(context);
  }

  Widget _buildSettingItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8EBD2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 20, color: _primaryText),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _primaryText,
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF8A7C6B),
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20, color: _primaryText),
          ],
        ),
      ),
    );
  }
}

Future<void> showAdminUbahSandiDialog(BuildContext context) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => const _DialogUbahSandi(),
  );
  if (hasil == true && context.mounted) {
    showSnack(context, 'Kata sandi berhasil diubah');
  }
}

Future<void> showAdminLupaSandiDialog(BuildContext context) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (_) => const _DialogLupaSandi(),
  );
  if (hasil == true && context.mounted) {
    showSnack(
      context,
      'Tautan reset dikirim. Periksa kotak masuk email.',
    );
  }
}

class _DialogUbahSandi extends StatefulWidget {
  const _DialogUbahSandi();

  @override
  State<_DialogUbahSandi> createState() => _DialogUbahSandiState();
}

class _DialogUbahSandiState extends State<_DialogUbahSandi> {
  final TextEditingController _lama = TextEditingController();
  final TextEditingController _baru = TextEditingController();
  final TextEditingController _konfirmasi = TextEditingController();
  bool _memuat = false;
  String? _pesanError;

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_baru.text.length < 6 || _baru.text != _konfirmasi.text) {
      setState(
        () => _pesanError = 'Sandi baru min. 6 karakter dan harus sama',
      );
      return;
    }
    if (_lama.text.isEmpty) {
      setState(() => _pesanError = 'Kata sandi lama wajib diisi');
      return;
    }

    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await const AuthService().ubahKataSandi(
        kataSandiLama: _lama.text,
        kataSandiBaru: _baru.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _pesanError = _pesanRamah(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: PengaturanPage._cardBackground,
      title: const Text('Ubah Kata Sandi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _lama,
            obscureText: true,
            decoration: fieldDecoration(hint: 'Kata sandi lama'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _baru,
            obscureText: true,
            decoration: fieldDecoration(hint: 'Kata sandi baru'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _konfirmasi,
            obscureText: true,
            decoration: fieldDecoration(hint: 'Konfirmasi kata sandi baru'),
          ),
          if (_pesanError != null) ...[
            const SizedBox(height: 12),
            Text(
              _pesanError!,
              style: const TextStyle(
                color: Color(0xFFB3261E),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _memuat ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _memuat ? null : _simpan,
          child: _memuat
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

class _DialogLupaSandi extends StatefulWidget {
  const _DialogLupaSandi();

  @override
  State<_DialogLupaSandi> createState() => _DialogLupaSandiState();
}

class _DialogLupaSandiState extends State<_DialogLupaSandi> {
  late final TextEditingController _email;
  bool _memuat = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(
      text: const AuthService().emailSaatIni ?? '',
    );
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (_email.text.trim().isEmpty) {
      setState(() => _pesanError = 'Email admin wajib diisi');
      return;
    }

    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await const AuthService().kirimEmailResetKataSandi(_email.text.trim());
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _pesanError = _pesanRamah(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: PengaturanPage._cardBackground,
      title: const Text('Lupa Kata Sandi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tautan reset akan dikirim ke email admin. Buka tautan '
            'tersebut untuk membuat kata sandi baru.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration(hint: 'Email admin'),
          ),
          if (_pesanError != null) ...[
            const SizedBox(height: 12),
            Text(
              _pesanError!,
              style: const TextStyle(
                color: Color(0xFFB3261E),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _memuat ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _memuat ? null : _kirim,
          child: _memuat
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Kirim'),
        ),
      ],
    );
  }
}

String _pesanRamah(Object error) {
  final teks = error.toString();
  final pesan = teks.replaceFirst(RegExp(r'^[A-Za-z]+Exception:\s*'), '');
  final hurufAwal = pesan.isEmpty ? pesan : pesan[0].toUpperCase();
  final rapi = pesan.isEmpty ? pesan : '$hurufAwal${pesan.substring(1)}';
  return rapi.isEmpty ? 'Terjadi kesalahan. Silakan coba lagi.' : rapi;
}
