import 'package:flutter/material.dart';

import '../../data/services/maintenance_service.dart';
import '../../domain/models/supabase_kamar_model.dart';
import '../../domain/models/supabase_maintenance_model.dart';

import 'tambah_maintenance_page.dart';
import '../fasilitas_kamar/edit_maintenance_page.dart';

class MaintenancePage extends StatefulWidget {
  const MaintenancePage({
    super.key,
  });

  @override
  State<MaintenancePage> createState() =>
      _MaintenancePageState();
}

class _MaintenancePageState
    extends State<MaintenancePage> {
  final MaintenanceService _service =
  MaintenanceService();

  bool _isLoading = true;
  String? _errorMessage;

  List<SupabaseMaintenanceModel>
  _daftarMaintenance = [];

  List<SupabaseKamarModel>
  _daftarKamar = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _service.ambilSemuaMaintenance(),
        _service.getKamar(),
      ]);

      final maintenance = results[0] as List<SupabaseMaintenanceModel>;
      final kamar = results[1] as List<SupabaseKamarModel>;
      final kamarIdsMilikSendiri = kamar.map((k) => k.id).toSet();
      final maintenanceMilikSendiri = maintenance
          .where((m) => kamarIdsMilikSendiri.contains(m.kamarId))
          .toList();

      if (!mounted) return;

      setState(() {
        _daftarMaintenance = maintenanceMilikSendiri;
        _daftarKamar = kamar;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
        'Gagal mengambil data maintenance: $e';
      });
    }
  }

  String namaKamar(String kamarId) {
    for (final kamar in _daftarKamar) {
      if (kamar.id == kamarId) {
        final nomor = kamar.nomorKamar.trim();
        if (nomor.toLowerCase().startsWith('kamar')) {
          return nomor;
        }
        return 'Kamar $nomor';
      }
    }

    return 'Kamar tidak diketahui';
  }

  Future<void> _tambahMaintenance() async {
    final result =
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
        const TambahMaintenancePage(),
      ),
    );

    if (!mounted) return;
    if (result == true) {
      await _loadData();
    }
  }

  Future<void> _editMaintenance(
      SupabaseMaintenanceModel maintenance,
      ) async {
    final result =
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditMaintenancePage(
              maintenance: maintenance,
            ),
      ),
    );

    if (!mounted) return;
    if (result == true) {
      await _loadData();
    }
  }

  Future<void> _hapusMaintenance(
      String id,
      ) async {
    final konfirmasi =
    await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Hapus Maintenance',
          ),
          content: const Text(
            'Apakah data maintenance ini ingin dihapus?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(
                    context,
                    false,
                  ),
              child: const Text(
                'Batal',
              ),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(
                    context,
                    true,
                  ),
              child: const Text(
                'Hapus',
              ),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true) {
      return;
    }

    try {
      await _service
          .hapusMaintenance(id);

      if (!mounted) return;
      await _loadData();
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Data maintenance berhasil dihapus.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menghapus data: $e',
          ),
        ),
      );
    }
  }

  String statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'terjadwal':
        return 'Terjadwal';

      case 'proses':
        return 'Proses';

      case 'selesai':
        return 'Selesai';

      case 'dibatalkan':
        return 'Dibatalkan';

      default:
        return status;
    }
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
        return Colors.green;

      case 'proses':
        return Colors.orange;

      case 'dibatalkan':
        return Colors.red;

      default:
        return Colors.blue;
    }
  }

  String formatTanggal(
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

  void _lihatFotoVerifikasi(String url, String judul) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat foto verifikasi.',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  judul,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Jadwal Maintenance',
        ),
      ),
      floatingActionButton:
      FloatingActionButton.extended(
        onPressed:
        _tambahMaintenance,
        icon: const Icon(
          Icons.add,
        ),
        label: const Text(
          'Tambah',
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child:
        CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding:
          const EdgeInsets.all(20),
          child: Column(
            mainAxisSize:
            MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 50,
              ),
              const SizedBox(
                height: 12,
              ),
              Text(
                _errorMessage!,
                textAlign:
                TextAlign.center,
              ),
              const SizedBox(
                height: 16,
              ),
              ElevatedButton(
                onPressed:
                _loadData,
                child:
                const Text(
                  'Coba Lagi',
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_daftarMaintenance.isEmpty) {
      return RefreshIndicator(
        onRefresh:
        _loadData,
        child: ListView(
          children: const [
            SizedBox(
              height: 180,
            ),
            Icon(
              Icons.build_outlined,
              size: 60,
            ),
            SizedBox(
              height: 16,
            ),
            Center(
              child: Text(
                'Belum ada jadwal maintenance.',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh:
      _loadData,
      child: ListView.builder(
        padding:
        const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          100,
        ),
        itemCount:
        _daftarMaintenance.length,
        itemBuilder:
            (context, index) {
          final item =
          _daftarMaintenance[index];

          return Card(
            margin:
            const EdgeInsets.only(
              bottom: 12,
            ),
            child: Padding(
              padding:
              const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          namaKamar(
                            item.kamarId,
                          ),
                          style:
                          const TextStyle(
                            fontSize: 18,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding:
                        const EdgeInsets
                            .symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration:
                        BoxDecoration(
                          color:
                          statusColor(
                            item.status,
                          ).withValues(
                            alpha: 0.12,
                          ),
                          borderRadius:
                          BorderRadius
                              .circular(
                            20,
                          ),
                        ),
                        child: Text(
                          statusLabel(
                            item.status,
                          ),
                          style: TextStyle(
                            color:
                            statusColor(
                              item.status,
                            ),
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  Text(
                    'Jenis perawatan: ${item.jenisPerawatan}',
                  ),

                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    'Tanggal: ${formatTanggal(item.tanggalPerawatan)}',
                  ),

                  if (item.teknisi !=
                      null &&
                      item.teknisi!
                          .trim()
                          .isNotEmpty) ...[
                    const SizedBox(
                      height: 6,
                    ),
                    Text(
                      'Teknisi: ${item.teknisi}',
                    ),
                  ],

                  if (item.catatan != null &&
                      item.catatan!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Catatan: ${item.catatan}'),
                  ],

                  if (item.fotoUrl != null &&
                      item.fotoUrl!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => _lihatFotoVerifikasi(
                        item.fotoUrl!,
                        'Bukti Selesai • ${namaKamar(item.kamarId)}',
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              item.fotoUrl!,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                height: 80,
                                color: Colors.grey.shade200,
                                alignment: Alignment.center,
                                child: const Text(
                                  'Foto verifikasi tidak dapat dimuat',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            top: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade700,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Foto Verifikasi',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.zoom_in_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed:
                            () =>
                            _editMaintenance(
                              item,
                            ),
                        icon:
                        const Icon(
                          Icons.edit,
                        ),
                        label:
                        const Text(
                          'Edit',
                        ),
                      ),
                      TextButton.icon(
                        onPressed:
                            () =>
                            _hapusMaintenance(
                              item.id,
                            ),
                        icon:
                        const Icon(
                          Icons.delete,
                        ),
                        label:
                        const Text(
                          'Hapus',
                        ),
                      ),
                    ],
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