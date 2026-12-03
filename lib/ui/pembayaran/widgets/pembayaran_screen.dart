import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:kostara/config/app_locale.dart';
import 'package:kostara/domain/models/pembayaran.dart';
import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';
import 'package:kostara/ui/pembayaran/view_models/pembayaran_view_model.dart';
import 'package:kostara/utils/formatters.dart';

class DataPembayaranPage extends StatefulWidget {
  const DataPembayaranPage({super.key});

  @override
  State<DataPembayaranPage> createState() => _DataPembayaranPageState();
}

class _DataPembayaranPageState extends State<DataPembayaranPage> {
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<List<Map<String, dynamic>>>? _pembayaranSub;

  static const List<String> _namaBulanId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _namaBulanEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _localizeErrorMessage(BuildContext context, String raw) {
    const prefix = 'Gagal memuat data pembayaran: ';
    if (raw.startsWith(prefix)) {
      return context.tr(
        raw,
        'Failed to load payment data: ${raw.substring(prefix.length)}',
      );
    }
    return raw;
  }

  String _formatTanggal(Pembayaran item) {
    final dt = item.tanggalDateTime;
    if (dt == null) return item.tanggal;
    return Formatters.tanggalPanjang(dt);
  }

  String _formatStatus(BuildContext context, Pembayaran item) {
    final cleanStatus = item.status.trim().toLowerCase();
    if (cleanStatus.isEmpty) return '-';
    return switch (cleanStatus) {
      'terverifikasi' || 'lunas' => context.tr('Lunas', 'Paid'),
      'menunggu_verifikasi' => context.tr('Menunggu', 'Pending'),
      'ditolak' => context.tr('Ditolak', 'Rejected'),
      'belum_bayar' => context.tr('Belum Bayar', 'Unpaid'),
      'terlambat' => context.tr('Terlambat', 'Overdue'),
      'dibayar_sebagian' => context.tr('Dibayar Sebagian', 'Partially Paid'),
      _ => item.statusFormatted,
    };
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PembayaranViewModel>().fetchPembayaran('Semua');
      _mulaiListenPembayaran();
    });
  }

  void _mulaiListenPembayaran() {
    try {
      _pembayaranSub = Supabase.instance.client
          .from('pembayaran')
          .stream(primaryKey: ['id'])
          .listen(
            (_) {
              if (mounted) {
                context.read<PembayaranViewModel>().fetchPembayaran('Semua');
              }
            },
            onError: (e) => debugPrint('Realtime pembayaran error: $e'),
          );
    } catch (_) {}
  }

  @override
  void dispose() {
    _pembayaranSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _bukaVerifikasi(Pembayaran item) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.verifPembayaran,
      arguments: item,
    );
    if (mounted) {
      context.read<PembayaranViewModel>().fetchPembayaran('Semua');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PembayaranViewModel>();
    final requestList = viewModel.requestVerifikasi;
    final historyList = viewModel.riwayatTerverifikasi;
    final currentYear = DateTime.now().year;
    final years = [currentYear - 1, currentYear, currentYear + 1];
    final namaBulan = context.isEnglish ? _namaBulanEn : _namaBulanId;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7D4),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ================= HEADER GRADASI & INPUT SEARCH =================
            SizedBox(
              height: 140,
              child: Stack(
                children: [
                  Container(
                    height: 115,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFFFB22C), Color(0xFF854836)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(32),
                        bottomRight: Radius.circular(32),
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
                        Text(
                          context.tr('Data Pembayaran', 'Payment Data'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => viewModel.fetchPembayaran('Semua'),
                          child: const Icon(
                            Icons.refresh,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 16,
                    right: 16,
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) => viewModel.cari(val),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black,
                              ),
                              decoration: InputDecoration(
                                hintText: context.tr(
                                  'Cari Nama / Nomor Kamar',
                                  'Search Name / Room Number',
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
                          if (viewModel.keyword.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                viewModel.cari('');
                              },
                              child: const Icon(
                                Icons.close,
                                size: 18,
                                color: Colors.grey,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ================= KONTEN 2 BAGIAN =================
            Expanded(
              child: viewModel.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF854836),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => viewModel.fetchPembayaran('Semua'),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          if (viewModel.errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE5E5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFD32F2F),
                                ),
                              ),
                              child: Text(
                                _localizeErrorMessage(
                                  context,
                                  viewModel.errorMessage!,
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF8C1D18),
                                ),
                              ),
                            ),
                          ],
                          // ---------- BAGIAN 1: REQUEST VERIFIKASI BARU ----------
                          Row(
                            children: [
                              const Icon(
                                Icons.pending_actions_rounded,
                                color: Color(0xFF854836),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr(
                                    'Request Verifikasi Pembayaran',
                                    'Payment Verification Requests',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF4A3428),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: requestList.isEmpty
                                      ? const Color(0xFFE8DFCE)
                                      : const Color(0xFFFFB22C),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  context.tr(
                                    '${requestList.length} Baru',
                                    '${requestList.length} New',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF3E2212),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (requestList.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFDF9),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE2D9C8),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  context.tr(
                                    'Tidak ada request verifikasi pembayaran baru.',
                                    'No new payment verification requests.',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                          else
                            _buildLedgerListCard(context, requestList),

                          const SizedBox(height: 20),
                          const Divider(color: Color(0xFFDEC9A4), thickness: 1.2),
                          const SizedBox(height: 12),

                          // ---------- BAGIAN 2: HISTORY TERVERIFIKASI + FILTER BULAN ----------
                          Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF2E8B57),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.tr(
                                    'Riwayat Terverifikasi',
                                    'Verified History',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF4A3428),
                                  ),
                                ),
                              ),
                              Text(
                                context.tr(
                                  '${historyList.length} data',
                                  '${historyList.length} ${historyList.length == 1 ? 'record' : 'records'}',
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF854836),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Menu Filter Bulan & Tahun
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFDF9),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFC7B8A2),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int?>(
                                      value: viewModel.selectedMonth,
                                      isExpanded: true,
                                      icon: const Icon(
                                        Icons.calendar_month_rounded,
                                        size: 18,
                                        color: Color(0xFF854836),
                                      ),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF4A3428),
                                      ),
                                      items: [
                                        DropdownMenuItem<int?>(
                                          value: null,
                                          child: Text(
                                            context.tr(
                                              'Semua Bulan',
                                              'All Months',
                                            ),
                                          ),
                                        ),
                                        ...List.generate(
                                          12,
                                          (i) => DropdownMenuItem<int?>(
                                            value: i + 1,
                                            child: Text(namaBulan[i]),
                                          ),
                                        ),
                                      ],
                                      onChanged: (month) =>
                                          viewModel.setMonthFilter(month),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFDF9),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFFC7B8A2),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: years.contains(viewModel.selectedYear)
                                          ? viewModel.selectedYear
                                          : currentYear,
                                      isExpanded: true,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF4A3428),
                                      ),
                                      items: years
                                          .map(
                                            (y) => DropdownMenuItem<int>(
                                              value: y,
                                              child: Text('$y'),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (year) {
                                        if (year != null) {
                                          viewModel.setMonthFilter(
                                            viewModel.selectedMonth,
                                            year: year,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          if (historyList.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFDF9),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE2D9C8),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  viewModel.selectedMonth == null
                                      ? context.tr(
                                          'Belum ada pembayaran terverifikasi di tahun ${viewModel.selectedYear}.',
                                          'No verified payments in ${viewModel.selectedYear} yet.',
                                        )
                                      : context.tr(
                                          'Tidak ada pembayaran terverifikasi pada ${namaBulan[viewModel.selectedMonth! - 1]} ${viewModel.selectedYear}.',
                                          'No verified payments in ${namaBulan[viewModel.selectedMonth! - 1]} ${viewModel.selectedYear}.',
                                        ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                          else
                            _buildLedgerListCard(context, historyList),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerListCard(BuildContext context, List<Pembayaran> items) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF3),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDEC9A4), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFF0E2C8),
                ),
              _buildLedgerRow(context, items[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerRow(BuildContext context, Pembayaran item) {
    final bool isDanger = item.status == 'belum_bayar' ||
        item.status == 'terlambat' ||
        item.status == 'ditolak';
    final bool isPending = item.status == 'menunggu_verifikasi';
    final bool isVerified = !isDanger && !isPending;

    final Color amountColor = isDanger
        ? const Color(0xFFC63D2F)
        : isPending
            ? const Color(0xFFC06A00)
            : const Color(0xFF1F8A4C);

    final String amountText = isVerified
        ? '+${item.nominalFormatted}'
        : item.nominalFormatted;

    final String displayNama = item.nama == 'Tanpa Nama'
        ? context.tr('Tanpa Nama', 'Unnamed')
        : item.nama;

    return KostaraPressable(
      pressedScale: 0.985,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _bukaVerifikasi(item),
          splashColor: const Color(0xFFDF871F).withValues(alpha: 0.1),
          highlightColor: const Color(0xFFFFF0D4).withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayNama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2B1810),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${context.tr('Kamar', 'Room')} ${item.kamar} · ${_formatStatus(context, item)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8A7C6B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amountText,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: amountColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatTanggal(item),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF8A7C6B),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
