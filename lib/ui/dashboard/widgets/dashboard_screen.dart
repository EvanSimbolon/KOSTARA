import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/supabase_service.dart';
import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';
import 'package:kostara/ui/core/ui/floating_bottom_nav.dart';
import 'package:kostara/ui/core/ui/kostara_notification_button.dart';
import 'package:kostara/utils/formatters.dart';

enum _BillSubtitleKind {
  noActiveBill,
  waitingVerification,
  paidThisMonth,
  dueDate,
  paidOrNoBill,
}

enum _PayScheduleTitleKind {
  none,
  nextBill,
  waitingVerification,
  paid,
  paymentDue,
  roomRentDue,
}

class _TenantNotifItem {
  final String Function(BuildContext context) titleBuilder;
  final String Function(BuildContext context) subtitleBuilder;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String route;
  final bool isUnread;
  final String? notifId;

  const _TenantNotifItem({
    required this.titleBuilder,
    required this.subtitleBuilder,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.route,
    this.isUnread = false,
    this.notifId,
  });

  _TenantNotifItem copyWith({bool? isUnread}) {
    return _TenantNotifItem(
      titleBuilder: titleBuilder,
      subtitleBuilder: subtitleBuilder,
      icon: icon,
      iconBg: iconBg,
      iconColor: iconColor,
      route: route,
      isUnread: isUnread ?? this.isUnread,
      notifId: notifId,
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const Color _background = Color(0xFFFFF7D4);
  static const Color _primaryText = Color(0xFF4C3D3D);
  static const Color _mutedText = Color(0xFF8A7C6B);
  static const Color _cardBackground = Color(0xFFFFFBF3);
  static const Color _cardBorder = Color(0xFFDEC9A4);
  static const Color _activeBadgeBackground = Color(0xFFDCE9D4);
  static const Color _activeBadgeText = Color(0xFF2E6B3E);

  int _selectedIndex = 0;

  String? _namaPenghuni;
  String _nominalTagihan = 'Rp 0';
  _BillSubtitleKind _billSubtitleKind = _BillSubtitleKind.noActiveBill;
  DateTime? _billDueDate;
  bool _sudahDibayarPeriodeIni = false;
  String? _statusPembayaranPeriodeIni;
  DateTime? _nextBillDate;
  String _nomorKamar = '-';
  List<String> _fasilitasChips = const [];
  String? _fotoKamarUrl;
  String _statusSewaRaw = 'aktif';

  DateTime? _jadwalBayarDateValue;
  bool _jadwalBayarDateIsMonthYear = false;
  _PayScheduleTitleKind _jadwalBayarTitleKind = _PayScheduleTitleKind.none;
  DateTime? _jadwalMaintDateValue;
  String? _jadwalMaintJenis;
  String? _jadwalMaintKamar;

  bool _hasAktivitas = false;
  String? _aktivitasTitleRaw;
  DateTime? _aktivitasDateValue;
  String? _aktivitasStatus;

  List<_TenantNotifItem> _daftarNotifikasi = const [];
  List<String> _unreadDbNotifIds = const [];
  int _jumlahNotifBadge = 0;

  @override
  void initState() {
    super.initState();
    _muatDataDashboard();
  }

  DateTime? _resolveDueDate(DateTime? periodeMulai, DateTime? jatuhTempo) {
    if (periodeMulai != null) {
      final mulaiDate = DateTime(
        periodeMulai.year,
        periodeMulai.month,
        periodeMulai.day,
      );
      final satuBulan = DateTime(
        mulaiDate.year,
        mulaiDate.month + 1,
        mulaiDate.day,
      );
      if (jatuhTempo == null) return satuBulan;
      final jtDate = DateTime(
        jatuhTempo.year,
        jatuhTempo.month,
        jatuhTempo.day,
      );
      if (jtDate.difference(mulaiDate).inDays < 28) {
        return satuBulan;
      }
      return jtDate;
    }
    return jatuhTempo;
  }

  DateTime _tambahBulan(DateTime base, int months) {
    final totalMonths = (base.year * 12 + (base.month - 1)) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay = base.day > lastDayOfMonth ? lastDayOfMonth : base.day;
    return DateTime(targetYear, targetMonth, clampedDay);
  }

  DateTime? _hitungTanggalTagihanSelanjutnya({
    DateTime? periodeMulai,
    DateTime? periodeSelesai,
    DateTime? tanggalMulaiSewa,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (periodeSelesai != null) {
      final ps = DateTime(
        periodeSelesai.year,
        periodeSelesai.month,
        periodeSelesai.day,
      );
      if (ps.isAfter(today)) {
        return ps;
      }
    }

    if (periodeMulai != null) {
      final pm = DateTime(
        periodeMulai.year,
        periodeMulai.month,
        periodeMulai.day,
      );
      final plusOneMonth = _tambahBulan(pm, 1);
      if (plusOneMonth.isAfter(today)) {
        return plusOneMonth;
      }
    }

    final anchor = tanggalMulaiSewa ?? periodeMulai ?? periodeSelesai;
    if (anchor == null) return null;

    final startDate = DateTime(anchor.year, anchor.month, anchor.day);
    var monthsToAdd = 1;
    var candidate = _tambahBulan(startDate, monthsToAdd);
    while (!candidate.isAfter(today)) {
      monthsToAdd++;
      candidate = _tambahBulan(startDate, monthsToAdd);
    }
    return candidate;
  }

  String _formatStatusKeluhan(BuildContext context, String? status) {
    return switch (status) {
      'diproses' => context.tr('Sedang Diproses', 'In Progress'),
      'selesai' => context.tr('Selesai', 'Completed'),
      'ditolak' => context.tr('Ditolak', 'Rejected'),
      'dilaporkan' => context.tr('Dilaporkan', 'Reported'),
      _ => status ?? context.tr('Dilaporkan', 'Reported'),
    };
  }

  String _resolveBillSubtitle(BuildContext context) {
    return switch (_billSubtitleKind) {
      _BillSubtitleKind.noActiveBill => context.tr(
        'Tidak ada tagihan aktif',
        'No active bills',
      ),
      _BillSubtitleKind.waitingVerification => context.tr(
        'Status: Menunggu Verifikasi Pemilik',
        'Status: Awaiting Owner Verification',
      ),
      _BillSubtitleKind.paidThisMonth => context.tr(
        'Status: Tagihan Bulan Ini Lunas',
        'Status: This Month\'s Bill Paid',
      ),
      _BillSubtitleKind.dueDate =>
        _billDueDate == null
            ? context.tr('Jatuh Tempo: -', 'Due Date: -')
            : context.tr(
                'Jatuh Tempo: ${Formatters.tanggalPanjang(_billDueDate!)}',
                'Due Date: ${Formatters.tanggalPanjang(_billDueDate!)}',
              ),
      _BillSubtitleKind.paidOrNoBill => context.tr(
        'Status: Lunas / Belum ada tagihan',
        'Status: Paid / No bills yet',
      ),
    };
  }

  String _resolvePayScheduleTitle(BuildContext context) {
    return switch (_jadwalBayarTitleKind) {
      _PayScheduleTitleKind.none => context.tr(
        'Belum ada jatuh tempo',
        'No due date yet',
      ),
      _PayScheduleTitleKind.nextBill => context.tr(
        'Tagihan Berikutnya',
        'Next Bill',
      ),
      _PayScheduleTitleKind.waitingVerification => context.tr(
        'Menunggu Verifikasi Pembayaran',
        'Pending Payment Verification',
      ),
      _PayScheduleTitleKind.paid => context.tr('Tagihan Lunas', 'Bill Paid'),
      _PayScheduleTitleKind.paymentDue => context.tr(
        'Jatuh Tempo Pembayaran',
        'Payment Due Date',
      ),
      _PayScheduleTitleKind.roomRentDue => context.tr(
        'Jatuh Tempo Sewa Kamar $_nomorKamar',
        'Rent Due for Room $_nomorKamar',
      ),
    };
  }

  String _resolvePayScheduleDate() {
    if (_jadwalBayarDateValue == null) return '-';
    return _jadwalBayarDateIsMonthYear
        ? Formatters.bulanTahun(_jadwalBayarDateValue!)
        : Formatters.tanggalPanjang(_jadwalBayarDateValue!);
  }

  String _resolveMaintScheduleTitle(BuildContext context) {
    if (_jadwalMaintJenis == null) {
      return context.tr(
        'Belum ada jadwal maintenance',
        'No maintenance scheduled',
      );
    }
    if (_jadwalMaintKamar != null) {
      return context.tr(
        '$_jadwalMaintJenis • Kamar $_jadwalMaintKamar',
        '$_jadwalMaintJenis • Room $_jadwalMaintKamar',
      );
    }
    return _jadwalMaintJenis!;
  }

  String _resolveMaintScheduleDate() {
    if (_jadwalMaintDateValue == null) return '-';
    return Formatters.tanggalPanjang(_jadwalMaintDateValue!);
  }

  Future<void> _muatDataDashboard() async {
    if (!SupabaseService.isAvailable || !SupabaseService.isAuthenticated) {
      return;
    }

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      // 1. Nama penghuni
      final pengguna = await client
          .from('pengguna')
          .select('nama_lengkap')
          .eq('id', user.id)
          .maybeSingle();

      final nama = (pengguna?['nama_lengkap']?.toString() ?? '').trim();

      // 2. Penyewaan aktif + kamar (beserta kos_id & foto_url)
      Map<String, dynamic>? penyewaan;
      try {
        penyewaan = await client
            .from('penyewaan')
            .select(
              'id, status, tanggal_mulai, harga_sewa_disepakati, '
              'kamar!inner ( id, kos_id, nomor_kamar, foto_url, '
              'fasilitas_kamar ( jenis_fasilitas ( nama_fasilitas ) ) )',
            )
            .eq('penghuni_id', user.id)
            .inFilter('status', ['aktif', 'menunggu_mulai'])
            .order('tanggal_mulai', ascending: false)
            .limit(1)
            .maybeSingle();
      } catch (_) {
        penyewaan = await client
            .from('penyewaan')
            .select(
              'id, status, tanggal_mulai, harga_sewa_disepakati, '
              'kamar!inner ( id, kos_id, nomor_kamar, '
              'fasilitas_kamar ( jenis_fasilitas ( nama_fasilitas ) ) )',
            )
            .eq('penghuni_id', user.id)
            .inFilter('status', ['aktif', 'menunggu_mulai'])
            .order('tanggal_mulai', ascending: false)
            .limit(1)
            .maybeSingle();
      }

      String nomorKamar = '-';
      List<String> fasilitasChips = const [];
      String? fotoKamarUrl;
      String statusSewaRaw = 'aktif';
      String nominalTagihan = 'Rp 0';
      _BillSubtitleKind billSubtitleKind = _BillSubtitleKind.noActiveBill;
      DateTime? billDueDate;
      bool sudahDibayarPeriodeIni = false;
      String? statusPembayaranPeriodeIni;
      DateTime? nextBillDate;
      DateTime? jadwalBayarDateValue;
      bool jadwalBayarDateIsMonthYear = false;
      _PayScheduleTitleKind jadwalBayarTitleKind = _PayScheduleTitleKind.none;
      String? kosId;

      final List<_TenantNotifItem> notifikasiList = [];
      final List<String> unreadDbIds = [];

      // 2b. Notifikasi tersimpan dari tabel `notifikasi` milik penghuni
      try {
        final notifRows = await client
            .from('notifikasi')
            .select(
              'id, judul, pesan, status, tagihan_id, jadwal_pemeliharaan_id, dibuat_pada',
            )
            .eq('penerima_id', user.id)
            .neq('status', 'gagal')
            .order('dibuat_pada', ascending: false)
            .limit(10);

        for (final row in notifRows) {
          final id = row['id']?.toString();
          final judul = row['judul']?.toString().trim() ?? '';
          final pesan = row['pesan']?.toString().trim() ?? '';
          final status = row['status']?.toString();
          final isUnread = status != 'dibaca';
          if (isUnread && id != null && id.isNotEmpty) {
            unreadDbIds.add(id);
          }

          final lowerCombined = '${judul.toLowerCase()} ${pesan.toLowerCase()}';
          final bool isMaint = row['jadwal_pemeliharaan_id'] != null ||
              lowerCombined.contains('maintenance') ||
              lowerCombined.contains('pemeliharaan');
          final bool isKeluhan = lowerCombined.contains('keluhan') ||
              lowerCombined.contains('kerusakan');
          final bool isRiwayat = lowerCombined.contains('terverifikasi') ||
              lowerCombined.contains('lunas') ||
              lowerCombined.contains('berhasil');

          final String targetRoute;
          final IconData icon;
          final Color iconBg;
          final Color iconColor;

          if (isMaint) {
            targetRoute = AppRoutes.kalender;
            icon = Icons.handyman_rounded;
            iconBg = const Color(0xFFDCE9D4);
            iconColor = const Color(0xFF2E6B3E);
          } else if (isKeluhan) {
            targetRoute = AppRoutes.tenantKeluhan;
            icon = Icons.report_problem_rounded;
            iconBg = const Color(0xFFFFF0C2);
            iconColor = const Color(0xFFB54F00);
          } else if (isRiwayat) {
            targetRoute = AppRoutes.tenantRiwayat;
            icon = Icons.check_circle_rounded;
            iconBg = const Color(0xFFDCE9D4);
            iconColor = const Color(0xFF2E6B3E);
          } else {
            targetRoute = AppRoutes.tenantBuktiPembayaran;
            icon = Icons.notifications_active_rounded;
            iconBg = const Color(0xFFFFF0C2);
            iconColor = const Color(0xFF854836);
          }

          final tgl = Formatters.parseDate(row['dibuat_pada']);

          notifikasiList.add(
            _TenantNotifItem(
              titleBuilder: (ctx) => judul.isNotEmpty
                  ? judul
                  : ctx.tr('Notifikasi KOSTARA', 'KOSTARA Notification'),
              subtitleBuilder: (ctx) {
                final parts = [
                  if (pesan.isNotEmpty) pesan,
                  if (tgl != null) Formatters.tanggalPanjang(tgl),
                ];
                return parts.isNotEmpty
                    ? parts.join(' • ')
                    : ctx.tr(
                        'Info dari pemilik kos',
                        'Info from boarding house owner',
                      );
              },
              icon: icon,
              iconBg: iconBg,
              iconColor: iconColor,
              route: targetRoute,
              isUnread: isUnread,
              notifId: id,
            ),
          );
        }
      } catch (e) {
        debugPrint('Dashboard notifikasi fetch: $e');
      }

      if (penyewaan != null) {
        final penyewaanId = penyewaan['id']?.toString();
        statusSewaRaw = penyewaan['status']?.toString() ?? 'aktif';
        final kamar = penyewaan['kamar'] as Map<String, dynamic>?;
        nomorKamar = kamar?['nomor_kamar']?.toString() ?? '-';
        fotoKamarUrl = kamar?['foto_url']?.toString();
        kosId = kamar?['kos_id']?.toString();

        final fkList = kamar?['fasilitas_kamar'] as List<dynamic>? ?? const [];
        fasilitasChips = fkList
            .map((e) => (e as Map?)?['jenis_fasilitas']?['nama_fasilitas'])
            .where((n) => n != null && n.toString().trim().isNotEmpty)
            .map((n) => n.toString())
            .toList();

        // 3. Tagihan aktif & status pembayaran milik penyewaan ini
        if (penyewaanId != null) {
          final tanggalMulaiSewa = Formatters.parseDate(
            penyewaan['tanggal_mulai'],
          );
          final tagihan = await client
              .from('tagihan')
              .select(
                'id, periode_mulai, periode_selesai, tanggal_jatuh_tempo, '
                'jumlah_tagihan, status',
              )
              .eq('penyewaan_id', penyewaanId)
              .inFilter('status', ['belum_bayar', 'terlambat', 'dibayar_sebagian'])
              .order('tanggal_jatuh_tempo', ascending: true)
              .limit(1)
              .maybeSingle();

          if (tagihan != null) {
            final tagihanId = tagihan['id']?.toString();
            final jumlah = Formatters.toNumber(tagihan['jumlah_tagihan']);
            final nominalAsli = Formatters.rupiah(jumlah);
            final periodeMulai = Formatters.parseDate(tagihan['periode_mulai']);
            final periodeSelesai = Formatters.parseDate(
              tagihan['periode_selesai'],
            );
            final jt = _resolveDueDate(
              periodeMulai,
              Formatters.parseDate(tagihan['tanggal_jatuh_tempo']),
            );
            final statusTagihan = tagihan['status']?.toString();

            // Cek status pembayaran terbaru untuk tagihan aktif
            Map<String, dynamic>? latestPay;
            if (tagihanId != null && tagihanId.isNotEmpty) {
              try {
                latestPay = await client
                    .from('pembayaran')
                    .select('status, catatan, dibayar_pada')
                    .eq('tagihan_id', tagihanId)
                    .order('dibayar_pada', ascending: false)
                    .limit(1)
                    .maybeSingle();
              } catch (e) {
                debugPrint('Dashboard pembayaran fetch: $e');
              }
            }

            final payStatus = latestPay?['status']?.toString();
            final payCatatan = latestPay?['catatan']?.toString().trim();

            if (payStatus == 'menunggu_verifikasi' ||
                payStatus == 'terverifikasi') {
              sudahDibayarPeriodeIni = true;
              statusPembayaranPeriodeIni = payStatus;
              nominalTagihan = 'Rp 0';
              billSubtitleKind = payStatus == 'menunggu_verifikasi'
                  ? _BillSubtitleKind.waitingVerification
                  : _BillSubtitleKind.paidThisMonth;
              billDueDate = null;

              final nextDate = _hitungTanggalTagihanSelanjutnya(
                periodeMulai: periodeMulai,
                periodeSelesai: periodeSelesai,
                tanggalMulaiSewa: tanggalMulaiSewa,
              );
              if (nextDate != null) {
                nextBillDate = nextDate;
                jadwalBayarDateValue = nextDate;
                jadwalBayarDateIsMonthYear = false;
                jadwalBayarTitleKind = _PayScheduleTitleKind.nextBill;
              } else {
                nextBillDate = null;
                jadwalBayarDateValue = jt;
                jadwalBayarDateIsMonthYear = false;
                jadwalBayarTitleKind = payStatus == 'menunggu_verifikasi'
                    ? _PayScheduleTitleKind.waitingVerification
                    : _PayScheduleTitleKind.paid;
              }

              if (payStatus == 'menunggu_verifikasi') {
                notifikasiList.add(
                  _TenantNotifItem(
                    titleBuilder: (ctx) => ctx.tr(
                      'Pembayaran Menunggu Verifikasi',
                      'Payment Pending Verification',
                    ),
                    subtitleBuilder: (ctx) => ctx.tr(
                      '$nominalAsli • Bukti pembayaran sedang diperiksa pemilik kos',
                      '$nominalAsli • Payment proof is being reviewed by the owner',
                    ),
                    icon: Icons.hourglass_top_rounded,
                    iconBg: const Color(0xFFFFF0C2),
                    iconColor: const Color(0xFFB55D00),
                    route: AppRoutes.tenantBuktiPembayaran,
                    isUnread: true,
                  ),
                );
              } else {
                notifikasiList.add(
                  _TenantNotifItem(
                    titleBuilder: (ctx) => ctx.tr(
                      'Pembayaran Terverifikasi',
                      'Payment Verified',
                    ),
                    subtitleBuilder: (ctx) => ctx.tr(
                      '$nominalAsli • Tagihan periode ini telah lunas',
                      '$nominalAsli • This period\'s bill is paid',
                    ),
                    icon: Icons.check_circle_rounded,
                    iconBg: const Color(0xFFDCE9D4),
                    iconColor: const Color(0xFF2E6B3E),
                    route: AppRoutes.tenantRiwayat,
                  ),
                );
              }
            } else {
              sudahDibayarPeriodeIni = false;
              statusPembayaranPeriodeIni = payStatus == 'ditolak'
                  ? 'ditolak'
                  : 'belum_bayar';
              nominalTagihan = nominalAsli;
              billSubtitleKind = _BillSubtitleKind.dueDate;
              billDueDate = jt;
              nextBillDate = null;
              jadwalBayarDateValue = jt;
              jadwalBayarDateIsMonthYear = false;
              jadwalBayarTitleKind = _PayScheduleTitleKind.paymentDue;

              if (payStatus == 'ditolak') {
                notifikasiList.add(
                  _TenantNotifItem(
                    titleBuilder: (ctx) =>
                        ctx.tr('Pembayaran Ditolak', 'Payment Rejected'),
                    subtitleBuilder: (ctx) =>
                        payCatatan != null && payCatatan.isNotEmpty
                        ? ctx.tr(
                            'Alasan: $payCatatan • Ketuk untuk kirim ulang bukti',
                            'Reason: $payCatatan • Tap to resubmit proof',
                          )
                        : ctx.tr(
                            'Bukti pembayaran ditolak pemilik kos • Ketuk untuk kirim ulang',
                            'Payment proof was rejected by the owner • Tap to resubmit',
                          ),
                    icon: Icons.error_outline_rounded,
                    iconBg: const Color(0xFFFFE3E1),
                    iconColor: const Color(0xFFC64A4A),
                    route: AppRoutes.tenantBuktiPembayaran,
                    isUnread: true,
                  ),
                );
              } else {
                notifikasiList.add(
                  _TenantNotifItem(
                    titleBuilder: (ctx) => statusTagihan == 'terlambat'
                        ? ctx.tr('Tagihan Terlambat', 'Overdue Bill')
                        : ctx.tr('Tagihan Belum Dibayar', 'Unpaid Bill'),
                    subtitleBuilder: (ctx) {
                      final jtStr = jt == null
                          ? ctx.tr('Jatuh Tempo: -', 'Due Date: -')
                          : ctx.tr(
                              'Jatuh Tempo: ${Formatters.tanggalPanjang(jt)}',
                              'Due Date: ${Formatters.tanggalPanjang(jt)}',
                            );
                      return '$nominalAsli • $jtStr';
                    },
                    icon: Icons.receipt_long_rounded,
                    iconBg: const Color(0xFFFFE3E1),
                    iconColor: const Color(0xFFC64A4A),
                    route: AppRoutes.tenantBuktiPembayaran,
                    isUnread: true,
                  ),
                );
              }
            }
          } else {
            // Tidak ada tagihan belum bayar -> cek apakah ada tagihan lunas terbaru
            Map<String, dynamic>? tagihanLunas;
            try {
              tagihanLunas = await client
                  .from('tagihan')
                  .select(
                    'id, periode_mulai, periode_selesai, tanggal_jatuh_tempo, '
                    'jumlah_tagihan, status',
                  )
                  .eq('penyewaan_id', penyewaanId)
                  .eq('status', 'lunas')
                  .order('periode_selesai', ascending: false)
                  .limit(1)
                  .maybeSingle();
            } catch (_) {}

            if (tagihanLunas != null) {
              final pm = Formatters.parseDate(tagihanLunas['periode_mulai']);
              final ps = Formatters.parseDate(tagihanLunas['periode_selesai']);
              final nextDate = _hitungTanggalTagihanSelanjutnya(
                periodeMulai: pm,
                periodeSelesai: ps,
                tanggalMulaiSewa: tanggalMulaiSewa,
              );

              sudahDibayarPeriodeIni = true;
              statusPembayaranPeriodeIni = 'lunas';
              nominalTagihan = 'Rp 0';
              billSubtitleKind = _BillSubtitleKind.paidThisMonth;
              billDueDate = null;
              if (nextDate != null) {
                nextBillDate = nextDate;
                jadwalBayarDateValue = nextDate;
                jadwalBayarDateIsMonthYear = false;
                jadwalBayarTitleKind = _PayScheduleTitleKind.nextBill;
              } else {
                nextBillDate = null;
                jadwalBayarDateValue = pm;
                jadwalBayarDateIsMonthYear = true;
                jadwalBayarTitleKind = _PayScheduleTitleKind.paid;
              }

              notifikasiList.add(
                _TenantNotifItem(
                  titleBuilder: (ctx) => ctx.tr(
                    'Pembayaran Terverifikasi',
                    'Payment Verified',
                  ),
                  subtitleBuilder: (ctx) => pm != null
                      ? ctx.tr(
                          'Tagihan ${Formatters.bulanTahun(pm)} sudah lunas',
                          'Bill for ${Formatters.bulanTahun(pm)} is paid',
                        )
                      : ctx.tr(
                          'Tagihan periode ini sudah lunas',
                          'This period\'s bill is paid',
                        ),
                  icon: Icons.check_circle_rounded,
                  iconBg: const Color(0xFFDCE9D4),
                  iconColor: const Color(0xFF2E6B3E),
                  route: AppRoutes.tenantRiwayat,
                ),
              );
            } else {
              final hargaSewa = Formatters.toNumber(
                penyewaan['harga_sewa_disepakati'],
              );
              sudahDibayarPeriodeIni = false;
              statusPembayaranPeriodeIni = 'belum_bayar';
              nextBillDate = null;
              nominalTagihan = Formatters.rupiah(hargaSewa);

              if (tanggalMulaiSewa != null) {
                final due1Month = _tambahBulan(tanggalMulaiSewa, 1);
                billSubtitleKind = _BillSubtitleKind.dueDate;
                billDueDate = due1Month;
                jadwalBayarDateValue = due1Month;
                jadwalBayarDateIsMonthYear = false;
                jadwalBayarTitleKind = _PayScheduleTitleKind.roomRentDue;
              } else {
                billSubtitleKind = _BillSubtitleKind.paidOrNoBill;
                billDueDate = null;
                jadwalBayarDateValue = null;
                jadwalBayarDateIsMonthYear = false;
                jadwalBayarTitleKind = _PayScheduleTitleKind.none;
              }
            }
          }
        }
      }

      // 4. Maintenance terdekat khusus untuk kos_id milik penghuni (strict isolation)
      DateTime? jadwalMaintDateValue;
      String? jadwalMaintJenis;
      String? jadwalMaintKamar;
      if (kosId != null && kosId.isNotEmpty) {
        try {
          final todayIso = DateTime.now().toIso8601String().split('T').first;
          final upcomingMaints = await client
              .from('maintenance')
              .select(
                'tanggal_perawatan, jenis_perawatan, catatan, teknisi, status, '
                'kamar!inner(nomor_kamar, kos_id)',
              )
              .eq('kamar.kos_id', kosId)
              .gte('tanggal_perawatan', todayIso)
              .order('tanggal_perawatan', ascending: true)
              .limit(3);

          Map<String, dynamic>? primaryMaint;
          if (upcomingMaints.isNotEmpty) {
            primaryMaint = Map<String, dynamic>.from(upcomingMaints.first);
            for (final m in upcomingMaints) {
              final tgl = Formatters.parseDate(m['tanggal_perawatan']);
              final km = (m['kamar'] as Map?)?['nomor_kamar']?.toString();
              final jenis = m['jenis_perawatan']?.toString() ?? 'Maintenance';
              final catatan = m['catatan']?.toString().trim();
              final teknisi = m['teknisi']?.toString().trim();

              notifikasiList.add(
                _TenantNotifItem(
                  titleBuilder: (ctx) => km != null
                      ? ctx.tr(
                          'Maintenance: $jenis (Kamar $km)',
                          'Maintenance: $jenis (Room $km)',
                        )
                      : 'Maintenance: $jenis',
                  subtitleBuilder: (ctx) {
                    final tglText = tgl == null
                        ? '-'
                        : Formatters.tanggalPanjang(tgl);
                    final detailParts = <String>[
                      tglText,
                      if (catatan != null && catatan.isNotEmpty) catatan,
                      if (teknisi != null && teknisi.isNotEmpty)
                        ctx.tr('Teknisi: $teknisi', 'Technician: $teknisi'),
                    ];
                    return detailParts.join(' • ');
                  },
                  icon: Icons.handyman_rounded,
                  iconBg: const Color(0xFFDCE9D4),
                  iconColor: const Color(0xFF2E6B3E),
                  route: AppRoutes.kalender,
                  isUnread: true,
                ),
              );
            }
          } else {
            // Fallback ke jadwal terakhir khusus kosId yang sama jika belum ada jadwal mendatang
            final fallbackMaint = await client
                .from('maintenance')
                .select(
                  'tanggal_perawatan, jenis_perawatan, catatan, '
                  'kamar!inner(nomor_kamar, kos_id)',
                )
                .eq('kamar.kos_id', kosId)
                .order('tanggal_perawatan', ascending: false)
                .limit(1)
                .maybeSingle();
            if (fallbackMaint != null) {
              primaryMaint = Map<String, dynamic>.from(fallbackMaint);
            }
          }

          if (primaryMaint != null) {
            jadwalMaintDateValue = Formatters.parseDate(
              primaryMaint['tanggal_perawatan'],
            );
            jadwalMaintKamar = (primaryMaint['kamar'] as Map?)?['nomor_kamar']
                ?.toString();
            jadwalMaintJenis =
                primaryMaint['jenis_perawatan']?.toString() ?? 'Maintenance';
          }
        } catch (e) {
          debugPrint('Dashboard maintenance fetch: $e');
        }
      }

      // 5. Aktivitas terbaru & notifikasi update status keluhan penghuni
      bool hasAktivitas = false;
      String? aktivitasTitleRaw;
      DateTime? aktivitasDateValue;
      String? aktivitasStatus;
      try {
        final keluhanRows = await client
            .from('laporan_kerusakan')
            .select('judul, dilaporkan_pada, status')
            .eq('pelapor_id', user.id)
            .order('dilaporkan_pada', ascending: false)
            .limit(3);

        if (keluhanRows.isNotEmpty) {
          hasAktivitas = true;
          final latest = keluhanRows.first;
          aktivitasTitleRaw = latest['judul']?.toString().trim();
          aktivitasDateValue = Formatters.parseDate(latest['dilaporkan_pada']);
          aktivitasStatus = latest['status']?.toString();

          for (final k in keluhanRows) {
            final kJudulRaw = k['judul']?.toString().trim();
            final kStatus = k['status']?.toString();
            final kTgl = Formatters.parseDate(k['dilaporkan_pada']);

            final Color kBg;
            final Color kColor;
            if (kStatus == 'selesai') {
              kBg = const Color(0xFFDCE9D4);
              kColor = const Color(0xFF2E6B3E);
            } else if (kStatus == 'ditolak') {
              kBg = const Color(0xFFFFE3E1);
              kColor = const Color(0xFFC64A4A);
            } else {
              kBg = const Color(0xFFFFF0C2);
              kColor = const Color(0xFFB54F00);
            }

            notifikasiList.add(
              _TenantNotifItem(
                titleBuilder: (ctx) {
                  final titleText = (kJudulRaw != null && kJudulRaw.isNotEmpty)
                      ? kJudulRaw
                      : ctx.tr('Laporan Keluhan', 'Complaint Report');
                  return ctx.tr('Keluhan: $titleText', 'Complaint: $titleText');
                },
                subtitleBuilder: (ctx) {
                  final kTglStr = kTgl == null
                      ? ''
                      : Formatters.tanggalPanjang(kTgl);
                  final statusLabel = _formatStatusKeluhan(ctx, kStatus);
                  return kTglStr.isNotEmpty
                      ? 'Status: $statusLabel • $kTglStr'
                      : 'Status: $statusLabel';
                },
                icon: Icons.report_problem_rounded,
                iconBg: kBg,
                iconColor: kColor,
                route: AppRoutes.tenantKeluhan,
                isUnread: kStatus == 'diproses' || kStatus == 'selesai',
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Dashboard keluhan fetch: $e');
      }

      final badgeCount = notifikasiList.where((n) => n.isUnread).length;

      if (!mounted) return;
      setState(() {
        _namaPenghuni = nama.isNotEmpty ? nama.split(' ').first : null;
        _nominalTagihan = nominalTagihan;
        _billSubtitleKind = billSubtitleKind;
        _billDueDate = billDueDate;
        _sudahDibayarPeriodeIni = sudahDibayarPeriodeIni;
        _statusPembayaranPeriodeIni = statusPembayaranPeriodeIni;
        _nextBillDate = nextBillDate;
        _nomorKamar = nomorKamar;
        _fasilitasChips = fasilitasChips;
        _fotoKamarUrl = fotoKamarUrl;
        _statusSewaRaw = statusSewaRaw;
        _jadwalBayarDateValue = jadwalBayarDateValue;
        _jadwalBayarDateIsMonthYear = jadwalBayarDateIsMonthYear;
        _jadwalBayarTitleKind = jadwalBayarTitleKind;
        _jadwalMaintDateValue = jadwalMaintDateValue;
        _jadwalMaintJenis = jadwalMaintJenis;
        _jadwalMaintKamar = jadwalMaintKamar;
        _hasAktivitas = hasAktivitas;
        _aktivitasTitleRaw = aktivitasTitleRaw;
        _aktivitasDateValue = aktivitasDateValue;
        _aktivitasStatus = aktivitasStatus;
        _daftarNotifikasi = notifikasiList;
        _unreadDbNotifIds = unreadDbIds;
        _jumlahNotifBadge = badgeCount;
      });
    } catch (e) {
      debugPrint('DashboardPage._muatDataDashboard: $e');
    }
  }

  Future<void> _tandaiNotifikasiDibaca(List<String> ids) async {
    if (ids.isEmpty ||
        !SupabaseService.isAvailable ||
        !SupabaseService.isAuthenticated) {
      return;
    }
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      await client
          .from('notifikasi')
          .update({
            'status': 'dibaca',
            'dibaca_pada': DateTime.now().toUtc().toIso8601String(),
          })
          .inFilter('id', ids)
          .eq('penerima_id', user.id);

      if (!mounted) return;
      final markedSet = ids.toSet();
      final updatedList = _daftarNotifikasi
          .map(
            (item) => item.notifId != null && markedSet.contains(item.notifId)
                ? item.copyWith(isUnread: false)
                : item,
          )
          .toList();
      setState(() {
        _daftarNotifikasi = updatedList;
        _unreadDbNotifIds = const [];
        _jumlahNotifBadge = updatedList.where((n) => n.isUnread).length;
      });
    } catch (e) {
      debugPrint('Dashboard tandai notifikasi dibaca error: $e');
    }
  }

  void _tampilkanNotifikasiPenghuni() {
    if (_unreadDbNotifIds.isNotEmpty) {
      _tandaiNotifikasiDibaca(List<String>.from(_unreadDbNotifIds));
    }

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
                    ctx.tr('Notifikasi Penghuni', 'Tenant Notifications'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  const Spacer(),
                  if (_daftarNotifikasi.isNotEmpty)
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
                          '${_daftarNotifikasi.length} Info',
                          '${_daftarNotifikasi.length} Updates',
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
              if (_daftarNotifikasi.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      ctx.tr(
                        'Belum ada notifikasi saat ini.',
                        'No notifications at the moment.',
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
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _daftarNotifikasi.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final item = _daftarNotifikasi[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: item.iconBg,
                          child: Icon(
                            item.icon,
                            color: item.iconColor,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          item.titleBuilder(ctx),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A3427),
                          ),
                        ),
                        subtitle: Text(
                          item.subtitleBuilder(ctx),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.of(context)
                              .pushNamed(item.route)
                              .then((_) {
                                if (mounted) _muatDataDashboard();
                              });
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

  @override
  Widget build(BuildContext context) {
    final displayName = _namaPenghuni ?? context.tr('Penghuni', 'Tenant');
    final jadwalBayarDate = _resolvePayScheduleDate();
    final jadwalBayarTitle = _resolvePayScheduleTitle(context);
    final jadwalMaintDate = _resolveMaintScheduleDate();
    final jadwalMaintTitle = _resolveMaintScheduleTitle(context);

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF854836),
          onRefresh: _muatDataDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Sambutan
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Halo, $displayName',
                              'Hello, $displayName',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _primaryText,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(
                              'Selamat datang kembali di KOSTARA',
                              'Welcome back to KOSTARA',
                            ),
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    KostaraNotificationButton(
                      count: _jumlahNotifBadge,
                      onTap: _tampilkanNotifikasiPenghuni,
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Kartu Tagihan Bulan Ini
                _buildBillCard(context),

                const SizedBox(height: 22),

                // Bagian Kamar Saya
                Text(
                  context.tr('Kamar Saya', 'My Room'),
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _buildRoomCard(context),

                const SizedBox(height: 22),

                // Bagian Jadwal Terdekat
                Row(
                  children: [
                    Text(
                      context.tr('Jadwal Terdekat', 'Upcoming Schedule'),
                      style: const TextStyle(
                        color: _primaryText,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.kalender),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF854836),
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 28),
                      ),
                      child: Text(
                        context.tr('Lihat Kalender', 'View Calendar'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildScheduleCard(
                  icon: Icons.receipt_long_rounded,
                  iconBg: const Color(0xFFFFE7E5),
                  iconColor: const Color(0xFFC64A4A),
                  title: context.tr('Tagihan Sewa Kos', 'Rent Bill'),
                  subtitle: jadwalBayarTitle,
                  trailingValue: _nominalTagihan,
                  metaIcon: Icons.meeting_room_outlined,
                  metaLabel: context.tr(
                    'Kamar $_nomorKamar',
                    'Room $_nomorKamar',
                  ),
                  statusKey: _sudahDibayarPeriodeIni
                      ? (_statusPembayaranPeriodeIni == 'menunggu_verifikasi'
                            ? 'menunggu'
                            : 'lunas')
                      : (jadwalBayarDate == '-' ? 'belum_ada' : 'aktif'),
                  statusLabel: _sudahDibayarPeriodeIni
                      ? (_statusPembayaranPeriodeIni == 'menunggu_verifikasi'
                            ? context.tr('Menunggu', 'Pending')
                            : context.tr('Lunas', 'Paid'))
                      : (jadwalBayarDate == '-'
                            ? context.tr('Belum Ada', 'None')
                            : context.tr('Aktif', 'Active')),
                  date: jadwalBayarDate,
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.kalender),
                ),
                const SizedBox(height: 12),
                _buildScheduleCard(
                  icon: Icons.handyman_rounded,
                  iconBg: const Color(0xFFE3F2E6),
                  iconColor: const Color(0xFF2E6B3E),
                  title: context.tr('Perawatan Kamar', 'Room Maintenance'),
                  subtitle: jadwalMaintTitle,
                  trailingValue: context.tr(
                    'Kamar $_nomorKamar',
                    'Room $_nomorKamar',
                  ),
                  metaIcon: Icons.build_outlined,
                  metaLabel: context.tr('Maintenance', 'Maintenance'),
                  statusKey: jadwalMaintDate == '-' ? 'belum_ada' : 'terjadwal',
                  statusLabel: jadwalMaintDate == '-'
                      ? context.tr('Belum Ada', 'None')
                      : context.tr('Terjadwal', 'Scheduled'),
                  date: jadwalMaintDate,
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.kalender),
                ),

                const SizedBox(height: 22),

                // Bagian Aktivitas Terbaru
                Text(
                  context.tr('Aktivitas Terbaru', 'Recent Activity'),
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _buildActivityCard(context),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: FloatingBottomNav(
        selectedIndex: _selectedIndex,
        items: [
          FloatingNavItem(
            icon: Icons.home_rounded,
            label: context.tr('Beranda', 'Home'),
          ),
          FloatingNavItem(
            icon: Icons.calendar_month_rounded,
            label: context.tr('Kalender', 'Calendar'),
          ),
          FloatingNavItem(
            icon: Icons.report_problem_rounded,
            label: context.tr('Keluhan', 'Complaints'),
          ),
          FloatingNavItem(
            icon: Icons.history_rounded,
            label: context.tr('Riwayat', 'History'),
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
              await Navigator.of(context).pushNamed(AppRoutes.kalender);
              break;
            case 2:
              await Navigator.of(context).pushNamed(AppRoutes.tenantKeluhan);
              break;
            case 3:
              await Navigator.of(context).pushNamed(AppRoutes.tenantRiwayat);
              break;
            case 4:
              await Navigator.of(context).pushNamed(AppRoutes.tenantProfil);
              break;
          }
          if (mounted) {
            setState(() => _selectedIndex = 0);
            _muatDataDashboard();
          }
        },
      ),
    );
  }

  Widget _buildBillCard(BuildContext context) {
    final jatuhTempoText = _resolveBillSubtitle(context);
    final infoTagihanSelanjutnya = _nextBillDate != null
        ? context.tr(
            'Tagihan selanjutnya: ${Formatters.tanggalPanjang(_nextBillDate!)}',
            'Next bill: ${Formatters.tanggalPanjang(_nextBillDate!)}',
          )
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE88D1E), Color(0xFF733C24)],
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Tagihan Bulan Ini', 'This Month\'s Bill'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.tr('Kamar $_nomorKamar', 'Room $_nomorKamar'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _nominalTagihan,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (_sudahDibayarPeriodeIni) ...[
                Icon(
                  _statusPembayaranPeriodeIni == 'menunggu_verifikasi'
                      ? Icons.hourglass_top_rounded
                      : Icons.check_circle_rounded,
                  size: 15,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  jatuhTempoText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (_sudahDibayarPeriodeIni && infoTagihanSelanjutnya != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.event_repeat_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      infoTagihanSelanjutnya,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!_sudahDibayarPeriodeIni &&
              _statusPembayaranPeriodeIni == 'ditolak') ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFB71C1C).withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.tr(
                        'Pembayaran ditolak — silakan bayar ulang',
                        'Payment rejected — please pay again',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          KostaraPressable(
            pressedScale: 0.97,
            child: SizedBox(
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await Navigator.of(context).pushNamed(
                    _sudahDibayarPeriodeIni
                        ? AppRoutes.tenantRiwayat
                        : AppRoutes.tenantBuktiPembayaran,
                  );
                  if (mounted) _muatDataDashboard();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2B1810),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: Icon(
                  _sudahDibayarPeriodeIni
                      ? Icons.history_rounded
                      : Icons.payment_rounded,
                  size: 18,
                ),
                label: Text(
                  _sudahDibayarPeriodeIni
                      ? context.tr(
                          'Lihat History Pembayaran',
                          'View Payment History',
                        )
                      : context.tr('Bayar Sekarang', 'Pay Now'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(BuildContext context) {
    final statusSewaLabel = _statusSewaRaw == 'menunggu_mulai'
        ? context.tr('Menunggu', 'Pending')
        : context.tr('Aktif', 'Active');

    return Container(
      decoration: BoxDecoration(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: _fotoKamarUrl != null && _fotoKamarUrl!.isNotEmpty
                    ? Image.network(
                        _fotoKamarUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: _buildRoomImageFallback,
                      )
                    : Image.asset(
                        'assets/kamar_1_2.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: _buildRoomImageFallback,
                      ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _activeBadgeBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusSewaLabel,
                    style: const TextStyle(
                      color: _activeBadgeText,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Kamar $_nomorKamar', 'Room $_nomorKamar'),
                  style: const TextStyle(
                    color: Color(0xFF382017),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (_fasilitasChips.isEmpty)
                  Text(
                    context.tr(
                      'Belum ada fasilitas terdaftar',
                      'No facilities listed yet',
                    ),
                    style: const TextStyle(color: _mutedText, fontSize: 12),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _fasilitasChips
                        .map(
                          (f) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0D4),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              f,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _primaryText,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildRoomImageFallback(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return Container(
      color: const Color(0xFFE8DCC8),
      alignment: Alignment.center,
      child: const Icon(Icons.bed_rounded, size: 48, color: _primaryText),
    );
  }

  ({Color bg, Color border, Color text}) _statusPillPalette(String status) {
    final s = status.trim().toLowerCase();
    if (s == 'lunas' || s == 'selesai' || s == 'terverifikasi') {
      return (
        bg: const Color(0xFFE5F6EA),
        border: const Color(0xFFB7E4C7),
        text: const Color(0xFF1F7A45),
      );
    }
    if (s == 'terjadwal' || s == 'proses' || s == 'diproses') {
      return (
        bg: const Color(0xFFE8F1FD),
        border: const Color(0xFFBFD8FA),
        text: const Color(0xFF2563EB),
      );
    }
    if (s == 'menunggu' || s == 'aktif') {
      return (
        bg: const Color(0xFFFFF5D6),
        border: const Color(0xFFF3D58D),
        text: const Color(0xFFB06500),
      );
    }
    if (s == 'dilaporkan' || s == 'terlambat' || s == 'ditolak') {
      return (
        bg: const Color(0xFFFDE8E8),
        border: const Color(0xFFF5BFC0),
        text: const Color(0xFFB42318),
      );
    }
    return (
      bg: const Color(0xFFF5EBDC),
      border: const Color(0xFFE2D3B8),
      text: _mutedText,
    );
  }

  Widget _buildDottedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 3.0;
        const dashSpace = 4.0;
        final count = (constraints.maxWidth / (dashWidth + dashSpace))
            .floor()
            .clamp(1, 100);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: dashWidth,
              height: 1.2,
              decoration: BoxDecoration(
                color: const Color(0xFFE3D4B9),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScheduleCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String trailingValue,
    required IconData metaIcon,
    required String metaLabel,
    required String statusKey,
    required String statusLabel,
    required String date,
    required VoidCallback onTap,
  }) {
    final pill = _statusPillPalette(statusKey);

    return KostaraPressable(
      pressedScale: 0.98,
      child: Material(
        color: _cardBackground,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: iconColor.withValues(alpha: 0.1),
          highlightColor: const Color(0xFFFFF0D4).withValues(alpha: 0.4),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _cardBorder.withValues(alpha: 0.9)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.045),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 21, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF2B1810),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            trailingValue,
                            style: const TextStyle(
                              color: Color(0xFF2B1810),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _mutedText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildDottedDivider(),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(metaIcon, size: 14, color: _mutedText),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    metaLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _mutedText,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pill.bg,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: pill.border,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(
                                      color: pill.text,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            date,
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityCard(BuildContext context) {
    final aktivitasTitle = !_hasAktivitas
        ? context.tr('Belum ada laporan keluhan', 'No complaint reports yet')
        : ((_aktivitasTitleRaw != null && _aktivitasTitleRaw!.isNotEmpty)
              ? _aktivitasTitleRaw!
              : context.tr('Laporan Keluhan', 'Complaint Report'));
    final aktivitasDate = _aktivitasDateValue == null
        ? '-'
        : Formatters.tanggalPanjang(_aktivitasDateValue!);
    final aktivitasStatusLabel = _aktivitasStatus == null
        ? context.tr('Belum Ada', 'None')
        : _formatStatusKeluhan(context, _aktivitasStatus);

    return _buildScheduleCard(
      icon: Icons.report_problem_rounded,
      iconBg: const Color(0xFFFFF0C8),
      iconColor: const Color(0xFFB54F00),
      title: aktivitasTitle,
      subtitle: context.tr(
        'Laporan keluhan penghuni',
        'Tenant complaint report',
      ),
      trailingValue: context.tr('Kamar $_nomorKamar', 'Room $_nomorKamar'),
      metaIcon: Icons.assignment_outlined,
      metaLabel: context.tr('Keluhan', 'Complaint'),
      statusKey: _aktivitasStatus ?? 'belum_ada',
      statusLabel: aktivitasStatusLabel,
      date: aktivitasDate,
      onTap: () async {
        await Navigator.of(context).pushNamed(AppRoutes.tenantKeluhan);
        if (mounted) _muatDataDashboard();
      },
    );
  }
}
