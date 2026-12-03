import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/undangan_service.dart';
import 'package:kostara/ui/core/themes/app_theme.dart';

class FormPenghuniScreen extends StatefulWidget {
  const FormPenghuniScreen({super.key});

  @override
  State<FormPenghuniScreen> createState() => _FormPenghuniScreenState();
}

class _FormPenghuniScreenState extends State<FormPenghuniScreen> {
  final _service = UndanganService();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hpController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _tglMulaiController = TextEditingController();

  DateTime? _tanggalMulai;
  bool _aktif = true;

  // Daftar kamar kosong yang benar-benar ada di database.
  List<KamarTersedia> _kamarList = const [];
  KamarTersedia? _selectedKamar;
  bool _memuatKamar = true;
  ({String id, String en})? _errorKamar;

  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _muatKamar();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    _emailController.dispose();
    _tglMulaiController.dispose();
    super.dispose();
  }

  Future<void> _muatKamar() async {
    setState(() {
      _memuatKamar = true;
      _errorKamar = null;
    });
    try {
      final daftar = await _service.daftarKamarTersedia();
      if (!mounted) return;
      setState(() {
        _kamarList = daftar;
        _memuatKamar = false;
        if (_selectedKamar != null &&
            !daftar.any((k) => k.id == _selectedKamar!.id)) {
          _selectedKamar = null;
        }
      });
    } on UndanganException catch (e) {
      if (!mounted) return;
      const prefix =
          'Gagal memuat daftar kamar kosong. Periksa koneksi dan view '
          'v_kamar_ketersediaan.';
      setState(() {
        _errorKamar = e.pesan.startsWith(prefix)
            ? (
                id: e.pesan,
                en: e.pesan.replaceFirst(
                  prefix,
                  'Failed to load available rooms. Check your connection and v_kamar_ketersediaan view.',
                ),
              )
            : (id: e.pesan, en: e.pesan);
        _memuatKamar = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorKamar = (
          id: 'Gagal memuat kamar kosong: $e',
          en: 'Failed to load available rooms: $e',
        );
        _memuatKamar = false;
      });
    }
  }

  String _localizeUndanganError(String pesan) {
    if (pesan == 'Server tidak mengembalikan data undangan yang valid.') {
      return kostaraTr(
        pesan,
        'Server did not return valid invitation data.',
      );
    }
    if (pesan ==
        'Undangan tersimpan tetapi token tidak diterima. Cek log Edge Function.') {
      return kostaraTr(
        pesan,
        'Invitation was saved, but no token was received. Check Edge Function logs.',
      );
    }
    if (pesan == 'Gagal menghubungi server') {
      return kostaraTr(pesan, 'Failed to connect to server');
    }
    return pesan;
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalMulai ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: kostaraTr(
        'Pilih Tanggal Mulai Sewa',
        'Select Lease Start Date',
      ),
      cancelText: kostaraTr('Batal', 'Cancel'),
      confirmText: kostaraTr('Pilih', 'Select'),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        _tanggalMulai = picked;
        _tglMulaiController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final kamar = _selectedKamar;
    if (kamar == null) {
      _tampilkanError(
        kostaraTr(
          'Pilih kamar yang masih kosong terlebih dahulu',
          'Please select an available room first',
        ),
      );
      return;
    }
    if (_tanggalMulai == null) {
      _tampilkanError(
        kostaraTr(
          'Tanggal mulai sewa wajib dipilih',
          'Lease start date is required',
        ),
      );
      return;
    }

    setState(() => _menyimpan = true);

    try {
      // Edge Function membuat akun login + menulis undangan ke
      // tabel undangan_penghuni, lalu mengembalikan token untuk penghuni.
      final hasil = await _service.buatUndangan(
        nama: _namaController.text.trim(),
        telepon: _hpController.text.trim(),
        email: _emailController.text.trim(),
        kamar: kamar,
        tanggalMulai: _tanggalMulai!,
        aktif: _aktif,
      );

      if (!mounted) return;
      await _dialogToken(hasil);

      if (!mounted) return;
      Navigator.pop(context, true); // true -> halaman daftar refresh
    } on UndanganException catch (e) {
      _tampilkanError(_localizeUndanganError(e.pesan));
    } catch (e) {
      debugPrint('Tambah penghuni gagal: $e');
      _tampilkanError(
        kostaraTr('Terjadi kesalahan: $e', 'An error occurred: $e'),
      );
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  void _tampilkanError(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), backgroundColor: Colors.red.shade700),
    );
  }

  /// Token undangan untuk diserahkan admin ke penghuni.
  Future<void> _dialogToken(HasilUndangan hasil) {
    final berlaku = hasil.berlakuSampai == null
        ? null
        : DateFormat('dd/MM/yyyy HH:mm').format(hasil.berlakuSampai!);

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          ctx.tr('Undangan berhasil dibuat', 'Invitation created successfully'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ctx.tr(
                'Berikan data berikut kepada penghuni:',
                'Share the following details with the tenant:',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              ctx.tr('Nama', 'Name'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            SelectableText(hasil.nama),
            const SizedBox(height: 8),
            Text(
              ctx.tr('Email / No. HP login', 'Login Email / Phone'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            SelectableText(hasil.email),
            const SizedBox(height: 8),
            Text(
              ctx.tr('Token', 'Token'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            SelectableText(
              hasil.token,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                color: AppTheme.primaryOrange,
              ),
            ),
            if (berlaku != null) ...[
              const SizedBox(height: 8),
              Text(
                ctx.tr('Berlaku sampai $berlaku', 'Valid until $berlaku'),
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              ctx.tr(
                'Token hanya ditampilkan sekali ini.',
                'This token is only shown once.',
              ),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(
              ClipboardData(
                text: 'Email: ${hasil.email}\nToken: ${hasil.token}',
              ),
            ),
            child: Text(ctx.tr('Salin', 'Copy')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Selesai', 'Done')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Navigasi Atas (AppBar) Ukuran Besar
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(65.0),
        child: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: AppTheme.primaryDark,
              size: 24,
            ),
            onPressed: _menyimpan ? null : () => Navigator.pop(context),
          ),
          title: Text(
            context.tr('Tambah Penghuni', 'Add Tenant'),
            style: const TextStyle(
              color: AppTheme.primaryDark,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: false,
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel(context.tr('Nama Lengkap', 'Full Name')),
              _buildInputField(
                controller: _namaController,
                hint: context.tr('Masukkan nama lengkap', 'Enter full name'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? context.tr('Nama wajib diisi', 'Name is required')
                    : null,
              ),

              const SizedBox(height: 16),
              _buildLabel(
                context.tr('No. HP / WhatsApp', 'Phone / WhatsApp Number'),
              ),
              _buildInputField(
                controller: _hpController,
                hint: context.tr('Masukkan nomor HP', 'Enter phone number'),
                keyboardType: TextInputType.phone,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) {
                    return context.tr(
                      'Nomor HP wajib diisi',
                      'Phone number is required',
                    );
                  }
                  if (!RegExp(r'^[0-9+]{9,15}$').hasMatch(t)) {
                    return context.tr(
                      'Nomor HP tidak valid',
                      'Invalid phone number',
                    );
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),
              _buildLabel(context.tr('Email', 'Email')),
              _buildInputField(
                controller: _emailController,
                hint: context.tr(
                  'Untuk akun login penghuni',
                  'For tenant login account',
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) {
                    return context.tr('Email wajib diisi', 'Email is required');
                  }
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                    return context.tr(
                      'Format email tidak valid',
                      'Invalid email format',
                    );
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),
              _buildLabel(
                context.tr('Pilih Kamar Kosong', 'Select Available Room'),
              ),
              _buildKamarField(context),

              const SizedBox(height: 16),
              _buildLabel(
                context.tr('Tanggal Mulai Sewa', 'Lease Start Date'),
              ),
              GestureDetector(
                onTap: _menyimpan ? null : () => _selectDate(context),
                child: AbsorbPointer(
                  child: _buildInputField(
                    controller: _tglMulaiController,
                    hint: 'dd/mm/yyyy',
                    suffixIcon: const Icon(
                      Icons.calendar_month,
                      color: AppTheme.primaryDark,
                      size: 22,
                    ),
                    validator: (v) => _tanggalMulai == null
                        ? context.tr(
                            'Tanggal mulai wajib dipilih',
                            'Start date is required',
                          )
                        : null,
                  ),
                ),
              ),

              const SizedBox(height: 16),
              _buildLabel(context.tr('Status Penghuni', 'Tenant Status')),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.inputColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SwitchListTile(
                  title: Text(
                    _aktif
                        ? context.tr('Aktif', 'Active')
                        : context.tr('Nonaktif', 'Inactive'),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  value: _aktif,
                  activeColor: AppTheme.primaryOrange,
                  onChanged: _menyimpan
                      ? null
                      : (v) => setState(() => _aktif = v),
                ),
              ),

              const SizedBox(height: 36),

              // Tombol Batal & Simpan
              Row(
                children: [
                  // Tombol Batal
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: const Color(0xFFFAF7F2),
                        side: const BorderSide(
                          color: AppTheme.primaryOrange,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _menyimpan
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        context.tr('Batal', 'Cancel'),
                        style: const TextStyle(
                          color: AppTheme.primaryOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Tombol Simpan
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppTheme.primaryOrange,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _menyimpan ? null : _simpan,
                      child: _menyimpan
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primaryDark,
                              ),
                            )
                          : Text(
                              context.tr('Simpan', 'Save'),
                              style: const TextStyle(
                                color: AppTheme.primaryDark,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKamarField(BuildContext context) {
    if (_memuatKamar) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(
              context.tr('Memuat kamar kosong...', 'Loading available rooms...'),
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      );
    }

    if (_errorKamar != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(_errorKamar!.id, _errorKamar!.en),
            style: TextStyle(fontSize: 12, color: Colors.red.shade700),
          ),
          TextButton.icon(
            onPressed: _menyimpan ? null : _muatKamar,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(context.tr('Muat ulang', 'Reload')),
          ),
        ],
      );
    }

    if (_kamarList.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'Tidak ada kamar kosong saat ini.',
              'No available rooms at the moment.',
            ),
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          TextButton.icon(
            onPressed: _menyimpan ? null : _muatKamar,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(context.tr('Muat ulang', 'Reload')),
          ),
        ],
      );
    }

    final rupiah = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonFormField<String>(
        value: _selectedKamar?.id,
        isExpanded: true,
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: AppTheme.primaryDark,
        ),
        style: const TextStyle(
          fontSize: 13,
          color: AppTheme.primaryDark,
          fontFamily: 'Inter',
        ),
        decoration: InputDecoration(
          hintText: context.tr('Pilih kamar', 'Select room'),
          hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
          filled: true,
          fillColor: AppTheme.inputColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        items: _kamarList.map((kamar) {
          final tipe = (kamar.tipeKamar ?? '').trim();
          final label = tipe.isEmpty
              ? '${kamar.nomorKamar} • ${rupiah.format(kamar.hargaSewaBulanan)}'
              : '${kamar.nomorKamar} • $tipe • ${rupiah.format(kamar.hargaSewaBulanan)}';
          return DropdownMenuItem(value: kamar.id, child: Text(label));
        }).toList(),
        validator: (v) => v == null
            ? context.tr('Kamar wajib dipilih', 'Room is required')
            : null,
        onChanged: _menyimpan
            ? null
            : (id) {
                if (id == null) return;
                setState(() {
                  _selectedKamar = _kamarList.firstWhere(
                    (kamar) => kamar.id == id,
                  );
                });
              },
      ),
    );
  }

  Widget _buildLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: AppTheme.primaryDark,
        ),
      ),
    );
  }

  Widget _buildInputField({
    TextEditingController? controller,
    required String hint,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        enabled: !_menyimpan,
        validator: validator,
        style: const TextStyle(fontSize: 13, color: AppTheme.primaryDark),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
          filled: true,
          fillColor: AppTheme.inputColor,
          suffixIcon: suffixIcon,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
