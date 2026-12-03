import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/notification_service.dart';
import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';
import 'package:kostara/ui/core/ui/floating_bottom_nav.dart';
import 'package:kostara/ui/core/ui/kostara_notification_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardAdminScreen extends StatefulWidget {
  const DashboardAdminScreen({super.key});

  @override
  State<DashboardAdminScreen> createState() => _DashboardAdminScreenState();
}

class _DashboardAdminScreenState extends State<DashboardAdminScreen> {
  int _selectedIndex = 0;

  final supabase = Supabase.instance.client;

  static const List<String> _namaBulanSingkatId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _namaBulanSingkatEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _namaHariSingkatId = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _namaHariSingkatEn = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  int totalPenghuni = 0;
  double totalPembayaran = 0; // pembayaran terverifikasi bulan ini
  double totalBulanLalu = 0; // pembayaran terverifikasi bulan lalu
  double totalMenunggu = 0; // pembayaran menunggu verifikasi bulan ini
  double totalMingguIni = 0; // pembayaran terverifikasi minggu ini
  double totalMingguLalu = 0; // pembayaran terverifikasi minggu lalu
  int jumlahMenunggu = 0; // jumlah request pembayaran menunggu verifikasi
  List<Map<String, dynamic>> daftarMenunggu = [];
  List<int> _bulanSlotMonths = const [7, 8, 9, 10, 11, 12];
  List<double> _nilaiBulanan = const [0, 0, 0, 0, 0, 0];
  List<double> _nilaiMingguan = const [0, 0, 0, 0, 0, 0, 0];
  bool _modeMingguan = false;
  int? _selectedBarIndex;
  bool loadingPenghuni = true;
  bool loadingPembayaran = true;
  String? _errorSource;
  String? _errorDetail;

  StreamSubscription<List<Map<String, dynamic>>>? _penghuniSub;
  StreamSubscription<List<Map<String, dynamic>>>? _pembayaranSub;

  @override
  void initState() {
    super.initState();
    final user = supabase.auth.currentUser;
    if (user != null) {
      NotificationService().listenToNotifikasi(user.id);
    }
    _muatAwal();
    _listenPenghuni();
    _listenPembayaran();
  }

  @override
  void dispose() {
    _penghuniSub?.cancel();
    _pembayaranSub?.cancel();
    super.dispose();
  }

  /// Penghuni dihitung jika status 'aktif', atau 'menunggu_mulai'
  /// tetapi tanggal_mulai sudah tiba/lewat. Dihitung unik per penghuni_id.
  void _hitungPenghuni(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    final hariIni = DateTime(now.year, now.month, now.day);

    final unik = rows.where((r) {
      final status = r['status'];
      if (status == 'aktif') return true;

      if (status == 'menunggu_mulai') {
        final mulai = DateTime.tryParse(r['tanggal_mulai']?.toString() ?? '');
        return mulai != null && !mulai.isAfter(hariIni);
      }
      return false;
    }).map((r) => r['penghuni_id']).toSet();

    if (!mounted) return;
    setState(() {
      totalPenghuni = unik.length;
      loadingPenghuni = false;
    });
  }

  /// Ringkasan pembayaran bulan ini, 6 bulan terakhir, & minggu ini
  void _hitungPembayaran(List<Map<String, dynamic>> rows) {
    final now = DateTime.now();
    final awalBulan = DateTime(now.year, now.month, 1);
    final awalBulanDepan = DateTime(now.year, now.month + 1, 1);
    final awalBulanLalu = DateTime(now.year, now.month - 1, 1);

    final hariIni = DateTime(now.year, now.month, now.day);
    final awalMingguIni = hariIni.subtract(Duration(days: hariIni.weekday - 1));
    final akhirMingguIni = awalMingguIni.add(const Duration(days: 7));
    final awalMingguLalu = awalMingguIni.subtract(const Duration(days: 7));

    // 6 slot bulan terakhir (indeks 5 = bulan berjalan)
    final bulanSlots = List.generate(
      6,
      (i) => DateTime(now.year, now.month - (5 - i), 1),
    );
    final bulanSlotMonths = bulanSlots.map((d) => d.month).toList();
    final nilaiBulan = List<double>.filled(6, 0);
    final nilaiMinggu = List<double>.filled(7, 0);

    double verifikasi = 0;
    double bulanLalu = 0;
    double menunggu = 0;
    double mingguIni = 0;
    double mingguLalu = 0;
    final pendingList = <Map<String, dynamic>>[];

    for (final row in rows) {
      final status = row['status']?.toString();
      if (status == 'menunggu_verifikasi') {
        pendingList.add(row);
      }

      final dibayar = DateTime.tryParse(
        row['dibayar_pada']?.toString() ?? '',
      )?.toLocal();
      if (dibayar == null) continue;

      final jumlah = double.tryParse(row['jumlah_pembayaran'].toString()) ?? 0;

      // Bulan berjalan
      if (!dibayar.isBefore(awalBulan) && dibayar.isBefore(awalBulanDepan)) {
        if (status == 'terverifikasi') {
          verifikasi += jumlah;
        } else if (status == 'menunggu_verifikasi') {
          menunggu += jumlah;
        }
      }

      if (status != 'terverifikasi') continue;

      // Bulan lalu
      if (!dibayar.isBefore(awalBulanLalu) && dibayar.isBefore(awalBulan)) {
        bulanLalu += jumlah;
      }

      // Slot 6 bulan terakhir
      for (int i = 0; i < bulanSlots.length; i++) {
        final slot = bulanSlots[i];
        if (dibayar.year == slot.year && dibayar.month == slot.month) {
          nilaiBulan[i] += jumlah;
          break;
        }
      }

      // Minggu ini (Sen–Min) & minggu lalu
      if (!dibayar.isBefore(awalMingguIni) &&
          dibayar.isBefore(akhirMingguIni)) {
        mingguIni += jumlah;
        final dayIdx = (dibayar.weekday - 1).clamp(0, 6);
        nilaiMinggu[dayIdx] += jumlah;
      } else if (!dibayar.isBefore(awalMingguLalu) &&
          dibayar.isBefore(awalMingguIni)) {
        mingguLalu += jumlah;
      }
    }

    if (!mounted) return;
    setState(() {
      totalPembayaran = verifikasi;
      totalBulanLalu = bulanLalu;
      totalMenunggu = menunggu;
      totalMingguIni = mingguIni;
      totalMingguLalu = mingguLalu;
      jumlahMenunggu = pendingList.length;
      daftarMenunggu = pendingList;
      _bulanSlotMonths = bulanSlotMonths;
      _nilaiBulanan = nilaiBulan;
      _nilaiMingguan = nilaiMinggu;
      loadingPembayaran = false;
    });
  }

  /// Mengambil daftar kos_id yang dimiliki oleh admin/pemilik yang sedang login.
  Future<List<String>> _ambilKosIdsPemilik() async {
    final user = supabase.auth.currentUser;
    if (user == null) return const [];

    final ids = <String>{};
    try {
      final kosList = await supabase
          .from('kos')
          .select('id')
          .eq('pemilik_id', user.id);
      for (final r in kosList) {
        if (r['id'] != null) ids.add(r['id'].toString());
      }
    } catch (_) {}

    try {
      final anggota = await supabase
          .from('anggota_kos')
          .select('kos_id')
          .eq('pengguna_id', user.id)
          .eq('peran', 'pemilik')
          .eq('status', 'aktif');
      for (final r in anggota) {
        if (r['kos_id'] != null) ids.add(r['kos_id'].toString());
      }
    } catch (_) {}

    return ids.toList();
  }

  /// Pengambilan data awal (select biasa) sesuai kos_id pemilik -> tetap jalan walau realtime gagal
  Future<void> _muatAwal() async {
    final kosIds = await _ambilKosIdsPemilik();
    if (kosIds.isEmpty) {
      if (!mounted) return;
      setState(() {
        totalPenghuni = 0;
        totalPembayaran = 0;
        totalMenunggu = 0;
        jumlahMenunggu = 0;
        daftarMenunggu = [];
        loadingPenghuni = false;
        loadingPembayaran = false;
      });
      return;
    }

    try {
      final data = await supabase
          .from('penyewaan')
          .select('id, penghuni_id, status, tanggal_mulai, tanggal_selesai, kamar!inner ( kos_id )')
          .inFilter('kamar.kos_id', kosIds);
      _hitungPenghuni(List<Map<String, dynamic>>.from(data));
    } catch (e) {
      debugPrint('DASH penyewaan select ERROR: $e');
      if (!mounted) return;
      setState(() {
        loadingPenghuni = false;
        _errorSource = 'penyewaan';
        _errorDetail = '$e';
      });
    }

    try {
      final raw = await supabase
          .from('pembayaran')
          .select(
            'id, jumlah_pembayaran, dibayar_pada, status, '
            'pengguna!pembayaran_pembayar_id_fkey ( nama_lengkap ), '
            'tagihan ( penyewaan ( kamar ( nomor_kamar, kos_id ) ) )',
          )
          .order('dibayar_pada', ascending: false);

      final kosSet = kosIds.toSet();
      final filtered = List<Map<String, dynamic>>.from(raw).where((row) {
        if (kosSet.isEmpty) return true;
        final kamar =
            ((row['tagihan'] as Map?)?['penyewaan'] as Map?)?['kamar'] as Map?;
        final kosId = kamar?['kos_id']?.toString();
        return kosId == null || kosSet.contains(kosId);
      }).toList();

      debugPrint('DASH pembayaran select: ${filtered.length} baris');
      _hitungPembayaran(filtered);
    } catch (e) {
      debugPrint('DASH pembayaran select ERROR: $e');
      if (!mounted) return;
      setState(() {
        loadingPembayaran = false;
        _errorSource = 'pembayaran';
        _errorDetail = '$e';
      });
    }
  }

  /// Realtime penyewaan (re-fetch terfilter kos_id saat ada perubahan)
  void _listenPenghuni() {
    _penghuniSub =
        supabase.from('penyewaan').stream(primaryKey: ['id']).listen(
              (_) => _muatAwal(),
          onError: (e) => debugPrint('DASH penyewaan stream ERROR: $e'),
        );
  }

  /// Realtime pembayaran (re-fetch terfilter kos_id saat ada perubahan)
  void _listenPembayaran() {
    _pembayaranSub =
        supabase.from('pembayaran').stream(primaryKey: ['id']).listen(
              (_) => _muatAwal(),
          onError: (e) => debugPrint('DASH pembayaran stream ERROR: $e'),
        );
  }

  /// 1200000 -> "Rp 1.200.000"
  String _formatRupiah(double nilai) {
    final angka = nilai.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => '.',
    );
    return 'Rp $angka';
  }

  void _tampilkanNotifikasiAdmin() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFBF3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8C5A5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: Color(0xFF854836),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ctx.tr('Notifikasi Pembayaran', 'Payment Notifications'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  const Spacer(),
                  if (jumlahMenunggu > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB22C),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        ctx.tr(
                          '$jumlahMenunggu Menunggu',
                          '$jumlahMenunggu Pending',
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
              const SizedBox(height: 12),
              if (daftarMenunggu.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      ctx.tr(
                        'Semua pembayaran sudah diverifikasi.',
                        'All payments have been verified.',
                      ),
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: daftarMenunggu.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFEEE0C8)),
                    itemBuilder: (_, i) {
                      final row = daftarMenunggu[i];
                      final nama =
                          (row['pengguna'] as Map?)?['nama_lengkap']
                              ?.toString() ??
                          ctx.tr('Penghuni', 'Tenant');
                      final kamar =
                          ((row['tagihan'] as Map?)?['penyewaan']
                                  as Map?)?['kamar']?['nomor_kamar']
                              ?.toString() ??
                          '-';
                      final nominal =
                          double.tryParse(
                            row['jumlah_pembayaran'].toString(),
                          ) ??
                          0;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFFFF0C2),
                          child: Icon(
                            Icons.receipt_long_rounded,
                            color: Color(0xFF854836),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          ctx.tr(
                            '$nama (Kamar $kamar)',
                            '$nama (Room $kamar)',
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          ctx.tr(
                            'Sudah bayar ${_formatRupiah(nominal)} • Menunggu verifikasi',
                            'Paid ${_formatRupiah(nominal)} • Pending verification',
                          ),
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.pushNamed(
                            context,
                            AppRoutes.dataPembayaran,
                          ).then((_) => _muatAwal());
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPerbandingan(
    BuildContext context, {
    required double sekarang,
    required double sebelumnya,
    required String labelLalu,
  }) {
    if (sebelumnya <= 0) {
      return sekarang > 0
          ? context.tr('Aktif $labelLalu', 'Active vs $labelLalu')
          : context.tr('Belum ada transaksi', 'No transactions yet');
    }
    final selisihPersen = (((sekarang - sebelumnya) / sebelumnya) * 100)
        .round();
    if (selisihPersen == 0) {
      return context.tr('Stabil vs $labelLalu', 'Steady vs $labelLalu');
    }
    final tanda = selisihPersen > 0 ? '+' : '';
    return '$tanda$selisihPersen% vs $labelLalu';
  }

  Widget _buildAnalitikCard(BuildContext context) {
    final isEn = context.isEnglish;
    final namaBulan = isEn ? _namaBulanSingkatEn : _namaBulanSingkatId;
    final namaHari = isEn ? _namaHariSingkatEn : _namaHariSingkatId;
    final labels = _modeMingguan
        ? namaHari
        : _bulanSlotMonths
            .map((m) => namaBulan[(m - 1).clamp(0, 11)])
            .toList();
    final values = _modeMingguan ? _nilaiMingguan : _nilaiBulanan;
    final defaultActiveIndex = _modeMingguan
        ? (DateTime.now().weekday - 1).clamp(0, 6)
        : (labels.length - 1).clamp(0, labels.length - 1);
    final selectedIdx =
        (_selectedBarIndex != null && _selectedBarIndex! < values.length)
            ? _selectedBarIndex!
            : null;
    final highlightedIdx = selectedIdx ?? defaultActiveIndex;

    final double displayAmount = selectedIdx != null
        ? values[selectedIdx]
        : (_modeMingguan ? totalMingguIni : totalPembayaran);

    final String deltaText = selectedIdx != null
        ? context.tr(
            '${labels[selectedIdx]} · terverifikasi',
            '${labels[selectedIdx]} · verified',
          )
        : _formatPerbandingan(
            context,
            sekarang: _modeMingguan ? totalMingguIni : totalPembayaran,
            sebelumnya: _modeMingguan ? totalMingguLalu : totalBulanLalu,
            labelLalu: _modeMingguan
                ? context.tr('minggu lalu', 'last week')
                : context.tr('bulan lalu', 'last month'),
          );

    double maxVal = 0;
    for (final v in values) {
      if (v > maxVal) maxVal = v;
    }

    final barDuration = KostaraMotion.resolveDuration(
      context,
      KostaraMotion.navDuration,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.45, 1.0],
          colors: [
            Color(0xFFFFF2C4),
            Color(0xFFFFC857),
            Color(0xFFEA9322),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.72),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF854836).withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Judul + Tombol Switch Periode (6 Bulan / Minggu ini)
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Ringkasan Pembayaran', 'Payment Summary'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: Color(0xFF2B1B12),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              KostaraPressable(
                pressedScale: 0.95,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _modeMingguan = !_modeMingguan;
                        _selectedBarIndex = null;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _modeMingguan
                                ? context.tr('Minggu ini', 'This week')
                                : context.tr('6 Bulan', '6 Months'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2B1B12),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: Color(0xFF2B1B12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Hero Nominal + Delta Perbandingan
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                loadingPembayaran
                    ? context.tr('Memuat...', 'Loading...')
                    : _formatRupiah(displayAmount),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                  letterSpacing: -0.6,
                  color: Color(0xFF23150D),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              if (!loadingPembayaran)
                Text(
                  deltaText,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF3E2618).withValues(alpha: 0.85),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          // Grafik Batang Kapsul (Capsule Pill Bars)
          SizedBox(
            height: 124,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(labels.length, (i) {
                final val = i < values.length ? values[i] : 0.0;
                final isHighlighted = i == highlightedIdx;
                final double ratio = maxVal > 0 ? (val / maxVal) : 0.0;
                final double pillHeight = val > 0
                    ? (30.0 + (70.0 * ratio)).clamp(30.0, 100.0)
                    : 24.0;
                final pillColor = isHighlighted
                    ? const Color(0xFFFFFDF5).withValues(alpha: 0.94)
                    : val > 0
                        ? const Color(0xFFFFF8E2).withValues(alpha: 0.72)
                        : const Color(0xFFFFF8E2).withValues(alpha: 0.42);

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _selectedBarIndex = _selectedBarIndex == i ? null : i;
                      });
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: barDuration,
                              curve: KostaraMotion.standard,
                              height: pillHeight,
                              width: double.infinity,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: pillColor,
                                borderRadius: BorderRadius.circular(999),
                                border: isHighlighted
                                    ? Border.all(
                                        color: Colors.white,
                                        width: 1.4,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isHighlighted
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isHighlighted
                                ? const Color(0xFF23150D)
                                : const Color(0xFF3E2618)
                                    .withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 12),
          // Footer: Status menunggu verifikasi + Tautan Detail Pembayaran
          Row(
            children: [
              Expanded(
                child: Text(
                  !loadingPembayaran && totalMenunggu > 0
                      ? context.tr(
                          'Menunggu verifikasi: ${_formatRupiah(totalMenunggu)}',
                          'Pending verification: ${_formatRupiah(totalMenunggu)}',
                        )
                      : context.tr(
                          'Ketuk batang untuk cek nominal',
                          'Tap a bar to view amount',
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2B1B12).withValues(alpha: 0.8),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              KostaraPressable(
                pressedScale: 0.96,
                child: Material(
                  color: const Color(0xFF2B1810).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.dataPembayaran,
                    ).then((_) => _muatAwal()),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.tr('Detail', 'Details'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2B1810),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: Color(0xFF2B1810),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF854836),
          backgroundColor: const Color(0xFFFFFBF3),
          onRefresh: _muatAwal,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20.0, 18.0, 20.0, 100.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Admin + Lonceng Notifikasi
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('HALO ADMIN', 'HELLO ADMIN'),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF4C3D3D),
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(
                              'Selamat datang kembali di KOSTARA',
                              'Welcome back to KOSTARA',
                            ),
                            style: const TextStyle(
                              color: Color(0xFF8A7C6B),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    KostaraNotificationButton(
                      count: jumlahMenunggu,
                      onTap: _tampilkanNotifikasiAdmin,
                    ),
                  ],
                ),
                if (!loadingPembayaran && jumlahMenunggu > 0) ...[
                  const SizedBox(height: 12),
                  KostaraPressable(
                    pressedScale: 0.98,
                    child: InkWell(
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.dataPembayaran,
                      ).then((_) => _muatAwal()),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0C2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE88D1E)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE88D1E).withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notifications_active_rounded,
                              color: Color(0xFFB54F00),
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.tr(
                                  '$jumlahMenunggu penghuni sudah bayar dan menunggu verifikasi Anda',
                                  jumlahMenunggu == 1
                                      ? '1 tenant has paid and is awaiting your verification'
                                      : '$jumlahMenunggu tenants have paid and are awaiting your verification',
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF4A3427),
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFFB54F00),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                if (_errorSource != null && _errorDetail != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Gagal memuat data -> ${_errorSource == 'penyewaan' ? 'penyewaan' : 'pembayaran'}: $_errorDetail',
                      'Failed to load data -> ${_errorSource == 'penyewaan' ? 'leases' : 'payments'}: $_errorDetail',
                    ),
                    style: const TextStyle(color: Colors.red, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 18),

                // Card Total Penghuni (Hero gradasi hangat KOSTARA dengan kontras tajam)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE88D1E), Color(0xFF733C24)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF733C24).withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'Total Penghuni Aktif',
                                'Total Active Tenants',
                              ),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  loadingPenghuni ? '...' : '$totalPenghuni ',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 40,
                                    fontWeight: FontWeight.w900,
                                    height: 1.05,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                                Text(
                                  context.tr(
                                    'Orang',
                                    totalPenghuni == 1 ? 'Person' : 'People',
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            KostaraPressable(
                              pressedScale: 0.97,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2B1810),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.dataPenghuni,
                                ).then((_) => _muatAwal()),
                                child: Text(
                                  context.tr('Cek Sekarang', 'Check Now'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            'assets/kamar_1_2.jpg',
                            width: 130,
                            height: 112,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/kamar_1_2.png',
                                width: 130,
                                height: 112,
                                fit: BoxFit.cover,
                                errorBuilder: (context, e, st) => Container(
                                  width: 130,
                                  height: 112,
                                  color: Colors.black26,
                                  child: const Icon(
                                    Icons.image,
                                    color: Colors.white54,
                                    size: 36,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Card Analitik Pembayaran (grafik batang kapsul bergaya referensi)
                _buildAnalitikCard(context),
                const SizedBox(height: 22),

                // Judul Menu Cepat
                Text(
                  context.tr('Menu Cepat', 'Quick Menu'),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4C3D3D),
                  ),
                ),
                const SizedBox(height: 12),

                // Grid Menu Cepat (kartu espresso-hangat ringkas & presisi)
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.32,
                  children: [
                    _buildMenuItem(
                      icon: Icons.bed_rounded,
                      title: context.tr('Kelola Kamar', 'Manage Rooms'),
                      gradientColors: const [
                        Color(0xFFFFC145),
                        Color(0xFFD97706),
                      ],
                      accentTint: const Color(0xFFFFB22C),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.dataKamar,
                      ).then((_) => _muatAwal()),
                    ),
                    _buildMenuItem(
                      icon: Icons.groups_rounded,
                      title: context.tr('Penghuni', 'Tenants'),
                      gradientColors: const [
                        Color(0xFFFF9B54),
                        Color(0xFFC85A17),
                      ],
                      accentTint: const Color(0xFFFF8C42),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.dataPenghuni,
                      ).then((_) => _muatAwal()),
                    ),
                    _buildMenuItem(
                      icon: Icons.account_balance_wallet_rounded,
                      title: context.tr('Pembayaran', 'Payments'),
                      gradientColors: const [
                        Color(0xFF52B788),
                        Color(0xFF2D6A4F),
                      ],
                      accentTint: const Color(0xFF40916C),
                      badgeCount: jumlahMenunggu,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.dataPembayaran,
                      ).then((_) => _muatAwal()),
                    ),
                    _buildMenuItem(
                      icon: Icons.handyman_rounded,
                      title: context.tr('Maintenance', 'Maintenance'),
                      gradientColors: const [
                        Color(0xFFF4A261),
                        Color(0xFFB55D1C),
                      ],
                      accentTint: const Color(0xFFE76F51),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.maintenance,
                      ).then((_) => _muatAwal()),
                    ),
                    _buildMenuItem(
                      icon: Icons.calendar_month_rounded,
                      title: context.tr('Kalender', 'Calendar'),
                      gradientColors: const [
                        Color(0xFFFFAE42),
                        Color(0xFFC95B1A),
                      ],
                      accentTint: const Color(0xFFDF871F),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.kalender,
                      ).then((_) => _muatAwal()),
                    ),
                    _buildMenuItem(
                      icon: Icons.assignment_late_rounded,
                      title: context.tr('Daftar Keluhan', 'Complaints'),
                      gradientColors: const [
                        Color(0xFFF07167),
                        Color(0xFFB83B2A),
                      ],
                      accentTint: const Color(0xFFE05245),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminKeluhan,
                      ).then((_) => _muatAwal()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),

      // Floating Bottom Navigation Bar seragam
      bottomNavigationBar: FloatingBottomNav(
        selectedIndex: _selectedIndex,
        items: [
          FloatingNavItem(
            icon: Icons.home_rounded,
            label: context.tr('Beranda', 'Home'),
          ),
          FloatingNavItem(
            icon: Icons.bed_rounded,
            label: context.tr('Kamar', 'Rooms'),
          ),
          FloatingNavItem(
            icon: Icons.credit_card_rounded,
            label: context.tr('Pembayaran', 'Payments'),
          ),
          FloatingNavItem(
            icon: Icons.handyman_rounded,
            label: context.tr('Maintenance', 'Maintenance'),
          ),
          FloatingNavItem(
            icon: Icons.person_rounded,
            label: context.tr('Profil', 'Profile'),
          ),
        ],
        onTap: (index) async {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 1:
              await Navigator.pushNamed(context, AppRoutes.dataKamar);
              break;
            case 2:
              await Navigator.pushNamed(context, AppRoutes.dataPembayaran);
              break;
            case 3:
              await Navigator.pushNamed(context, AppRoutes.maintenance);
              break;
            case 4:
              await Navigator.pushNamed(context, AppRoutes.profil);
              break;
          }
          if (mounted) {
            setState(() => _selectedIndex = 0);
            _muatAwal();
          }
        },
      ),
    );
  }

  Widget _buildMenuIconBox({
    required IconData icon,
    required List<Color> gradientColors,
  }) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: 27,
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required List<Color> gradientColors,
    required Color accentTint,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return KostaraPressable(
      pressedScale: 0.96,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2B1810).withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: accentTint.withValues(alpha: 0.2),
            highlightColor: accentTint.withValues(alpha: 0.08),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(const Color(0xFF472A1C), accentTint, 0.1)!,
                    const Color(0xFF2B1810),
                    const Color(0xFF1E110B),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFD89C).withValues(alpha: 0.16),
                  width: 1.1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildMenuIconBox(
                            icon: icon,
                            gradientColors: gradientColors,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE88D1E),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            '$badgeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
