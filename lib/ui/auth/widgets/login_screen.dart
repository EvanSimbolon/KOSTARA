import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/auth_service.dart';
import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/auth/view_models/login_view_model.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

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
    final langsungMasuk = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogDaftarOwner(
        initialEmail: _identifierController.text.trim(),
      ),
    );
    if (!mounted || langsungMasuk == null) return;

    if (langsungMasuk) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.adminDashboard,
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Pendaftaran berhasil! Periksa email untuk konfirmasi lalu masuk.',
              'Registration successful! Check your email to confirm, then sign in.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _lupaSandi() async {
    final terkirim = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogLupaSandi(
        initialEmail: _identifierController.text.trim(),
      ),
    );
    if (!mounted || terkirim != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          kostaraTr(
            'Tautan reset dikirim. Periksa kotak masuk email.',
            'Reset link sent. Check your email inbox.',
          ),
        ),
      ),
    );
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
    final identifierLabel = isAdmin
        ? context.tr('Email', 'Email')
        : context.tr('Email / No. HP', 'Email / Phone No.');
    final identifierHint = isAdmin
        ? context.tr('nama@email.com', 'name@email.com')
        : context.tr(
            'Email atau nomor HP terdaftar',
            'Registered email or phone number',
          );
    final secretLabel = isAdmin
        ? context.tr('Kata Sandi', 'Password')
        : context.tr('Token', 'Token');
    final secretHint = isAdmin
        ? '••••••••'
        : context.tr(
            'Masukkan token dari pemilik kos',
            'Enter token from boarding house owner',
          );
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
              Text(
                context.tr('Login', 'Login'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: _primaryInk,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isAdmin
                    ? context.tr(
                        'Masuk ke akun pemilik kos',
                        'Sign in to owner account',
                      )
                    : context.tr(
                        'Masuk ke akun penghuni',
                        'Sign in to tenant account',
                      ),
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
                    tooltip: _obscureSecret
                        ? context.tr('Tampilkan', 'Show')
                        : context.tr('Sembunyikan', 'Hide'),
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
                    child: Text(
                      context.tr('Lupa kata sandi?', 'Forgot password?'),
                      style: const TextStyle(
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
                        : Text(
                            context.tr('Login', 'Login'),
                            style: const TextStyle(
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        context.tr('Atau', 'Or'),
                        style: const TextStyle(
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
                      message: context.tr(
                        'Masuk / Daftar dengan Google',
                        'Sign in / Sign up with Google',
                      ),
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
                      Text(
                        context.tr(
                          'Belum punya akun pemilik? ',
                          "Don't have an owner account? ",
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          color: _mutedInk,
                        ),
                      ),
                      GestureDetector(
                        onTap: isBusy ? null : _daftar,
                        child: Text(
                          context.tr('Daftar', 'Sign Up'),
                          style: const TextStyle(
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

String _pesanRamah(Object error) {
  final teks = error.toString();
  final pesan = teks.replaceFirst(RegExp(r'^[A-Za-z]+Exception:\s*'), '');
  if (pesan.isEmpty) {
    return kostaraTr(
      'Terjadi kesalahan. Silakan coba lagi.',
      'An error occurred. Please try again.',
    );
  }
  return pesan[0].toUpperCase() + pesan.substring(1);
}

class _DialogDaftarOwner extends StatefulWidget {
  const _DialogDaftarOwner({required this.initialEmail});

  final String initialEmail;

  @override
  State<_DialogDaftarOwner> createState() => _DialogDaftarOwnerState();
}

class _DialogDaftarOwnerState extends State<_DialogDaftarOwner> {
  static const Color _danger = Color(0xFFC63D2F);

  late final TextEditingController _namaCtrl;
  late final TextEditingController _kosCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _sandiCtrl;
  late final TextEditingController _konfirmasiCtrl;

  bool _memuat = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController();
    _kosCtrl = TextEditingController();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
    _sandiCtrl = TextEditingController();
    _konfirmasiCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _kosCtrl.dispose();
    _emailCtrl.dispose();
    _sandiCtrl.dispose();
    _konfirmasiCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_namaCtrl.text.trim().isEmpty ||
        _kosCtrl.text.trim().isEmpty ||
        _emailCtrl.text.trim().isEmpty) {
      setState(
        () => _pesanError = kostaraTr(
          'Semua kolom wajib diisi.',
          'All fields are required.',
        ),
      );
      return;
    }
    if (_sandiCtrl.text.length < 6 ||
        _sandiCtrl.text != _konfirmasiCtrl.text) {
      setState(
        () => _pesanError = kostaraTr(
          'Kata sandi minimal 6 karakter dan harus sama.',
          'Password must be at least 6 characters and match.',
        ),
      );
      return;
    }

    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      final langsungMasuk = await const AuthService().daftarOwner(
        nama: _namaCtrl.text,
        namaKos: _kosCtrl.text,
        email: _emailCtrl.text,
        password: _sandiCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(langsungMasuk);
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
      title: Text(context.tr('Daftar Akun Pemilik', 'Register Owner Account')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(
                'Buat akun pemilik kos baru menggunakan email Anda sendiri.',
                'Create a new boarding house owner account using your own email.',
              ),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _namaCtrl,
              decoration: InputDecoration(
                hintText: context.tr('Nama lengkap', 'Full name'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _kosCtrl,
              decoration: InputDecoration(
                hintText: context.tr('Nama kos', 'Boarding house name'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: context.tr('Email pemilik', 'Owner email'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _sandiCtrl,
              obscureText: true,
              decoration: InputDecoration(
                hintText: context.tr(
                  'Kata sandi (min. 6 karakter)',
                  'Password (min. 6 characters)',
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _konfirmasiCtrl,
              obscureText: true,
              decoration: InputDecoration(
                hintText: context.tr(
                  'Konfirmasi kata sandi',
                  'Confirm password',
                ),
              ),
            ),
            if (_pesanError != null) ...[
              const SizedBox(height: 10),
              Text(
                _pesanError!,
                style: const TextStyle(color: _danger, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _memuat ? null : () => Navigator.of(context).pop(),
          child: Text(context.tr('Batal', 'Cancel')),
        ),
        ElevatedButton(
          onPressed: _memuat ? null : _submit,
          child: _memuat
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(context.tr('Daftar', 'Sign Up')),
        ),
      ],
    );
  }
}

class _DialogLupaSandi extends StatefulWidget {
  const _DialogLupaSandi({required this.initialEmail});

  final String initialEmail;

  @override
  State<_DialogLupaSandi> createState() => _DialogLupaSandiState();
}

class _DialogLupaSandiState extends State<_DialogLupaSandi> {
  static const Color _danger = Color(0xFFC63D2F);

  late final TextEditingController _emailCtrl;
  bool _memuat = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailCtrl.text.trim().isEmpty) {
      setState(
        () => _pesanError = kostaraTr(
          'Email admin wajib diisi',
          'Admin email is required',
        ),
      );
      return;
    }

    setState(() {
      _memuat = true;
      _pesanError = null;
    });
    try {
      await const AuthService().kirimEmailResetKataSandi(
        _emailCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
      title: Text(context.tr('Lupa Kata Sandi', 'Forgot Password')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'Masukkan email admin. Tautan untuk membuat kata sandi baru '
              'akan dikirim ke email tersebut.',
              'Enter the admin email. A link to create a new password '
              'will be sent to that email.',
            ),
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: context.tr('Email admin', 'Admin email'),
            ),
          ),
          if (_pesanError != null) ...[
            const SizedBox(height: 12),
            Text(
              _pesanError!,
              style: const TextStyle(color: _danger, fontSize: 12),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _memuat ? null : () => Navigator.of(context).pop(),
          child: Text(context.tr('Batal', 'Cancel')),
        ),
        ElevatedButton(
          onPressed: _memuat ? null : _submit,
          child: _memuat
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(context.tr('Kirim', 'Send')),
        ),
      ],
    );
  }
}
