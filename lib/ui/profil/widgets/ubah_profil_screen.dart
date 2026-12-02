import 'dart:io';

import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/services/image_picker_service.dart';
import 'package:belajar_dart/data/services/token_session_service.dart';
import 'package:belajar_dart/ui/core/themes/app_colors.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:belajar_dart/ui/profil/view_models/profil_view_model.dart';

// ---------- HALAMAN: UBAH PROFIL PENGHUNI ----------
class UbahProfilScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onSaved;
  const UbahProfilScreen({
    super.key,
    required this.onBack,
    required this.onSaved,
  });

  @override
  State<UbahProfilScreen> createState() => _UbahProfilScreenState();
}

class _UbahProfilScreenState extends State<UbahProfilScreen> {
  final ProfilViewModel _viewModel = ProfilViewModel();
  final ImagePickerService _imagePicker = ImagePickerService();
  final KostaraLocaleService _locale = KostaraLocaleService.instance;

  late final TextEditingController namaCtrl;
  late final TextEditingController emailCtrl;
  late final TextEditingController telpCtrl;
  late final TextEditingController kamarCtrl;
  late final TextEditingController tokenCtrl;

  File? foto;
  String? fotoUrl;
  bool loading = false;
  bool _obscureToken = true;
  bool _hasStoredToken = false;

  @override
  void initState() {
    super.initState();
    final profil = _viewModel.profil;
    namaCtrl = TextEditingController(text: profil.nama);
    emailCtrl = TextEditingController(text: profil.email);
    telpCtrl = TextEditingController(text: profil.telp);
    kamarCtrl = TextEditingController(text: profil.kamar);
    tokenCtrl = TextEditingController(
      text: _locale.tr('Memuat...', 'Loading...'),
    );
    _locale.addListener(_onLocaleChanged);
    _muatProfil();
  }

  void _onLocaleChanged() {
    if (!mounted) return;
    setState(() {
      if (!_hasStoredToken) {
        tokenCtrl.text = _locale.tr('Belum tersimpan', 'Not saved yet');
      }
    });
  }

  Future<void> _muatProfil() async {
    await _viewModel.load();
    String? storedToken;
    try {
      storedToken = await TokenSessionService().baca();
    } catch (_) {}
    if (!mounted) return;

    final cleanToken = storedToken?.trim() ?? '';
    setState(() {
      namaCtrl.text = _viewModel.profil.nama;
      emailCtrl.text = _viewModel.profil.email;
      telpCtrl.text = _viewModel.profil.telp;
      kamarCtrl.text = _viewModel.profil.kamar;
      fotoUrl = _viewModel.profil.fotoUrl;
      _hasStoredToken = cleanToken.isNotEmpty;
      tokenCtrl.text = _hasStoredToken
          ? cleanToken
          : _locale.tr('Belum tersimpan', 'Not saved yet');
    });
  }

  Future<void> pilihFoto() async {
    try {
      final picked = await _imagePicker.pickImageFromGallery();
      if (!mounted) return;
      if (picked != null) setState(() => foto = picked);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, '${_locale.tr('Gagal memilih foto', 'Failed to pick photo')}: $e');
    }
  }

  Future<void> simpan() async {
    if (loading) return;
    final tr = _locale.tr;
    if (namaCtrl.text.trim().isEmpty ||
        !emailCtrl.text.contains('@') ||
        telpCtrl.text.trim().isEmpty) {
      showSnack(
        context,
        tr(
          'Nama, email (valid), dan telepon wajib diisi',
          'Name, valid email, and phone number are required',
        ),
      );
      return;
    }

    setState(() => loading = true);
    try {
      String? urlBaru = fotoUrl;
      if (foto != null) {
        urlBaru = await _viewModel.unggahFoto(foto!);
        if (urlBaru == null) {
          throw StateError(
            _viewModel.errorMessage ??
                tr(
                  'Gagal mengunggah foto profil.',
                  'Failed to upload profile photo.',
                ),
          );
        }
      }

      final berhasil = await _viewModel.simpan(
        nama: namaCtrl.text,
        email: emailCtrl.text,
        telp: telpCtrl.text,
        fotoUrl: urlBaru,
      );

      if (!mounted) return;
      if (berhasil) {
        setState(() {
          foto = null;
          fotoUrl = urlBaru ?? fotoUrl;
        });
        widget.onSaved();
      } else {
        showSnack(
          context,
          _viewModel.errorMessage ??
              tr('Gagal menyimpan profil', 'Failed to save profile'),
        );
      }
    } catch (error) {
      if (mounted) {
        showSnack(
          context,
          '${tr('Gagal menyimpan profil', 'Failed to save profile')}: $error',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    _locale.removeListener(_onLocaleChanged);
    _viewModel.dispose();
    namaCtrl.dispose();
    emailCtrl.dispose();
    telpCtrl.dispose();
    kamarCtrl.dispose();
    tokenCtrl.dispose();
    super.dispose();
  }

  Widget field(
    String label,
    TextEditingController c, {
    TextInputType? type,
    bool readOnly = false,
    bool obscureText = false,
    String? helperText,
    Widget? suffixIcon,
  }) {
    final baseDecoration = fieldDecoration();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: labelStyle),
              if (readOnly) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 13,
                  color: Color(0xFF8A7C6B),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            keyboardType: type,
            readOnly: readOnly,
            obscureText: obscureText,
            enableInteractiveSelection: !obscureText,
            style: TextStyle(
              fontSize: 12,
              color: readOnly ? const Color(0xFF6B5D50) : Colors.black87,
            ),
            decoration: baseDecoration.copyWith(
              filled: true,
              fillColor: readOnly ? const Color(0xFFF3EAD7) : Colors.white,
              suffixIcon: suffixIcon,
              helperText: helperText,
              helperStyle: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF8A7C6B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = _locale.tr;
    final gambar = foto != null
        ? FileImage(foto!) as ImageProvider
        : (fotoUrl != null ? NetworkImage(fotoUrl!) : null);

    return SingleChildScrollView(
      child: Column(
        children: [
          PageHeader(tr('Ubah Profil', 'Edit Profile'), onBack: widget.onBack),
          SectionCard(
            children: [
              Center(
                child: GestureDetector(
                  onTap: pilihFoto,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: profilPict,
                        backgroundImage: gambar,
                        child: gambar == null
                            ? const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 48,
                              )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  tr('Ketuk untuk ganti foto', 'Tap to change photo'),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
              const SizedBox(height: 16),
              field(tr('Nama Lengkap', 'Full Name'), namaCtrl),
              field(
                'Email',
                emailCtrl,
                type: TextInputType.emailAddress,
                readOnly: true,
              ),
              field(
                tr('No. Telepon', 'Phone Number'),
                telpCtrl,
                type: TextInputType.phone,
              ),
              field(
                tr('Nomor Kamar', 'Room Number'),
                kamarCtrl,
                readOnly: true,
              ),
              field(
                tr('Token Akses', 'Access Token'),
                tokenCtrl,
                readOnly: true,
                obscureText: _hasStoredToken && _obscureToken,
                helperText: tr(
                  'Token akun diberikan pemilik kos dan tidak dapat diubah.',
                  'Account token is provided by the owner and cannot be changed.',
                ),
                suffixIcon: _hasStoredToken
                    ? IconButton(
                        tooltip: _obscureToken
                            ? tr('Tampilkan token', 'Show token')
                            : tr('Sembunyikan token', 'Hide token'),
                        onPressed: () {
                          setState(() => _obscureToken = !_obscureToken);
                        },
                        icon: Icon(
                          _obscureToken
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: const Color(0xFF8A7C6B),
                        ),
                      )
                    : null,
              ),
            ],
          ),
          ActionButtons(
            submitLabel: loading
                ? tr('Menyimpan...', 'Saving...')
                : tr('Simpan', 'Save'),
            onCancel: widget.onBack,
            onSubmit: loading ? () {} : simpan,
          ),
        ],
      ),
    );
  }
}
