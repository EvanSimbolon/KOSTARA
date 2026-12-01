import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:belajar_dart/data/services/fasilitas_kamar_service.dart';
import 'package:belajar_dart/data/services/kamar_service.dart';
import 'package:belajar_dart/domain/models/jenis_fasilitas_model.dart';
import 'package:belajar_dart/domain/models/supabase_kamar_model.dart';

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
    final hasil = await showDialog<JenisFasilitasModel>(
      context: context,
      builder: (_) =>
          _TambahJenisFasilitasDialog(service: _fasilitasService),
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
      backgroundColor: const Color(0xFFFFF8D8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF753924),
        foregroundColor: Colors.white,
        title: const Text(
          'Tambah Kamar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Informasi Kamar',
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
                child: _fotoDipilih != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_fotoDipilih!, fit: BoxFit.cover),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                onPressed: () =>
                                    setState(() => _fotoDipilih = null),
                              ),
                            ),
                          ),
                        ],
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 36,
                            color: Color(0xFF753924),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Ketuk untuk tambah foto kamar',
                            style: TextStyle(
                              color: Color(0xFF753924),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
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
                    onPressed: isSaving ? null : simpanKamar,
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
                            'Simpan',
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
                  onPressed: _loadJenisFasilitas,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          )
        else ...[
          DropdownButtonFormField<int>(
            key: ValueKey('tambah_kamar_fasilitas_$_dropdownResetKey'),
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

class _TambahJenisFasilitasDialog extends StatefulWidget {
  final FasilitasKamarService service;

  const _TambahJenisFasilitasDialog({required this.service});

  @override
  State<_TambahJenisFasilitasDialog> createState() =>
      _TambahJenisFasilitasDialogState();
}

class _TambahJenisFasilitasDialogState
    extends State<_TambahJenisFasilitasDialog> {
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
