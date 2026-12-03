import 'package:flutter/material.dart';
import 'package:kostara/config/app_locale.dart';

import '../../data/services/fasilitas_kamar_service.dart';
import '../../domain/models/jenis_fasilitas_model.dart';
import '../core/ui/kostara_confirm_dialog.dart';
import '../core/ui/kostara_form_kit.dart';

class FasilitasKamarPage extends StatefulWidget {
  const FasilitasKamarPage({super.key});

  @override
  State<FasilitasKamarPage> createState() => _FasilitasKamarPageState();
}

class _FasilitasKamarPageState extends State<FasilitasKamarPage> {
  final FasilitasKamarService _service = FasilitasKamarService();
  final TextEditingController _searchController = TextEditingController();

  List<JenisFasilitasModel> _daftarFasilitas = [];
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<JenisFasilitasModel> get _filteredFasilitas {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return _daftarFasilitas;
    }

    return _daftarFasilitas.where((item) {
      final nama = item.namaFasilitas.toLowerCase();
      final deskripsi = (item.deskripsi ?? '').toLowerCase();
      return nama.contains(query) || deskripsi.contains(query);
    }).toList();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _service.ambilSemuaJenisFasilitas();
      if (!mounted) return;

      setState(() {
        _daftarFasilitas = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = _cleanError(e);
      });
    }
  }

  String _cleanError(Object error) {
    final raw = error.toString();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw;
  }

  IconData _iconUntukFasilitas(String nama) {
    final lower = nama.toLowerCase();
    if (lower.contains('ac') || lower.contains('pendingin')) {
      return Icons.ac_unit_rounded;
    }
    if (lower.contains('wifi') || lower.contains('internet')) {
      return Icons.wifi_rounded;
    }
    if (lower.contains('kasur') ||
        lower.contains('ranjang') ||
        lower.contains('tempat tidur') ||
        lower.contains('bed')) {
      return Icons.bed_rounded;
    }
    if (lower.contains('kamar mandi') ||
        lower.contains('bathroom') ||
        lower.contains('shower') ||
        lower.contains('toilet') ||
        lower.contains('wc')) {
      return Icons.bathtub_outlined;
    }
    if (lower.contains('tv') || lower.contains('televisi')) {
      return Icons.tv_rounded;
    }
    if (lower.contains('meja') ||
        lower.contains('belajar') ||
        lower.contains('kerja') ||
        lower.contains('desk') ||
        lower.contains('table')) {
      return Icons.desk_rounded;
    }
    if (lower.contains('lemari') ||
        lower.contains('rak') ||
        lower.contains('pakaian') ||
        lower.contains('wardrobe') ||
        lower.contains('closet')) {
      return Icons.door_sliding_outlined;
    }
    if (lower.contains('kipas') || lower.contains('fan')) {
      return Icons.air_rounded;
    }
    if (lower.contains('kulkas') ||
        lower.contains('fridge') ||
        lower.contains('refrigerator')) {
      return Icons.kitchen_rounded;
    }
    if (lower.contains('parkir') ||
        lower.contains('parking') ||
        lower.contains('motor') ||
        lower.contains('mobil')) {
      return Icons.local_parking_rounded;
    }
    if (lower.contains('dapur') ||
        lower.contains('kompor') ||
        lower.contains('kitchen')) {
      return Icons.soup_kitchen_outlined;
    }
    return Icons.chair_alt_rounded;
  }

  Future<void> _bukaTambahFasilitas() async {
    final hasil = await showTambahEditFasilitasSheet(
      context: context,
      service: _service,
    );

    if (!mounted || hasil == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          kostaraTr(
            'Fasilitas "${hasil.namaFasilitas}" berhasil ditambahkan.',
            'Facility "${hasil.namaFasilitas}" was added successfully.',
          ),
        ),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );

    await _loadData();
  }

  Future<void> _bukaEditFasilitas(JenisFasilitasModel item) async {
    final hasil = await showTambahEditFasilitasSheet(
      context: context,
      service: _service,
      initialData: item,
    );

    if (!mounted || hasil == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          kostaraTr(
            'Fasilitas "${hasil.namaFasilitas}" berhasil diperbarui.',
            'Facility "${hasil.namaFasilitas}" was updated successfully.',
          ),
        ),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );

    await _loadData();
  }

  Future<void> _hapusFasilitas(JenisFasilitasModel item) async {
    final konfirmasi = await showKostaraConfirmDialog(
      context: context,
      title: kostaraTr('Hapus Fasilitas?', 'Delete Facility?'),
      message: kostaraTr(
        'Fasilitas "${item.namaFasilitas}" akan dihapus dari daftar master dan tidak tersedia untuk kamar baru.',
        'Facility "${item.namaFasilitas}" will be removed from the master list and will no longer be available for new rooms.',
      ),
      confirmLabel: kostaraTr('Hapus', 'Delete'),
      cancelLabel: kostaraTr('Batal', 'Cancel'),
      tone: KostaraDialogTone.destructive,
    );

    if (konfirmasi != true) return;

    try {
      await _service.hapusJenisFasilitas(item.id);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Fasilitas "${item.namaFasilitas}" berhasil dihapus.',
              'Facility "${item.namaFasilitas}" was deleted successfully.',
            ),
          ),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );

      await _loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_cleanError(e)),
          backgroundColor: const Color(0xFFB3261E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8D8),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 140,
      child: Stack(
        children: [
          Container(
            height: 115,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF753924),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
          ),
          Positioned(
            top: -30,
            right: -20,
            child: Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(
                color: Color(0xFFF7A61E),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            top: 45,
            left: 16,
            right: 16,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr('Daftar Fasilitas', 'Facilities List'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          color: Color(0xFF333333),
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) {
                              setState(() => _searchQuery = value);
                            },
                            decoration: InputDecoration(
                              hintText: context.tr(
                                'Cari nama atau deskripsi fasilitas',
                                'Search facility name or description',
                              ),
                              hintStyle: const TextStyle(
                                color: Color(0xFF888888),
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            child: const Icon(
                              Icons.close,
                              size: 18,
                              color: Color(0xFF888888),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: context.tr('Tambah Fasilitas', 'Add Facility'),
                  child: Material(
                    color: const Color(0xFFFFB22C),
                    borderRadius: BorderRadius.circular(12),
                    elevation: 2,
                    shadowColor: Colors.black26,
                    child: InkWell(
                      onTap: _bukaTambahFasilitas,
                      borderRadius: BorderRadius.circular(12),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.add,
                          color: Color(0xFF5A2A06),
                          size: 26,
                        ),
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

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF753924)),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 56,
                color: Color(0xFFB3261E),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(
                  'Gagal mengambil daftar fasilitas.\n\n$_errorMessage',
                  'Failed to load facilities list.\n\n$_errorMessage',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF333333)),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('Coba Lagi', 'Try Again')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF753924),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_daftarFasilitas.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadData,
        color: const Color(0xFF753924),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
          children: [
            const Icon(
              Icons.chair_alt_rounded,
              size: 72,
              color: Color(0xFFB57514),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(
                'Belum ada fasilitas terdaftar.',
                'No facilities registered yet.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF753924),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Tambahkan fasilitas di sini agar otomatis tersedia di dropdown saat menambah atau mengedit kamar.',
                'Add facilities here so they are automatically available in the dropdown when adding or editing rooms.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton.icon(
                onPressed: _bukaTambahFasilitas,
                icon: const Icon(Icons.add),
                label: Text(
                  context.tr('Tambah Fasilitas', 'Add Facility'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFB22C),
                  foregroundColor: const Color(0xFF5A2A06),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final filtered = _filteredFasilitas;

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 56,
                color: Color(0xFFB57514),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(
                  'Fasilitas "$_searchQuery" tidak ditemukan.',
                  'Facility "$_searchQuery" not found.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF753924),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF753924),
                ),
                child: Text(context.tr('Reset Pencarian', 'Reset Search')),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: const Color(0xFF753924),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final item = filtered[index];
          final deskripsiText = (item.deskripsi ?? '').trim();
          final subtitle = deskripsiText.isNotEmpty
              ? deskripsiText
              : context.tr(
                  'Tersedia untuk dipilih saat tambah/edit kamar',
                  'Available to select when adding or editing rooms',
                );

          return Card(
            color: Colors.white,
            elevation: 1.5,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFEDE0C8)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9A8),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _iconUntukFasilitas(item.namaFasilitas),
                      color: const Color(0xFF753924),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.namaFasilitas,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF753924),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: deskripsiText.isNotEmpty
                                ? Colors.black87
                                : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: context.tr('Edit Fasilitas', 'Edit Facility'),
                    onPressed: () => _bukaEditFasilitas(item),
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Color(0xFF753924),
                      size: 21,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    tooltip: context.tr('Hapus Fasilitas', 'Delete Facility'),
                    onPressed: () => _hapusFasilitas(item),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Color(0xFFB3261E),
                      size: 21,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
