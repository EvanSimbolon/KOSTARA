import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/auth/view_models/login_view_model.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.isAdmin = false});

  final bool isAdmin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _background = Color(0xFFFFF7D4);
  static const Color _inputFill = Color(0xFFFFFDF9);
  static const Color _inputBorder = Color(0xFFE5D7BF);
  static const Color _primaryInk = Color(0xFF2B1810);
  static const Color _mutedInk = Color(0xFF7D6A58);
  static const Color _brandBrown = Color(0xFF854836);
  static const Color _danger = Color(0xFFC63D2F);

  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final LoginViewModel _viewModel = LoginViewModel();

  bool _obscureSecret = true;
  bool _googleLoading = false;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    _identifierController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    final berhasil = await _viewModel.login(
      identifier: _identifierController.text,
      token: _tokenController.text,
      isAdmin: widget.isAdmin,
    );

    if (!mounted || !berhasil) return;

    Navigator.of(context).pushNamedAndRemoveUntil(
      widget.isAdmin ? AppRoutes.adminDashboard : AppRoutes.dashboard,
      (route) => false,
    );
  }

  Future<void> _masukDenganGoogle() async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    try {
      await const AuthService().loginOwnerDenganGoogle();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_pesanRamah(error))),
      );
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _daftar() async {
    final namaCtrl = TextEditingController();
    final kosCtrl = TextEditingController();
    final emailCtrl = TextEditingController(
      text: _identifierController.text.trim(),
    );
    final sandiCtrl = TextEditingController();
    final konfirmasiCtrl = TextEditingController();
    var memuat = false;
    String? pesanError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Daftar Akun Pemilik'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buat akun pemilik kos baru menggunakan email Anda sendiri.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: namaCtrl,
                  decoration: const InputDecoration(hintText: 'Nama lengkap'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: kosCtrl,
                  decoration: const InputDecoration(hintText: 'Nama kos'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(hintText: 'Email pemilik'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: sandiCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'Kata sandi (min. 6 karakter)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: konfirmasiCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'Konfirmasi kata sandi',
                  ),
                ),
                if (pesanError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    pesanError!,
                    style: const TextStyle(
                      color: _danger,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: memuat ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: memuat
                  ? null
                  : () async {
                      if (namaCtrl.text.trim().isEmpty ||
                          kosCtrl.text.trim().isEmpty ||
                          emailCtrl.text.trim().isEmpty) {
                        setDialogState(
                          () => pesanError = 'Semua kolom wajib diisi.',
                        );
                        return;
                      }
                      if (sandiCtrl.text.length < 6 ||
                          sandiCtrl.text != konfirmasiCtrl.text) {
                        setDialogState(
                          () => pesanError =
                              'Kata sandi minimal 6 karakter dan harus sama.',
                        );
                        return;
                      }

                      setDialogState(() {
                        memuat = true;
                        pesanError = null;
                      });
                      try {
                        final langsungMasuk =
                            await const AuthService().daftarOwner(
                          nama: namaCtrl.text,
                          namaKos: kosCtrl.text,
                          email: emailCtrl.text,
                          password: sandiCtrl.text,
                        );
                        if (!mounted || !ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (langsungMasuk) {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            AppRoutes.adminDashboard,
                            (route) => false,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Pendaftaran berhasil! Periksa email untuk konfirmasi lalu masuk.',
                              ),
                            ),
                          );
                        }
                      } catch (error) {
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          memuat = false;
                          pesanError = _pesanRamah(error);
                        });
                      }
                    },
              child: memuat
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Daftar'),
            ),
          ],
        ),
      ),
    );

    namaCtrl.dispose();
    kosCtrl.dispose();
    emailCtrl.dispose();
    sandiCtrl.dispose();
    konfirmasiCtrl.dispose();
  }

  String _pesanRamah(Object error) {
    final teks = error.toString();
    final pesan = teks.replaceFirst(RegExp(r'^[A-Za-z]+Exception:\s*'), '');
    if (pesan.isEmpty) return 'Terjadi kesalahan. Silakan coba lagi.';
    return pesan[0].toUpperCase() + pesan.substring(1);
  }

  Future<void> _lupaSandi() async {
    final email = TextEditingController(
      text: _identifierController.text.trim(),
    );
    var memuat = false;
    String? pesanError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Lupa Kata Sandi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan email admin. Tautan untuk membuat kata sandi baru '
                'akan dikirim ke email tersebut.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email admin'),
              ),
              if (pesanError != null) ...[
                const SizedBox(height: 12),
                Text(
                  pesanError!,
                  style: const TextStyle(
                    color: _danger,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: memuat ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: memuat
                  ? null
                  : () async {
                      if (email.text.trim().isEmpty) {
                        setDialogState(
                          () => pesanError = 'Email admin wajib diisi',
                        );
                        return;
                      }

                      setDialogState(() {
                        memuat = true;
                        pesanError = null;
                      });
                      try {
                        await const AuthService().kirimEmailResetKataSandi(
                          email.text.trim(),
                        );
                        if (!mounted || !ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Tautan reset dikirim. Periksa kotak masuk email.',
                            ),
                          ),
                        );
                      } catch (error) {
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          memuat = false;
                          pesanError = _pesanRamah(error);
                        });
                      }
                    },
              child: memuat
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Kirim'),
            ),
          ],
        ),
      ),
    );

    email.dispose();
  }

  InputDecoration _buildFieldDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: Color(0xFF9F9182),
      ),
      filled: true,
      fillColor: _inputFill,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _inputBorder, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _inputBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _primaryInk, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.isAdmin;
    final identifierLabel = isAdmin ? 'Email' : 'Email / No. HP';
    final identifierHint = isAdmin
        ? 'nama@email.com'
        : 'Email atau nomor HP terdaftar';
    final secretLabel = isAdmin ? 'Kata Sandi' : 'Token';
    final secretHint = isAdmin ? '••••••••' : 'Masukkan token dari pemilik kos';
    final isBusy = _viewModel.isLoading || _googleLoading;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tombol kembali lingkaran putih bersih (tanpa outline)
              KostaraPressable(
                pressedScale: 0.92,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: isBusy
                          ? null
                          : () => Navigator.of(context).maybePop(),
                      child: const Center(
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 17,
                          color: _primaryInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Center(
                child: Image.asset(
                  'assets/logo_kostara.png',
                  height: 64,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 36),
              // Judul Login rata kiri tegas seperti referensi
              const Text(
                'Login',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: _primaryInk,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isAdmin ? 'Masuk ke akun pemilik kos' : 'Masuk ke akun penghuni',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: _mutedInk,
                ),
              ),
              const SizedBox(height: 26),

              // Field 1: Email / No. HP
              Text(
                identifierLabel,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _primaryInk,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _identifierController,
                enabled: !isBusy,
                keyboardType: isAdmin
                    ? TextInputType.emailAddress
                    : TextInputType.text,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _primaryInk,
                ),
                decoration: _buildFieldDecoration(hintText: identifierHint),
              ),
              const SizedBox(height: 18),

              // Field 2: Kata Sandi / Token
              Text(
                secretLabel,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _primaryInk,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _tokenController,
                enabled: !isBusy,
                obscureText: _obscureSecret,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _masuk(),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _primaryInk,
                ),
                decoration: _buildFieldDecoration(
                  hintText: secretHint,
                  suffixIcon: IconButton(
                    tooltip: _obscureSecret ? 'Tampilkan' : 'Sembunyikan',
                    onPressed: () {
                      setState(() => _obscureSecret = !_obscureSecret);
                    },
                    icon: Icon(
                      _obscureSecret
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: const Color(0xFF9C8D7E),
                    ),
                  ),
                ),
              ),

              if (isAdmin) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isBusy ? null : _lupaSandi,
                    style: TextButton.styleFrom(
                      foregroundColor: _primaryInk,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Lupa kata sandi?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _primaryInk,
                      ),
                    ),
                  ),
                ),
              ],

              if (_viewModel.errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _danger.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _viewModel.errorMessage!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _danger,
                    ),
                  ),
                ),
              ],

              SizedBox(height: isAdmin ? 22 : 28),

              // Tombol Login kapsul penuh seperti referensi
              KostaraPressable(
                enabled: !isBusy,
                pressedScale: 0.98,
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isBusy ? null : _masuk,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryInk,
                      disabledBackgroundColor: _primaryInk.withValues(
                        alpha: 0.55,
                      ),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: _viewModel.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.1,
                            ),
                          ),
                  ),
                ),
              ),

              // Khusus Admin: pemisah "Atau" + tombol Google autentik + tautan daftar
              if (isAdmin) ...[
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: _primaryInk.withValues(alpha: 0.12),
                        thickness: 1,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'Atau',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: _mutedInk,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: _primaryInk.withValues(alpha: 0.12),
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Center(
                  child: KostaraPressable(
                    enabled: !isBusy,
                    pressedScale: 0.94,
                    child: Tooltip(
                      message: 'Masuk / Daftar dengan Google',
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: isBusy ? null : _masukDenganGoogle,
                            child: Center(
                              child: _googleLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _brandBrown,
                                      ),
                                    )
                                  : const _GoogleLogoIcon(size: 24),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Belum punya akun pemilik? ',
                        style: TextStyle(
                          fontSize: 13,
                          color: _mutedInk,
                        ),
                      ),
                      GestureDetector(
                        onTap: isBusy ? null : _daftar,
                        child: const Text(
                          'Daftar',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _brandBrown,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Ikon Google "G" 4-warna autentik berbasis vektor (tanpa aset tambahan).
class _GoogleLogoIcon extends StatelessWidget {
  const _GoogleLogoIcon({this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.20;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    canvas.drawArc(
      rect,
      -math.pi * 0.80,
      math.pi * 0.56,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    // Kuning (kiri)
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.44,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    // Hijau (bawah)
    canvas.drawArc(
      rect,
      math.pi * 0.22,
      math.pi * 0.58,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    // Biru (kanan bawah + palang tengah G)
    final bluePaint = arcPaint(const Color(0xFF4285F4));
    canvas.drawArc(
      rect,
      -math.pi * 0.04,
      math.pi * 0.29,
      false,
      bluePaint,
    );

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final barY = (size.height - stroke) / 2;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.50,
        barY,
        size.width * 0.48,
        stroke,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
