import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kostara/config/app_locale.dart';
import 'package:kostara/domain/models/penghuni.dart';
import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:kostara/ui/penghuni/view_models/penghuni_view_model.dart';

class data_penghuni extends StatelessWidget {
  const data_penghuni({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return const TenantDataScreen();
  }
}

class TenantDataScreen extends StatefulWidget {
  const TenantDataScreen({Key? key}) : super(key: key);

  @override
  State<TenantDataScreen> createState() => _TenantDataScreenState();
}

class _TenantDataScreenState extends State<TenantDataScreen> {
  final TextEditingController _searchController = TextEditingController();
  final PenghuniViewModel _viewModel = PenghuniViewModel();

  static const Map<String, String> _idToEnMonths = {
    'Januari': 'January',
    'Februari': 'February',
    'Maret': 'March',
    'April': 'April',
    'Mei': 'May',
    'Juni': 'June',
    'Juli': 'July',
    'Agustus': 'August',
    'September': 'September',
    'Oktober': 'October',
    'November': 'November',
    'Desember': 'December',
  };

  String _localizeErrorMessage(BuildContext context, String raw) {
    if (raw == 'Gagal memuat data penghuni.') {
      return context.tr(
        'Gagal memuat data penghuni.',
        'Failed to load tenant data.',
      );
    }
    return raw;
  }

  String _formatRoomDetails(BuildContext context, String raw) {
    var result = raw.replaceFirst(
      RegExp(r'^Kamar\b'),
      context.tr('Kamar', 'Room'),
    );
    final toEnglish = context.isEnglish;
    for (final entry in _idToEnMonths.entries) {
      if (toEnglish) {
        result = result.replaceAll(RegExp('\\b${entry.key}\\b'), entry.value);
      } else {
        result = result.replaceAll(RegExp('\\b${entry.value}\\b'), entry.key);
      }
    }
    return result;
  }

  String _formatStatus(BuildContext context, String raw) {
    return switch (raw.trim().toLowerCase()) {
      'aktif' => context.tr('Aktif', 'Active'),
      'tidak aktif' || 'nonaktif' => context.tr('Tidak Aktif', 'Inactive'),
      'menunggu_mulai' || 'menunggu mulai' =>
        context.tr('Menunggu Mulai', 'Pending Start'),
      'selesai' => context.tr('Selesai', 'Ended'),
      _ => raw,
    };
  }

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
    _viewModel.load();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredTenants = _viewModel.daftarPenghuni;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFC07F00),
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.pushNamed(context, AppRoutes.formPenghuni);
          if (mounted) _viewModel.load();
        },
        child: const Icon(Icons.person_add_alt_1),
      ),
      body: Column(
        children: [
          _buildHeader(context),
          const SizedBox(height: 8),
          Expanded(
            child: _viewModel.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF854836)),
                  )
                : _viewModel.errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _localizeErrorMessage(
                              context,
                              _viewModel.errorMessage!,
                            ),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              color: const Color(0xFFB3261E),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _viewModel.load,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: Text(context.tr('Coba Lagi', 'Try Again')),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _viewModel.load,
                    child: filteredTenants.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text(
                                  context.tr(
                                    'Tidak ada data penghuni aktif',
                                    'No active tenants found',
                                  ),
                                  style: GoogleFonts.inter(
                                    color: Colors.black54,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            itemCount: filteredTenants.length,
                            itemBuilder: (context, index) {
                              return _buildTenantCard(
                                context,
                                filteredTenants[index],
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        // Background Header Gradien Cokelat Keemasan dengan Sudut Bawah Melengkung
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(
            bottom: 16,
          ), // Ruang untuk pencarian melayang
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFFFB22C), // Brownish Orange Top (Sesuai Desain Asli)
                Color(0xFF854836), // Deeper Warm Brown Bottom
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          padding: EdgeInsets.only(
            top: statusBarHeight + 10,
            left: 12,
            right: 16,
            bottom: 86, // Jarak ekstra di bawah teks judul untuk search bar melayang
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
              Text(
                context.tr('Data Penghuni', 'Tenant Data'),
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        // Search Bar Melayang Menumpuk di Bawah Header
        Positioned(
          left: 16,
          right: 16,
          bottom: 25,
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6), // Warna krem sesuai gambar
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDEC9A4), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _viewModel.cari,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF222222),
              ),
              decoration: InputDecoration(
                hintText: context.tr(
                  'Cari Nama / Nomor Kamar',
                  'Search Name / Room Number',
                ),
                hintStyle: GoogleFonts.inter(
                  color: const Color(0xFF9E8E78),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Colors.black87,
                  size: 24,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _konfirmasiHapusPenghuni(Penghuni tenant) async {
    final yakin = await showKostaraConfirmDialog(
      context: context,
      title: kostaraTr('Hapus Penghuni?', 'Remove Tenant?'),
      message: kostaraTr(
        'Data penghuni ${tenant.nama} akan dinonaktifkan dan dihapus secara permanen dari daftar penghuni.',
        'Tenant data for ${tenant.nama} will be deactivated and permanently removed from the tenant list.',
      ),
      confirmLabel: kostaraTr('Hapus', 'Delete'),
      cancelLabel: kostaraTr('Batal', 'Cancel'),
      tone: KostaraDialogTone.destructive,
    );
    if (yakin != true) return;

    final berhasil = await _viewModel.hapusPenghuni(tenant);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          berhasil
              ? kostaraTr(
                  '${tenant.nama} berhasil dihapus dari daftar penghuni',
                  '${tenant.nama} has been removed from the tenant list',
                )
              : kostaraTr(
                  'Gagal menghapus penghuni. Pastikan migrasi database sudah dijalankan.',
                  'Failed to remove tenant. Please ensure database migrations have been applied.',
                ),
        ),
      ),
    );
  }

  Widget _buildTenantCard(BuildContext context, Penghuni tenant) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDEC9A4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFC07F00),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tenant.nama,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF000000),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatRoomDetails(context, tenant.roomDetails),
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFC07F00),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatStatus(context, tenant.status),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2E8B57),
                  ),
                ),
              ],
            ),
          ),
          if (tenant.penyewaanId != null)
            IconButton(
              tooltip: context.tr('Nonaktifkan & Hapus', 'Deactivate & Remove'),
              onPressed: () => _konfirmasiHapusPenghuni(tenant),
              icon: const Icon(
                Icons.delete_outline,
                color: Color(0xFFB3261E),
              ),
            ),
        ],
      ),
    );
  }
}
