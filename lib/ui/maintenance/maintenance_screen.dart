import 'package:flutter/material.dart';

import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';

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
  static const Color _background = Color(0xFFFFF7D4);
  static const Color _cardCream = Color(0xFFFFFBF3);
  static const Color _cardBorder = Color(0xFFDEC9A4);
  static const Color _primaryText = Color(0xFF4C3D3D);
  static const Color _mutedText = Color(0xFF7D6A58);
  static const Color _accentBrown = Color(0xFF854836);

  static const List<String> _filters = [
    'Semua',
    'terjadwal',
    'proses',
    'selesai',
    'dibatalkan',
  ];

  final MaintenanceService _service = MaintenanceService();

  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'Semua';

  List<SupabaseMaintenanceModel> _daftarMaintenance = [];
  List<SupabaseKamarModel> _daftarKamar = [];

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
        return const Color(0xFF1F7A45);

      case 'proses':
        return const Color(0xFFC06A00);

      case 'dibatalkan':
        return const Color(0xFFB42318);

      default:
        return const Color(0xFF2563EB);
    }
  }

  Color statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
        return const Color(0xFFD9F3DF);

      case 'proses':
        return const Color(0xFFFFEED2);

      case 'dibatalkan':
        return const Color(0xFFFDE2E2);

      default:
        return const Color(0xFFDBEAFE);
    }
  }

  IconData statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
        return Icons.check_circle_rounded;

      case 'proses':
        return Icons.handyman_rounded;

      case 'dibatalkan':
        return Icons.cancel_rounded;

      default:
        return Icons.schedule_rounded;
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
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final filtered = _selectedFilter == 'Semua'
        ? _daftarMaintenance
        : _daftarMaintenance
              .where((m) => m.status.toLowerCase() == _selectedFilter)
              .toList();

    return Scaffold(
      backgroundColor: _background,
      floatingActionButton: KostaraPressable(
        pressedScale: 0.96,
        child: FloatingActionButton.extended(
          onPressed: _tambahMaintenance,
          backgroundColor: _accentBrown,
          foregroundColor: Colors.white,
          elevation: 3,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Tambah',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFB22C), Color(0xFF854836)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF854836).withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: EdgeInsets.only(
              top: statusBarHeight + 10,
              left: 12,
              right: 16,
              bottom: 18,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Jadwal Maintenance',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_daftarMaintenance.length} jadwal perawatan kos',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _loadData,
                  tooltip: 'Muat ulang',
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: _filters.map((filter) {
                final selected = _selectedFilter == filter;
                final count = filter == 'Semua'
                    ? _daftarMaintenance.length
                    : _daftarMaintenance
                          .where((m) => m.status.toLowerCase() == filter)
                          .length;
                final label = filter == 'Semua'
                    ? 'Semua'
                    : statusLabel(filter);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: KostaraPressable(
                    pressedScale: 0.96,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedFilter = filter),
                      child: AnimatedContainer(
                        duration: KostaraMotion.resolveDuration(
                          context,
                          const Duration(milliseconds: 180),
                        ),
                        curve: KostaraMotion.standard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? _accentBrown
                              : const Color(0xFFFFF0D4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$label ($count)',
                          style: TextStyle(
                            color: selected ? Colors.white : _primaryText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildBody(filtered)),
        ],
      ),
    );
  }

  Widget _buildInfoLine({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: _mutedText),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                color: _primaryText,
                fontSize: 13,
                height: 1.35,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    color: _mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(List<SupabaseMaintenanceModel> list) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _accentBrown),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 50,
                color: Color(0xFFB42318),
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _primaryText),
              ),
              const SizedBox(height: 16),
              KostaraPressable(
                child: ElevatedButton(
                  onPressed: _loadData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentBrown,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Coba Lagi'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (list.isEmpty) {
      return RefreshIndicator(
        color: _accentBrown,
        backgroundColor: _cardCream,
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: [
            const SizedBox(height: 120),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0D4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _cardBorder),
                ),
                child: const Icon(
                  Icons.handyman_outlined,
                  size: 36,
                  color: _accentBrown,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _selectedFilter == 'Semua'
                  ? 'Belum ada jadwal maintenance'
                  : 'Belum ada maintenance berstatus ${statusLabel(_selectedFilter)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _primaryText,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ketuk tombol Tambah untuk membuat jadwal perawatan baru.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _mutedText, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _accentBrown,
      backgroundColor: _cardCream,
      onRefresh: _loadData,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final item = list[index];
          final sColor = statusColor(item.status);
          final sBg = statusBgColor(item.status);
          final sIcon = statusIcon(item.status);
          final tintTop = Color.lerp(const Color(0xFFFFFDF9), sColor, 0.04)!;
          final tintBottom = Color.lerp(const Color(0xFFFFF8EC), sColor, 0.13)!;

          return Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF9),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: _cardBorder.withValues(alpha: 0.65),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6E4110).withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tintTop, tintBottom],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.meeting_room_rounded,
                                      size: 15,
                                      color: sColor,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      namaKamar(item.kamarId).toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.7,
                                        color: sColor,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    statusLabel(item.status),
                                    style: TextStyle(
                                      color: sColor,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.jenisPerawatan,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF2F221C),
                                height: 1.28,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildInfoLine(
                              icon: Icons.calendar_today_rounded,
                              label: 'Tanggal',
                              value: formatTanggal(item.tanggalPerawatan),
                            ),
                            if (item.teknisi != null &&
                                item.teknisi!.trim().isNotEmpty) ...[
                              const SizedBox(height: 5),
                              _buildInfoLine(
                                icon: Icons.engineering_rounded,
                                label: 'Teknisi',
                                value: item.teknisi!.trim(),
                              ),
                            ],
                            if (item.catatan != null &&
                                item.catatan!.trim().isNotEmpty) ...[
                              const SizedBox(height: 5),
                              _buildInfoLine(
                                icon: Icons.notes_rounded,
                                label: 'Catatan',
                                value: item.catatan!.trim(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Medali lingkaran putih mengambang di kanan
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: sColor.withValues(alpha: 0.16),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: sColor.withValues(alpha: 0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(sIcon, color: sColor, size: 25),
                      ),
                    ],
                  ),
                  if (item.fotoUrl != null &&
                      item.fotoUrl!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    KostaraPressable(
                      pressedScale: 0.98,
                      child: GestureDetector(
                        onTap: () => _lihatFotoVerifikasi(
                          item.fotoUrl!,
                          'Bukti Selesai • ${namaKamar(item.kamarId)}',
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 2,
                            ),
                          ),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(
                                  item.fotoUrl!,
                                  height: 150,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    height: 80,
                                    color: const Color(0xFFF3E7CF),
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'Foto verifikasi tidak dapat dimuat',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _mutedText,
                                      ),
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
                                    color: const Color(0xFF1F7A45),
                                    borderRadius: BorderRadius.circular(10),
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
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      KostaraPressable(
                        pressedScale: 0.96,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _editMaintenance(item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 15,
                                    color: _accentBrown,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _accentBrown,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      KostaraPressable(
                        pressedScale: 0.96,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _hapusMaintenance(item.id),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 15,
                                    color: Color(0xFFB42318),
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Hapus',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB42318),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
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