import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/fasilitas_kamar_service.dart';
import 'package:kostara/data/services/kamar_service.dart';
import 'package:kostara/domain/models/jenis_fasilitas_model.dart';
import 'package:kostara/domain/models/supabase_kamar_model.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';
import 'package:kostara/ui/core/ui/kostara_form_kit.dart';

class EditKamarPage extends StatefulWidget {
  final SupabaseKamarModel kamar;

  const EditKamarPage({
    super.key,
    required this.kamar,
  });

  @override
  State<EditKamarPage> createState() => _EditKamarPageState();
}

class _EditKamarPageState extends State<EditKamarPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nomorController;
  late final TextEditingController hargaController;
  late final TextEditingController deskripsiController;

  final KamarService _service = KamarService();
  final FasilitasKamarService _fasilitasService = FasilitasKamarService();

  late List<String> _tipeOptions;
  late String tipeKamar;
  Uint8List? _fotoBaruBytes;
  String? _fotoBaruName;
  bool isSaving = false;

  List<JenisFasilitasModel> _daftarJenisFasilitas = [];
  final List<int> _selectedJenisIds = [];
  bool _isLoadingFasilitas = true;
  bool _fasilitasLoaded = false;
  String? _fasilitasError;
  int _dropdownResetKey = 0;

  @override
  void initState() {
    super.initState();

    nomorController = TextEditingController(text: widget.kamar.nomorKamar);
    hargaController = TextEditingController(
      text: widget.kamar.hargaSewaBulanan.toStringAsFixed(0),
    );
    deskripsiController = TextEditingController(
      text: widget.kamar.deskripsi ?? '',
    );

    final rawTipe = (widget.kamar.tipeKamar ?? '').trim();
    _tipeOptions = ['Standar', 'Deluxe'];
    if (rawTipe.isEmpty) {
      tipeKamar = 'Standar';
    } else {
      final match = _tipeOptions.where(
        (opt) => opt.toLowerCase() == rawTipe.toLowerCase(),
      );
      if (match.isNotEmpty) {
        tipeKamar = match.first;
      } else {
        _tipeOptions = [..._tipeOptions, rawTipe];
        tipeKamar = rawTipe;
      }
    }

    _loadFasilitas();
  }

  @override
  void dispose() {
    nomorController.dispose();
    hargaController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _loadFasilitas() async {
    setState(() {
      _isLoadingFasilitas = true;
      _fasilitasError = null;
    });

    try {
      final jenis = await _fasilitasService.ambilSemuaJenisFasilitas();
      final existing =
          await _fasilitasService.ambilFasilitasByKamar(widget.kamar.id);

      if (!mounted) return;

      final existingIds = <int>[];
      for (final row in existing) {
        if (!existingIds.contains(row.jenisFasilitasId)) {
          existingIds.add(row.jenisFasilitasId);
        }
      }

      setState(() {
        _daftarJenisFasilitas = jenis;
        _selectedJenisIds
          ..clear()
          ..addAll(existingIds);
        _isLoadingFasilitas = false;
        _fasilitasLoaded = true;
        _dropdownResetKey++;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingFasilitas = false;
        _fasilitasError = e.toString();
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
          kostaraTr(
            'Fasilitas "${hasil.namaFasilitas}" berhasil ditambahkan.',
            'Facility "${hasil.namaFasilitas}" was added successfully.',
          ),
        ),
      ),
    );
  }

  String _namaJenisFasilitas(int id) {
    for (final jenis in _daftarJenisFasilitas) {
      if (jenis.id == id) return jenis.namaFasilitas;
    }
    return kostaraTr('Fasilitas #$id', 'Facility #$id');
  }

  String _formatErrorMessage(Object error) {
    if (error is PostgrestException) {
      final parts = <String>[error.message];
      if (error.details != null && error.details.toString().trim().isNotEmpty) {
        parts.add(error.details.toString().trim());
      }
      if (error.code != null && error.code!.trim().isNotEmpty) {
        parts.add('${kostaraTr('kode', 'code')}: ${error.code}');
      }
      return parts.join(' — ');
    }
    if (error is StorageException) {
      final code = error.statusCode;
      if (code != null && code.trim().isNotEmpty) {
        return '${error.message} (status: $code)';
      }
      return error.message;
    }
    final text = error.toString();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length);
    }
    return text;
  }

  Future<void> _pilihFoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoBaruBytes = bytes;
        _fotoBaruName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Gagal memilih foto: ${_formatErrorMessage(e)}',
              'Failed to select photo: ${_formatErrorMessage(e)}',
            ),
          ),
        ),
      );
    }
  }

  Future<void> simpanPerubahan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    var tahapId = 'memvalidasi data kamar';
    var tahapEn = 'validating room data';
    try {
      final harga = double.tryParse(
        hargaController.text
            .trim()
            .replaceAll('.', '')
            .replaceAll(',', '')
            .replaceAll(' ', ''),
      );

      if (harga == null || !harga.isFinite || harga < 0) {
        throw Exception(
          kostaraTr('Harga sewa tidak valid.', 'Invalid rental price.'),
        );
      }

      String? fotoUrl = widget.kamar.fotoUrl;
      if (_fotoBaruBytes != null) {
        tahapId = 'mengunggah foto kamar';
        tahapEn = 'uploading room photo';
        fotoUrl = await _service.uploadFotoKamarBytes(
          bytes: _fotoBaruBytes!,
          kosId: widget.kamar.kosId,
          fileName: _fotoBaruName,
        );
      }

      final kamarBaru = SupabaseKamarModel(
        id: widget.kamar.id,
        kosId: widget.kamar.kosId,
        nomorKamar: nomorController.text.trim(),
        tipeKamar: tipeKamar,
        hargaSewaBulanan: harga,
        deskripsi: deskripsiController.text.trim().isEmpty
            ? null
            : deskripsiController.text.trim(),
        fotoUrl: fotoUrl,
        dibuatPada: widget.kamar.dibuatPada,
        diperbaruiPada: widget.kamar.diperbaruiPada,
      );

      tahapId = 'menyimpan perubahan data kamar';
      tahapEn = 'saving room changes';
      await _service.ubahKamar(kamarBaru);

      if (_fasilitasLoaded) {
        tahapId = 'menyimpan fasilitas kamar';
        tahapEn = 'saving room facilities';
        await _fasilitasService.simpanFasilitasUntukKamar(
          kamarId: widget.kamar.id,
          jenisFasilitasIds: List<int>.from(_selectedJenisIds),
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Data kamar berhasil diperbarui.',
              'Room data updated successfully.',
            ),
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: KostaraFormColors.danger,
          duration: const Duration(seconds: 6),
          content: Text(
            kostaraTr(
              'Gagal $tahapId: ${_formatErrorMessage(e)}',
              'Failed while $tahapEn: ${_formatErrorMessage(e)}',
            ),
          ),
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

  bool get _hasAnyPhoto =>
      _fotoBaruBytes != null || (widget.kamar.fotoUrl?.isNotEmpty ?? false);

  Widget _buildPreviewFoto() {
    if (_fotoBaruBytes != null) {
      return Image.memory(_fotoBaruBytes!, fit: BoxFit.cover);
    }
    if (widget.kamar.fotoUrl != null && widget.kamar.fotoUrl!.isNotEmpty) {
      return Image.network(
        widget.kamar.fotoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholderFoto(),
      );
    }
    return _buildPlaceholderFoto();
  }

  Widget _buildPlaceholderFoto() {
    return Column(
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
        Text(
          context.tr('Tambah Foto Kamar', 'Add Room Photo'),
          style: const TextStyle(
            color: KostaraFormColors.primaryText,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          context.tr(
            'Ketuk untuk memilih dari galeri',
            'Tap to choose from gallery',
          ),
          style: const TextStyle(
            color: KostaraFormColors.mutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KostaraFormColors.background,
      bottomNavigationBar: KostaraFormBottomBar(
        primaryLabel: context.tr('Simpan Perubahan', 'Save Changes'),
        isLoading: isSaving,
        onPrimaryPressed: simpanPerubahan,
      ),
      body: Column(
        children: [
          KostaraFormHeader(
            title: context.tr('Edit Kamar', 'Edit Room'),
            subtitle: context.tr(
              'Perbarui detail, foto, dan fasilitas kamar',
              'Update room details, photo, and facilities',
            ),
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
      title: context.tr('Foto Kamar', 'Room Photo'),
      trailing: _fotoBaruBytes != null
          ? Text(
              context.tr('Foto Baru', 'New Photo'),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: KostaraFormColors.brandAmber,
              ),
            )
          : Text(
              context.tr('Opsional', 'Optional'),
              style: const TextStyle(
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildPreviewFoto(),
                if (_hasAnyPhoto)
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.photo_camera_outlined,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            context.tr('Ganti Foto', 'Change Photo'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_fotoBaruBytes != null)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: GestureDetector(
                      onTap: isSaving
                          ? null
                          : () {
                              setState(() {
                                _fotoBaruBytes = null;
                                _fotoBaruName = null;
                              });
                            },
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInformasiCard() {
    return KostaraFormSectionCard(
      title: context.tr('Informasi Kamar', 'Room Information'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KostaraFieldLabel(context.tr('Nomor Kamar', 'Room Number')),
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
              hintText: context.tr('Contoh: A05', 'Example: A05'),
              prefixIcon: Icons.meeting_room_outlined,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return kostaraTr(
                  'Nomor kamar wajib diisi.',
                  'Room number is required.',
                );
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          KostaraFieldLabel(context.tr('Tipe Kamar', 'Room Type')),
          const SizedBox(height: 8),
          KostaraPillSelector<String>(
            options: _tipeOptions,
            selected: tipeKamar,
            enabled: !isSaving,
            labelBuilder: (value) => value.toLowerCase() == 'standar'
                ? context.tr('Standar', 'Standard')
                : value,
            onSelected: (value) {
              setState(() => tipeKamar = value);
            },
          ),
          const SizedBox(height: 16),
          KostaraFieldLabel(context.tr('Harga Sewa Bulanan', 'Monthly Rent')),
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
              hintText: context.tr('Contoh: 1000000', 'Example: 1000000'),
              prefixText: 'Rp ',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return kostaraTr(
                  'Harga sewa wajib diisi.',
                  'Rental price is required.',
                );
              }
              final harga = double.tryParse(
                value
                    .trim()
                    .replaceAll('.', '')
                    .replaceAll(',', '')
                    .replaceAll(' ', ''),
              );
              if (harga == null || harga < 0) {
                return kostaraTr(
                  'Masukkan harga yang valid.',
                  'Enter a valid price.',
                );
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          KostaraFieldLabel(
            context.tr('Deskripsi', 'Description'),
            optional: true,
          ),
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
              hintText: context.tr(
                'Contoh: Kamar standar dengan fasilitas dasar',
                'Example: Standard room with basic facilities',
              ),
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

    final canAddNew = !isSaving && !_isLoadingFasilitas && _fasilitasLoaded;

    return KostaraFormSectionCard(
      title: context.tr('Fasilitas Kamar', 'Room Facilities'),
      trailing: Opacity(
        opacity: canAddNew ? 1.0 : 0.45,
        child: KostaraPressable(
          enabled: canAddNew,
          pressedScale: 0.95,
          child: GestureDetector(
            onTap: canAddNew ? _tambahJenisBaru : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: KostaraFormColors.pillUnselected,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.add_rounded,
                    size: 15,
                    color: KostaraFormColors.brandBrown,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.tr('Tambah Baru', 'Add New'),
                    style: const TextStyle(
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
                      context.tr(
                        'Gagal memuat fasilitas kamar: $_fasilitasError',
                        'Failed to load room facilities: $_fasilitasError',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: KostaraFormColors.danger,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadFasilitas,
                    style: TextButton.styleFrom(
                      foregroundColor: KostaraFormColors.brandBrown,
                    ),
                    child: Text(
                      context.tr('Coba Lagi', 'Try Again'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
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
                  key: ValueKey('edit_kamar_fasilitas_$_dropdownResetKey'),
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
                            ? context.tr(
                                'Belum ada fasilitas terdaftar',
                                'No facilities registered yet',
                              )
                            : context.tr(
                                'Semua fasilitas sudah dipilih',
                                'All facilities selected',
                              ))
                        : context.tr(
                            'Pilih fasilitas dari daftar',
                            'Select facility from list',
                          ),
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
              Text(
                context.tr(
                  'Belum ada fasilitas dipilih (opsional).',
                  'No facilities selected yet (optional).',
                ),
                style: const TextStyle(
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
