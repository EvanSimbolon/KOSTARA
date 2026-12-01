import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/ui/kostara_form_kit.dart';

import '../../data/services/maintenance_service.dart';
import '../../domain/models/supabase_kamar_model.dart';
import '../../domain/models/supabase_maintenance_model.dart';

class EditMaintenancePage extends StatefulWidget {
  final SupabaseMaintenanceModel maintenance;

  const EditMaintenancePage({
    super.key,
    required this.maintenance,
  });

  @override
  State<EditMaintenancePage> createState() =>
      _EditMaintenancePageState();
}

class _EditMaintenancePageState
    extends State<EditMaintenancePage> {
  final MaintenanceService _service =
  MaintenanceService();

  final TextEditingController _teknisiController =
  TextEditingController();

  final TextEditingController _catatanController =
  TextEditingController();

  List<SupabaseKamarModel> _daftarKamar = [];

  String? _kamarId;

  late String _jenisPerawatan;
  late String _status;
  late DateTime _tanggalPerawatan;
  Uint8List? _fotoBaruBytes;
  String? _fotoBaruNama;
  String? _fotoBaruMime;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _kamarId = widget.maintenance.kamarId;

    _jenisPerawatan =
        widget.maintenance.jenisPerawatan;

    _status = widget.maintenance.status;

    _tanggalPerawatan =
        widget.maintenance.tanggalPerawatan;

    _teknisiController.text =
        widget.maintenance.teknisi ?? '';

    _catatanController.text =
        widget.maintenance.catatan ?? '';

    _loadKamar();
  }

  @override
  void dispose() {
    _teknisiController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _loadKamar() async {
    try {
      final kamar = await _service.getKamar();

      if (!mounted) return;

      setState(() {
        _daftarKamar = kamar;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _pesan(
        'Gagal mengambil data kamar: $e',
      );
    }
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalPerawatan,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (!mounted) return;
    if (hasil != null) {
      setState(() {
        _tanggalPerawatan = hasil;
      });
    }
  }

  Future<void> _pilihFoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _pesan('Foto tidak valid atau kosong.');
        return;
      }
      setState(() {
        _fotoBaruBytes = bytes;
        _fotoBaruNama = picked.name;
        _fotoBaruMime = picked.mimeType;
      });
    } catch (e) {
      if (!mounted) return;
      _pesan('Gagal memilih foto: $e');
    }
  }

  void _tampilkanPilihanFoto() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: KostaraFormColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8C5A5),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(
                  Icons.camera_alt_rounded,
                  color: KostaraFormColors.brandBrown,
                ),
                title: const Text(
                  'Ambil Foto dari Kamera',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pilihFoto(ImageSource.camera);
                },
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: KostaraFormColors.brandBrown,
                ),
                title: const Text(
                  'Pilih Foto dari Galeri',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pilihFoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _simpan() async {
    if (_kamarId == null) {
      _pesan('Silakan pilih kamar.');
      return;
    }

    if (_jenisPerawatan.trim().isEmpty) {
      _pesan('Silakan pilih jenis perawatan.');
      return;
    }

    if (_status.trim().isEmpty) {
      _pesan('Silakan pilih status.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      String? fotoUrl = widget.maintenance.fotoUrl;
      if (_fotoBaruBytes != null) {
        fotoUrl = await _service.uploadFotoVerifikasi(
          bytes: _fotoBaruBytes!,
          kamarId: _kamarId!,
          fileName: _fotoBaruNama,
          mimeType: _fotoBaruMime,
        );
      }

      final data = SupabaseMaintenanceModel(
        id: widget.maintenance.id,
        kamarId: _kamarId!,
        jenisPerawatan: _jenisPerawatan.trim(),
        tanggalPerawatan: _tanggalPerawatan,
        teknisi: _teknisiController.text.trim().isEmpty
            ? null
            : _teknisiController.text.trim(),
        status: _status.trim(),
        catatan: _catatanController.text.trim().isEmpty
            ? null
            : _catatanController.text.trim(),
        fotoUrl: fotoUrl,
      );

      await _service.updateMaintenance(data);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Maintenance berhasil diperbarui.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } on StorageException catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _pesan(
        'Gagal mengunggah foto verifikasi: ${e.message}',
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _pesan(
        'Gagal menyimpan perubahan maintenance: ${e.message}',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _pesan(
        'Gagal memperbarui data:\n$e',
      );
    }
  }

  void _pesan(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
      ),
    );
  }

  String _formatTanggal(DateTime tanggal) {
    final day = tanggal.day.toString().padLeft(2, '0');
    final month = tanggal.month.toString().padLeft(2, '0');
    return '$day/$month/${tanggal.year}';
  }

  Color _statusActiveColor(String status) {
    return switch (status.toLowerCase()) {
      'selesai' => KostaraFormColors.success,
      'proses' => const Color(0xFFC06A00),
      'dibatalkan' => KostaraFormColors.danger,
      _ => KostaraFormColors.brandBrown,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KostaraFormColors.background,
      bottomNavigationBar: _isLoading
          ? null
          : KostaraFormBottomBar(
              primaryLabel: 'Simpan Perubahan',
              isLoading: _isSaving,
              onPrimaryPressed: _simpan,
            ),
      body: Column(
        children: [
          const KostaraFormHeader(
            title: 'Edit Maintenance',
            subtitle: 'Perbarui jadwal, status, atau bukti selesai',
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: KostaraFormColors.brandBrown,
                    ),
                  )
                : _buildForm(),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final bool kamarMasihAda = _daftarKamar.any(
      (kamar) => kamar.id == _kamarId,
    );
    final String? selectedKamar = kamarMasihAda ? _kamarId : null;

    final List<String> jenisPerawatanOptions = [
      'AC',
      'Kipas Angin',
      'Listrik',
      'Lainnya',
    ];
    if (_jenisPerawatan.trim().isNotEmpty &&
        !jenisPerawatanOptions.contains(_jenisPerawatan)) {
      jenisPerawatanOptions.insert(0, _jenisPerawatan);
    }

    final List<String> statusOptions = [
      'Terjadwal',
      'Proses',
      'Selesai',
      'Dibatalkan',
    ];
    if (_status.trim().isNotEmpty && !statusOptions.contains(_status)) {
      statusOptions.insert(0, _status);
    }

    final bool isSelesai = _status.toLowerCase() == 'selesai';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KostaraFormSectionCard(
            title: 'Detail Perawatan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const KostaraFieldLabel('Kamar'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedKamar,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: KostaraFormColors.primaryText,
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: KostaraFormColors.mutedText,
                  ),
                  decoration: kostaraInputDecoration(
                    hintText: 'Pilih kamar',
                    prefixIcon: Icons.meeting_room_outlined,
                  ),
                  items: _daftarKamar
                      .map(
                        (kamar) => DropdownMenuItem<String>(
                          value: kamar.id,
                          child: Text(
                            '${kamar.nomorKamar} · ${kamar.tipeKamar ?? 'Tanpa tipe'}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          setState(() => _kamarId = value);
                        },
                ),
                const SizedBox(height: 16),
                const KostaraFieldLabel('Jenis Perawatan'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _jenisPerawatan,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: KostaraFormColors.primaryText,
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: KostaraFormColors.mutedText,
                  ),
                  decoration: kostaraInputDecoration(
                    hintText: 'Pilih jenis perawatan',
                    prefixIcon: Icons.handyman_outlined,
                  ),
                  items: jenisPerawatanOptions
                      .map(
                        (jenis) => DropdownMenuItem<String>(
                          value: jenis,
                          child: Text(jenis, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _jenisPerawatan = value);
                          }
                        },
                ),
                const SizedBox(height: 16),
                const KostaraFieldLabel('Tanggal Perawatan'),
                const SizedBox(height: 8),
                KostaraPressable(
                  enabled: !_isSaving,
                  pressedScale: 0.99,
                  child: InkWell(
                    onTap: _isSaving ? null : _pilihTanggal,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: kostaraInputDecoration(
                        prefixIcon: Icons.calendar_today_rounded,
                        suffixIcon: const Icon(
                          Icons.chevron_right_rounded,
                          color: KostaraFormColors.mutedText,
                          size: 20,
                        ),
                      ),
                      child: Text(
                        _formatTanggal(_tanggalPerawatan),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: KostaraFormColors.primaryText,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const KostaraFieldLabel('Teknisi', optional: true),
                const SizedBox(height: 8),
                TextField(
                  controller: _teknisiController,
                  enabled: !_isSaving,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: KostaraFormColors.primaryText,
                  ),
                  decoration: kostaraInputDecoration(
                    hintText: 'Nama teknisi atau vendor',
                    prefixIcon: Icons.engineering_outlined,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KostaraFormSectionCard(
            title: 'Status & Catatan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const KostaraFieldLabel('Status'),
                const SizedBox(height: 10),
                KostaraPillSelector<String>(
                  options: statusOptions,
                  selected: _status,
                  enabled: !_isSaving,
                  labelBuilder: (v) => v,
                  activeColorBuilder: _statusActiveColor,
                  onSelected: (value) {
                    setState(() => _status = value);
                  },
                ),
                const SizedBox(height: 16),
                const KostaraFieldLabel('Catatan', optional: true),
                const SizedBox(height: 8),
                TextField(
                  controller: _catatanController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  style: const TextStyle(
                    fontSize: 14,
                    color: KostaraFormColors.primaryText,
                  ),
                  decoration: kostaraInputDecoration(
                    hintText:
                        'Contoh: Pukul 10:00 WIB - Teknisi AC datang ke kamar',
                    prefixIcon: Icons.notes_rounded,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KostaraFormSectionCard(
            title: 'Foto Bukti Selesai',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSelesai
                      ? 'Unggah foto hasil perawatan sebagai bukti verifikasi selesai.'
                      : 'Opsional: tambahkan foto dokumentasi atau bukti perawatan.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: KostaraFormColors.mutedText,
                  ),
                ),
                const SizedBox(height: 12),
                KostaraPressable(
                  enabled: !_isSaving,
                  pressedScale: 0.985,
                  child: GestureDetector(
                    onTap: _isSaving ? null : _tampilkanPilihanFoto,
                    child: Container(
                      height: 168,
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: KostaraFormColors.inputFill,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelesai
                              ? KostaraFormColors.success.withValues(alpha: 0.6)
                              : KostaraFormColors.inputBorder,
                          width: isSelesai ? 1.5 : 1,
                        ),
                      ),
                      child: _fotoBaruBytes != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.memory(
                                  _fotoBaruBytes!,
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  right: 10,
                                  top: 10,
                                  child: CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.black54,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      onPressed: () => setState(() {
                                        _fotoBaruBytes = null;
                                        _fotoBaruNama = null;
                                        _fotoBaruMime = null;
                                      }),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : (widget.maintenance.fotoUrl != null &&
                                widget.maintenance.fotoUrl!.isNotEmpty)
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  widget.maintenance.fotoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 40,
                                      color: KostaraFormColors.mutedText,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'Ganti Foto',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isSelesai
                                        ? const Color(0xFFD9F3DF)
                                        : KostaraFormColors.pillUnselected,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.add_a_photo_rounded,
                                    size: 22,
                                    color: isSelesai
                                        ? KostaraFormColors.success
                                        : KostaraFormColors.brandBrown,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Ketuk untuk unggah foto bukti',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isSelesai
                                        ? KostaraFormColors.success
                                        : KostaraFormColors.primaryText,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}