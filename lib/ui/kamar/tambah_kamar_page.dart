import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:belajar_dart/data/services/fasilitas_kamar_service.dart';
import 'package:belajar_dart/data/services/kamar_service.dart';
import 'package:belajar_dart/domain/models/jenis_fasilitas_model.dart';
import 'package:belajar_dart/domain/models/supabase_kamar_model.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/ui/kostara_form_kit.dart';

class TambahKamarPage extends StatefulWidget {
  const TambahKamarPage({super.key});

  @override
  State<TambahKamarPage> createState() => _TambahKamarPageState();
}

class _TambahKamarPageState extends State<TambahKamarPage> {
  final _formKey = GlobalKey<FormState>();

  final nomorController = TextEditingController();
  final hargaController = TextEditingController();
  final deskripsiController = TextEditingController();

  final KamarService _service = KamarService();
  final FasilitasKamarService _fasilitasService = FasilitasKamarService();

  static const List<String> _tipeOptions = ['Standar', 'Deluxe'];
  String tipeKamar = 'Standar';
  File? _fotoDipilih;
  bool isSaving = false;

  List<JenisFasilitasModel> _daftarJenisFasilitas = [];
  final List<int> _selectedJenisIds = [];
  bool _isLoadingFasilitas = true;
  String? _fasilitasError;
  int _dropdownResetKey = 0;

  @override
  void initState() {
    super.initState();
    _loadJenisFasilitas();
  }

  @override
  void dispose() {
    nomorController.dispose();
    hargaController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _loadJenisFasilitas() async {
    setState(() {
      _isLoadingFasilitas = true;
      _fasilitasError = null;
    });

    try {
      final jenis = await _fasilitasService.ambilSemuaJenisFasilitas();
      if (!mounted) return;
      setState(() {
        _daftarJenisFasilitas = jenis;
        _isLoadingFasilitas = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingFasilitas = false;
        _fasilitasError = 'Gagal memuat daftar fasilitas: $e';
      });
    }
  }

  Future<void> _tambahJenisBaru() async {
    final hasil = await showTambahEditFasilitasSheet(
      context: context,
      service: _fasilitasService,
    );

    if (!mounted || hasil == null) return;

    try {
      final updatedJenis = await _fasilitasService.ambilSemuaJenisFasilitas();
      if (!mounted) return;

      final listFinal = updatedJenis.any((j) => j.id == hasil.id)
          ? updatedJenis
          : [...updatedJenis, hasil];

      setState(() {
        _daftarJenisFasilitas = listFinal;
        if (!_selectedJenisIds.contains(hasil.id)) {
          _selectedJenisIds.add(hasil.id);
        }
        _dropdownResetKey++;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (!_daftarJenisFasilitas.any((j) => j.id == hasil.id)) {
          _daftarJenisFasilitas = [..._daftarJenisFasilitas, hasil];
        }
        if (!_selectedJenisIds.contains(hasil.id)) {
          _selectedJenisIds.add(hasil.id);
        }
        _dropdownResetKey++;
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Fasilitas "${hasil.namaFasilitas}" berhasil ditambahkan.',
        ),
      ),
    );
  }

  String _namaJenisFasilitas(int id) {
    for (final jenis in _daftarJenisFasilitas) {
      if (jenis.id == id) return jenis.namaFasilitas;
    }
    return 'Fasilitas #$id';
  }

  Future<void> _pilihFoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() => _fotoDipilih = File(picked.path));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  Future<void> simpanKamar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final harga = double.tryParse(
        hargaController.text.replaceAll('.', '').replaceAll(',', ''),
      );

      if (harga == null) {
        throw Exception('Harga sewa tidak valid.');
      }

      final kosId = await _service.getOwnerKosId();

      String? fotoUrl;
      if (_fotoDipilih != null) {
        fotoUrl = await _service.uploadFotoKamar(_fotoDipilih!, kosId);
      }

      final kamar = SupabaseKamarModel(
        id: '',
        kosId: kosId,
        nomorKamar: nomorController.text.trim(),
        tipeKamar: tipeKamar,
        hargaSewaBulanan: harga,
        deskripsi: deskripsiController.text.trim().isEmpty
            ? null
            : deskripsiController.text.trim(),
        fotoUrl: fotoUrl,
      );

      final kamarId = await _service.tambahKamar(kamar);

      if (_selectedJenisIds.isNotEmpty) {
        await _fasilitasService.simpanFasilitasUntukKamar(
          kamarId: kamarId,
          jenisFasilitasIds: List<int>.from(_selectedJenisIds),
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamar berhasil ditambahkan.'),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menambahkan kamar: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KostaraFormColors.background,
      bottomNavigationBar: KostaraFormBottomBar(
        primaryLabel: 'Simpan Kamar',
        isLoading: isSaving,
        onPrimaryPressed: simpanKamar,
      ),
      body: Column(
        children: [
          const KostaraFormHeader(
            title: 'Tambah Kamar',
            subtitle: 'Tambahkan unit kamar baru beserta fasilitas',
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildFotoCard(),
                    const SizedBox(height: 14),
                    _buildInformasiCard(),
                    const SizedBox(height: 14),
                    _buildFasilitasCard(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFotoCard() {
    return KostaraFormSectionCard(
      title: 'Foto Kamar',
      trailing: const Text(
        'Opsional',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: KostaraFormColors.mutedText,
        ),
      ),
      child: KostaraPressable(
        enabled: !isSaving,
        pressedScale: 0.99,
        child: GestureDetector(
          onTap: isSaving ? null : _pilihFoto,
          child: Container(
            height: 168,
            width: double.infinity,
            decoration: BoxDecoration(
              color: KostaraFormColors.inputFill,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: KostaraFormColors.inputBorder,
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: _fotoDipilih != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(_fotoDipilih!, fit: BoxFit.cover),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.56),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.photo_camera_outlined,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Ganti Foto',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: GestureDetector(
                          onTap: isSaving
                              ? null
                              : () => setState(() => _fotoDipilih = null),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: KostaraFormColors.primaryText,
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
                        decoration: const BoxDecoration(
                          color: KostaraFormColors.pillUnselected,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_a_photo_outlined,
                          size: 22,
                          color: KostaraFormColors.brandBrown,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Tambah Foto Kamar',
                        style: TextStyle(
                          color: KostaraFormColors.primaryText,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Ketuk untuk memilih dari galeri',
                        style: TextStyle(
                          color: KostaraFormColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildInformasiCard() {
    return KostaraFormSectionCard(
      title: 'Informasi Kamar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const KostaraFieldLabel('Nomor Kamar'),
          const SizedBox(height: 8),
          TextFormField(
            controller: nomorController,
            enabled: !isSaving,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KostaraFormColors.primaryText,
            ),
            decoration: kostaraInputDecoration(
              hintText: 'Contoh: A05',
              prefixIcon: Icons.meeting_room_outlined,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nomor kamar wajib diisi.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          const KostaraFieldLabel('Tipe Kamar'),
          const SizedBox(height: 8),
          KostaraPillSelector<String>(
            options: _tipeOptions,
            selected: tipeKamar,
            enabled: !isSaving,
            labelBuilder: (value) => value,
            onSelected: (value) {
              setState(() => tipeKamar = value);
            },
          ),
          const SizedBox(height: 16),
          const KostaraFieldLabel('Harga Sewa Bulanan'),
          const SizedBox(height: 8),
          TextFormField(
            controller: hargaController,
            enabled: !isSaving,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KostaraFormColors.primaryText,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: kostaraInputDecoration(
              hintText: 'Contoh: 1000000',
              prefixText: 'Rp ',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Harga sewa wajib diisi.';
              }
              final harga = double.tryParse(
                value.replaceAll('.', '').replaceAll(',', ''),
              );
              if (harga == null || harga < 0) {
                return 'Masukkan harga yang valid.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          const KostaraFieldLabel('Deskripsi', optional: true),
          const SizedBox(height: 8),
          TextFormField(
            controller: deskripsiController,
            enabled: !isSaving,
            maxLines: 3,
            minLines: 2,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: KostaraFormColors.primaryText,
            ),
            decoration: kostaraInputDecoration(
              hintText: 'Contoh: Kamar standar dengan fasilitas dasar',
              prefixIcon: Icons.notes_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFasilitasCard() {
    final seenAvailableIds = <int>{};
    final availableJenis = <JenisFasilitasModel>[];
    for (final jenis in _daftarJenisFasilitas) {
      if (!_selectedJenisIds.contains(jenis.id) &&
          seenAvailableIds.add(jenis.id)) {
        availableJenis.add(jenis);
      }
    }

    return KostaraFormSectionCard(
      title: 'Fasilitas Kamar',
      trailing: KostaraPressable(
        enabled: !isSaving,
        pressedScale: 0.95,
        child: GestureDetector(
          onTap: isSaving ? null : _tambahJenisBaru,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: KostaraFormColors.pillUnselected,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_rounded,
                  size: 15,
                  color: KostaraFormColors.brandBrown,
                ),
                SizedBox(width: 4),
                Text(
                  'Tambah Baru',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: KostaraFormColors.brandBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isLoadingFasilitas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: const LinearProgressIndicator(
                  minHeight: 5,
                  color: KostaraFormColors.brandBrown,
                  backgroundColor: KostaraFormColors.pillUnselected,
                ),
              ),
            )
          else if (_fasilitasError != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: KostaraFormColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _fasilitasError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: KostaraFormColors.danger,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadJenisFasilitas,
                    style: TextButton.styleFrom(
                      foregroundColor: KostaraFormColors.brandBrown,
                    ),
                    child: const Text(
                      'Coba Lagi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            InputDecorator(
              decoration: kostaraInputDecoration(
                prefixIcon: Icons.chair_alt_rounded,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  key: ValueKey('tambah_kamar_fasilitas_$_dropdownResetKey'),
                  value: null,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: KostaraFormColors.mutedText,
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: KostaraFormColors.primaryText,
                  ),
                  hint: Text(
                    availableJenis.isEmpty
                        ? (_daftarJenisFasilitas.isEmpty
                            ? 'Belum ada fasilitas terdaftar'
                            : 'Semua fasilitas sudah dipilih')
                        : 'Pilih fasilitas dari daftar',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF9C8D7C),
                    ),
                  ),
                  items: availableJenis
                      .map(
                        (jenis) => DropdownMenuItem<int>(
                          value: jenis.id,
                          child: Text(
                            jenis.namaFasilitas,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: isSaving || availableJenis.isEmpty
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() {
                            if (!_selectedJenisIds.contains(value)) {
                              _selectedJenisIds.add(value);
                            }
                            _dropdownResetKey++;
                          });
                        },
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_selectedJenisIds.isEmpty)
              const Text(
                'Belum ada fasilitas dipilih (opsional).',
                style: TextStyle(
                  fontSize: 12,
                  color: KostaraFormColors.mutedText,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedJenisIds.map((jenisId) {
                  return KostaraRemovablePill(
                    label: _namaJenisFasilitas(jenisId),
                    enabled: !isSaving,
                    onRemove: () {
                      setState(() {
                        _selectedJenisIds.remove(jenisId);
                        _dropdownResetKey++;
                      });
                    },
                  );
                }).toList(),
              ),
          ],
        ],
      ),
    );
  }
}
