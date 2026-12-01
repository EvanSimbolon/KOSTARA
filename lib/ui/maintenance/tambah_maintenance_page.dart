import 'package:flutter/material.dart';

import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/ui/kostara_form_kit.dart';

import '../../data/services/maintenance_service.dart';
import '../../domain/models/supabase_kamar_model.dart';
import '../../domain/models/supabase_maintenance_model.dart';

class TambahMaintenancePage extends StatefulWidget {
  const TambahMaintenancePage({
    super.key,
  });

  @override
  State<TambahMaintenancePage> createState() =>
      _TambahMaintenancePageState();
}

class _TambahMaintenancePageState
    extends State<TambahMaintenancePage> {
  final MaintenanceService _service =
  MaintenanceService();

  final TextEditingController _jenisController =
  TextEditingController();

  final TextEditingController _teknisiController =
  TextEditingController();

  final TextEditingController _catatanController =
  TextEditingController();

  List<SupabaseKamarModel> _daftarKamar = [];

  String? _selectedKamarId;
  String _selectedStatus = 'Terjadwal';

  DateTime _tanggalPerawatan =
  DateTime.now();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadKamar();
  }

  Future<void> _loadKamar() async {
    try {
      // Hanya memuat kamar dari kos milik admin/pemilik yang sedang login.
      final kamar = await _service.getKamar();

      if (!mounted) return;

      setState(() {
        _daftarKamar = kamar;
        _isLoading = false;
        _selectedKamarId = kamar.isNotEmpty ? kamar.first.id : null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Gagal mengambil data kamar: $e',
      );
    }
  }

  Future<void> _pilihTanggal() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggalPerawatan,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (!mounted) return;
    if (tanggal != null) {
      setState(() {
        _tanggalPerawatan = tanggal;
      });
    }
  }

  Future<void> _simpan() async {
    if (_selectedKamarId == null) {
      _showMessage(
        'Silakan pilih kamar.',
      );
      return;
    }

    final jenis =
    _jenisController.text.trim();

    if (jenis.isEmpty) {
      _showMessage(
        'Jenis perawatan harus diisi.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final maintenance =
      SupabaseMaintenanceModel(
        id: '',
        kamarId:
        _selectedKamarId!,
        jenisPerawatan:
        jenis,
        tanggalPerawatan:
        _tanggalPerawatan,
        teknisi:
        _teknisiController.text
            .trim()
            .isEmpty
            ? null
            : _teknisiController
            .text
            .trim(),
        status:
        _selectedStatus,
        catatan:
        _catatanController
            .text
            .trim()
            .isEmpty
            ? null
            : _catatanController
            .text
            .trim(),
      );

      await _service
          .tambahMaintenance(
        maintenance,
      );

      if (!mounted) return;

      Navigator.pop(
        context,
        true,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal menambahkan maintenance: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  String _formatTanggal(
      DateTime tanggal,
      ) {
    final day =
    tanggal.day
        .toString()
        .padLeft(2, '0');

    final month =
    tanggal.month
        .toString()
        .padLeft(2, '0');

    return '$day/$month/${tanggal.year}';
  }

  @override
  void dispose() {
    _jenisController.dispose();
    _teknisiController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  static const List<String> _statusOptions = [
    'Terjadwal',
    'Proses',
    'Selesai',
    'Dibatalkan',
  ];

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
              primaryLabel: 'Simpan Jadwal',
              isLoading: _isSaving,
              onPrimaryPressed: _simpan,
            ),
      body: Column(
        children: [
          const KostaraFormHeader(
            title: 'Tambah Maintenance',
            subtitle: 'Buat jadwal perawatan atau perbaikan kamar',
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: KostaraFormColors.brandBrown,
                    ),
                  )
                : SingleChildScrollView(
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
                                initialValue: _selectedKamarId,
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
                                  hintText: _daftarKamar.isEmpty
                                      ? 'Belum ada kamar pada kos Anda'
                                      : 'Pilih kamar',
                                  prefixIcon: Icons.meeting_room_outlined,
                                ),
                                items: _daftarKamar.map((kamar) {
                                  return DropdownMenuItem<String>(
                                    value: kamar.id,
                                    child: Text(
                                      '${kamar.nomorKamar} · ${kamar.tipeKamar ?? '-'}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: _daftarKamar.isEmpty || _isSaving
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _selectedKamarId = value;
                                        });
                                      },
                              ),
                              const SizedBox(height: 16),
                              const KostaraFieldLabel('Jenis Perawatan'),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _jenisController,
                                enabled: !_isSaving,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: KostaraFormColors.primaryText,
                                ),
                                decoration: kostaraInputDecoration(
                                  hintText: 'Contoh: Servis AC, Perbaikan kran',
                                  prefixIcon: Icons.handyman_outlined,
                                ),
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
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const KostaraFieldLabel(
                                'Teknisi',
                                optional: true,
                              ),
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
                                options: _statusOptions,
                                selected: _selectedStatus,
                                enabled: !_isSaving,
                                labelBuilder: (v) => v,
                                activeColorBuilder: _statusActiveColor,
                                onSelected: (value) {
                                  setState(() => _selectedStatus = value);
                                },
                              ),
                              const SizedBox(height: 16),
                              const KostaraFieldLabel(
                                'Catatan',
                                optional: true,
                              ),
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
                                      'Contoh: Pukul 10:00 WIB - Teknisi AC datang',
                                  prefixIcon: Icons.notes_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}