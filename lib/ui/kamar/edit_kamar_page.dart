import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:belajar_dart/data/services/fasilitas_kamar_service.dart';
import 'package:belajar_dart/data/services/kamar_service.dart';
import 'package:belajar_dart/domain/models/jenis_fasilitas_model.dart';
import 'package:belajar_dart/domain/models/supabase_kamar_model.dart';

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
  File? _fotoBaru;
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
        _fasilitasError = 'Gagal memuat fasilitas kamar: $e';
      });
    }
  }

  Future<void> _tambahJenisBaru() async {
    final hasil = await showDialog<JenisFasilitasModel>(
      context: context,
      builder: (_) =>
          _TambahJenisFasilitasEditDialog(service: _fasilitasService),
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
        setState(() => _fotoBaru = File(picked.path));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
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

    try {
      final harga = double.tryParse(
        hargaController.text.replaceAll('.', '').replaceAll(',', ''),
      );

      if (harga == null) {
        throw Exception('Harga sewa tidak valid.');
      }

      String? fotoUrl = widget.kamar.fotoUrl;
      if (_fotoBaru != null) {
        fotoUrl = await _service.uploadFotoKamar(_fotoBaru!, widget.kamar.kosId);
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

      await _service.ubahKamar(kamarBaru);

      if (_fasilitasLoaded) {
        await _fasilitasService.simpanFasilitasUntukKamar(
          kamarId: widget.kamar.id,
          jenisFasilitasIds: List<int>.from(_selectedJenisIds),
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data kamar berhasil diperbarui.'),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui kamar: $e'),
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

  Widget _buildPreviewFoto() {
    if (_fotoBaru != null) {
      return Image.file(_fotoBaru!, fit: BoxFit.cover);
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
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_a_photo_outlined,
          size: 36,
          color: Color(0xFF753924),
        ),
        SizedBox(height: 8),
        Text(
          'Ketuk untuk ubah/tambah foto kamar',
          style: TextStyle(
            color: Color(0xFF753924),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8D8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF753924),
        foregroundColor: Colors.white,
        title: const Text(
          'Edit Kamar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Edit Informasi Kamar',
              style: TextStyle(
                color: Color(0xFF753924),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            // FOTO KAMAR
            const Text(
              'Foto Kamar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: isSaving ? null : _pilihFoto,
              child: Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDEC9A4)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildPreviewFoto(),
                    if (_fotoBaru != null ||
                        (widget.kamar.fotoUrl?.isNotEmpty ?? false))
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Ganti Foto',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // NOMOR KAMAR
            const Text(
              'Nomor Kamar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: nomorController,
              decoration: InputDecoration(
                hintText: 'Contoh: A05',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nomor kamar wajib diisi.';
                }
                return null;
              },
            ),

            const SizedBox(height: 18),

            // TIPE KAMAR
            const Text(
              'Tipe Kamar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: tipeKamar,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _tipeOptions
                  .map(
                    (tipe) => DropdownMenuItem(value: tipe, child: Text(tipe)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => tipeKamar = value);
                }
              },
            ),

            const SizedBox(height: 18),

            // HARGA
            const Text(
              'Harga Sewa Bulanan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: hargaController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Contoh: 1000000',
                prefixText: 'Rp ',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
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

            const SizedBox(height: 18),

            // DESKRIPSI
            const Text(
              'Deskripsi',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: deskripsiController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Contoh: Kamar standar dengan fasilitas dasar',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // FASILITAS KAMAR
            _buildFasilitasSection(),

            const SizedBox(height: 30),

            // TOMBOL
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF753924),
                      side: const BorderSide(color: Color(0xFF753924)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isSaving ? null : simpanPerubahan,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB22C),
                      foregroundColor: const Color(0xFF5A2A06),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Simpan Perubahan',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFasilitasSection() {
    final availableJenis = _daftarJenisFasilitas
        .where((j) => !_selectedJenisIds.contains(j.id))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Fasilitas Kamar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            TextButton.icon(
              onPressed: isSaving ? null : _tambahJenisBaru,
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text(
                'Tambah Baru',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF753924),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_isLoadingFasilitas)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(
              color: Color(0xFF753924),
              backgroundColor: Color(0xFFFFE9A8),
            ),
          )
        else if (_fasilitasError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFDEC9A4)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _fasilitasError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB3261E),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadFasilitas,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          )
        else ...[
          DropdownButtonFormField<int>(
            key: ValueKey('edit_kamar_fasilitas_$_dropdownResetKey'),
            initialValue: null,
            decoration: InputDecoration(
              hintText: availableJenis.isEmpty
                  ? (_daftarJenisFasilitas.isEmpty
                      ? 'Belum ada master fasilitas'
                      : 'Semua fasilitas sudah dipilih')
                  : 'Pilih fasilitas untuk ditambahkan',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            items: availableJenis
                .map(
                  (jenis) => DropdownMenuItem<int>(
                    value: jenis.id,
                    child: Text(jenis.namaFasilitas),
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
          const SizedBox(height: 10),
          if (_selectedJenisIds.isEmpty)
            const Text(
              'Belum ada fasilitas dipilih (opsional).',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _selectedJenisIds.map((jenisId) {
                return Chip(
                  label: Text(
                    _namaJenisFasilitas(jenisId),
                    style: const TextStyle(
                      color: Color(0xFF753924),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: const Color(0xFFFFE9A8),
                  side: const BorderSide(color: Color(0xFFDEC9A4)),
                  deleteIcon: const Icon(
                    Icons.close,
                    size: 18,
                    color: Color(0xFF753924),
                  ),
                  onDeleted: isSaving
                      ? null
                      : () {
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
    );
  }
}

class _TambahJenisFasilitasEditDialog extends StatefulWidget {
  final FasilitasKamarService service;

  const _TambahJenisFasilitasEditDialog({required this.service});

  @override
  State<_TambahJenisFasilitasEditDialog> createState() =>
      _TambahJenisFasilitasEditDialogState();
}

class _TambahJenisFasilitasEditDialogState
    extends State<_TambahJenisFasilitasEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _deskripsiController = TextEditingController();
  bool _isSaving = false;
  String? _errorText;

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final hasil = await widget.service.tambahJenisFasilitas(
        namaFasilitas: _namaController.text,
        deskripsi: _deskripsiController.text,
      );

      if (!mounted) return;
      Navigator.of(context).pop(hasil);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = 'Gagal menyimpan jenis fasilitas: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Tambah Jenis Fasilitas',
        style: TextStyle(
          color: Color(0xFF753924),
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _namaController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Fasilitas',
                  hintText: 'Contoh: AC, WiFi, Lemari',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama fasilitas wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiController,
                enabled: !_isSaving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (Opsional)',
                  hintText: 'Keterangan singkat fasilitas',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: const TextStyle(
                    color: Color(0xFFB3261E),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _simpan,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF753924),
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
