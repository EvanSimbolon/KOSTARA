import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/auth_service.dart';
import 'package:kostara/data/services/maintenance_service.dart';
import 'package:kostara/data/services/supabase_service.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

/// Menghilangkan agenda duplikat pada kalender saat keluhan penghuni yang
/// diproses juga menghasilkan baris cermin di tabel `maintenance`.
/// Informasi tambahan dari baris maintenance (seperti teknisi, foto bukti
/// penyelesaian, atau status selesai) digabung ke entri keluhan sehingga
/// kalender hanya menampilkan satu agenda terpadu per laporan.
List<Map<String, dynamic>> deduplicateKeluhanMaintenanceAgenda(
  List<Map<String, dynamic>> items,
) {
  String norm(dynamic raw) => (raw?.toString() ?? '').trim().toLowerCase();

  String extractMaintenanceJenis(Map<String, dynamic> m) {
    final rawJenis = norm(m['jenis_perawatan']);
    if (rawJenis.isNotEmpty) return rawJenis;
    final judul = norm(m['judul']);
    final bulletIdx = judul.indexOf(' • kamar ');
    if (bulletIdx > 0) return judul.substring(0, bulletIdx).trim();
    return judul;
  }

  final keluhanClones = <int, Map<String, dynamic>>{};
  for (var i = 0; i < items.length; i++) {
    if (items[i]['tipe'] == 'keluhan') {
      keluhanClones[i] = Map<String, dynamic>.from(items[i]);
    }
  }

  bool matchesKeluhan(Map<String, dynamic> m, Map<String, dynamic> k) {
    final mCatatan = norm(m['catatan']);
    if (!MaintenanceService.isCatatanDariKeluhan(mCatatan)) return false;

    final mKamar = norm(m['kamar']);
    final kKamar = norm(k['kamar']);
    final kamarCocok =
        mKamar.isEmpty ||
        kKamar.isEmpty ||
        mKamar == '-' ||
        kKamar == '-' ||
        mKamar == kKamar;
    if (!kamarCocok) return false;

    final kJudul = norm(k['judul']);
    if (kJudul.isEmpty) return false;
    final kFasilitas = norm(k['fasilitas']);
    final expectedJenis = kFasilitas.isNotEmpty
        ? '$kJudul ($kFasilitas)'
        : '$kJudul (-)';
    final mJenis = extractMaintenanceJenis(m);
    final jenisCocok =
        mJenis == expectedJenis ||
        mJenis == kJudul ||
        mJenis.startsWith('$kJudul (');
    if (!jenisCocok) return false;

    final kPelapor = norm(k['pelapor']);
    final kCatatan = norm(k['catatan']);
    final colonIdx = mCatatan.indexOf(':');
    if (colonIdx > 'dari keluhan '.length && kPelapor.isNotEmpty) {
      final mPelapor = mCatatan
          .substring('dari keluhan '.length, colonIdx)
          .trim();
      if (mPelapor.isNotEmpty && mPelapor != kPelapor) {
        return false;
      }
    }
    if (colonIdx > 0 && kCatatan.isNotEmpty && kCatatan != '-') {
      final mDesc = mCatatan.substring(colonIdx + 1).trim();
      if (mDesc.isNotEmpty &&
          mDesc != '-' &&
          !mDesc.contains(kCatatan) &&
          !kCatatan.contains(mDesc)) {
        return false;
      }
    }
    return true;
  }

  final skippedMaintenanceIndices = <int>{};
  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    if (item['tipe'] != 'maintenance') continue;

    Map<String, dynamic>? matchedKeluhan;
    for (final k in keluhanClones.values) {
      if (matchesKeluhan(item, k)) {
        matchedKeluhan = k;
        break;
      }
    }

    if (matchedKeluhan != null) {
      skippedMaintenanceIndices.add(i);

      final mTeknisi = item['teknisi']?.toString().trim();
      final kTeknisi = matchedKeluhan['teknisi']?.toString().trim();
      if ((kTeknisi == null || kTeknisi.isEmpty) &&
          mTeknisi != null &&
          mTeknisi.isNotEmpty) {
        matchedKeluhan['teknisi'] = mTeknisi;
      }

      final mFoto = item['foto_selesai_url']?.toString().trim();
      final kFoto = matchedKeluhan['foto_selesai_url']?.toString().trim();
      if ((kFoto == null || kFoto.isEmpty) &&
          mFoto != null &&
          mFoto.isNotEmpty) {
        matchedKeluhan['foto_selesai_url'] = mFoto;
      }

      if (norm(item['status']) == 'selesai' &&
          norm(matchedKeluhan['status']) != 'selesai') {
        matchedKeluhan['status'] = 'selesai';
      }
    }
  }

  final result = <Map<String, dynamic>>[];
  for (var i = 0; i < items.length; i++) {
    if (skippedMaintenanceIndices.contains(i)) continue;
    if (keluhanClones.containsKey(i)) {
      result.add(keluhanClones[i]!);
    } else {
      result.add(items[i]);
    }
  }
  return result;
}

class KalenderScreen extends StatefulWidget {
  const KalenderScreen({super.key});

  @override
  State<KalenderScreen> createState() => _KalenderScreenState();
}

class _KalenderScreenState extends State<KalenderScreen> {
  // Palet warna tema hangat Kostara (#DF871F)
  static const Color _background = Color(0xFFFFF7D4);
  static const Color _brandOrange = Color(0xFFDF871F);
  static const Color _brandOrangeDark = Color(0xFFB96A10);
  static const Color _cardCream = Color(0xFFFFFBF3);
  static const Color _cardBorder = Color(0xFFDEC9A4);
  static const Color _primaryText = Color(0xFF4C3D3D);
  static const Color _mutedText = Color(0xFF7D6A58);

  // Warna kategori agenda
  static const Color _tagihanColor = Color(0xFFD94B4B);
  static const Color _maintenanceColor = Color(0xFF2E9E5B);
  static const Color _keluhanColor = Color(0xFF7C5CFC);
  static const Color _acaraColor = Color(0xFF2E86DE);

  static const List<String> _monthNamesId = [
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

  static const List<String> _monthNamesEn = [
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

  static const List<String> _shortMonthNamesId = [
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

  static const List<String> _shortMonthNamesEn = [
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

  static const List<String> _dayNamesId = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _dayNamesEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _weekdaysId = [
    'Min',
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
  ];

  static const List<String> _weekdaysEn = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  List<String> get _monthNames =>
      KostaraLocaleService.instance.isEnglish ? _monthNamesEn : _monthNamesId;

  List<String> get _shortMonthNames => KostaraLocaleService.instance.isEnglish
      ? _shortMonthNamesEn
      : _shortMonthNamesId;

  List<String> get _dayNames =>
      KostaraLocaleService.instance.isEnglish ? _dayNamesEn : _dayNamesId;

  List<String> get _weekdays =>
      KostaraLocaleService.instance.isEnglish ? _weekdaysEn : _weekdaysId;

  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  bool _filterBySelectedDate = false;
  late Future<List<Map<String, dynamic>>> _agendaFuture;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _agendaFuture = _fetchAgendaKalender();
  }

  Future<void> _refreshAgenda() async {
    final future = _fetchAgendaKalender();
    setState(() {
      _agendaFuture = future;
    });
    await future;
  }

  /// Memformat nominal angka menjadi format rupiah bertitik (contoh: Rp 1.000.000)
  String _formatRupiah(dynamic nilai) {
    final angka = double.tryParse(nilai?.toString() ?? '0')?.toInt() ?? 0;
    final formatted = angka.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }

  DateTime? _parseLocalDateTime(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final parsed = DateTime.tryParse(str);
    return parsed?.toLocal();
  }

  String _formatLongDate(DateTime date, {bool withDayName = true}) {
    final datePart = '${date.day} ${_monthNames[date.month - 1]} ${date.year}';
    if (!withDayName) return datePart;
    final dayName = _dayNames[(date.weekday - 1).clamp(0, 6)];
    return '$dayName, $datePart';
  }

  String _formatDateTimeShort(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dateText = '${dt.day} ${_shortMonthNames[dt.month - 1]} ${dt.year}';
    if (dt.hour == 0 && dt.minute == 0) return dateText;
    return '$dateText • $hh:$mm';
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
    if (jatuhTempo == null) return null;
    return DateTime(jatuhTempo.year, jatuhTempo.month, jatuhTempo.day);
  }

  String _formatStatusLabel(String? rawStatus, String? tipe) {
    final normalized = (rawStatus ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return switch (tipe) {
        'pembayaran' => kostaraTr('Belum Bayar', 'Unpaid'),
        'maintenance' => kostaraTr('Terjadwal', 'Scheduled'),
        'keluhan' => kostaraTr('Dilaporkan', 'Reported'),
        _ => kostaraTr('Terjadwal', 'Scheduled'),
      };
    }
    return switch (normalized) {
      'belum_bayar' => kostaraTr('Belum Bayar', 'Unpaid'),
      'dibayar_sebagian' => kostaraTr('Dibayar Sebagian', 'Partially Paid'),
      'terlambat' => kostaraTr('Terlambat', 'Overdue'),
      'lunas' => kostaraTr('Lunas', 'Paid'),
      'dilaporkan' => kostaraTr('Dilaporkan', 'Reported'),
      'diproses' || 'proses' => kostaraTr('Diproses', 'In Progress'),
      'selesai' => kostaraTr('Selesai', 'Completed'),
      'terjadwal' => kostaraTr('Terjadwal', 'Scheduled'),
      'dibatalkan' => kostaraTr('Dibatalkan', 'Cancelled'),
      'ditolak' => kostaraTr('Ditolak', 'Rejected'),
      _ =>
        rawStatus!.trim()[0].toUpperCase() +
            rawStatus.trim().substring(1).replaceAll('_', ' '),
    };
  }

  Color _categoryColor(String? tipe) {
    return switch (tipe) {
      'pembayaran' => _tagihanColor,
      'maintenance' => _maintenanceColor,
      'keluhan' => _keluhanColor,
      _ => _acaraColor,
    };
  }

  String _categoryLabel(String? tipe) {
    return switch (tipe) {
      'pembayaran' => kostaraTr('Tagihan', 'Bill'),
      'maintenance' => kostaraTr('Maintenance', 'Maintenance'),
      'keluhan' => kostaraTr('Keluhan', 'Complaint'),
      _ => kostaraTr('Acara', 'Event'),
    };
  }

  IconData _categoryIcon(String? tipe) {
    return switch (tipe) {
      'pembayaran' => Icons.receipt_long_rounded,
      'maintenance' => Icons.build_circle_rounded,
      'keluhan' => Icons.report_problem_rounded,
      _ => Icons.event_available_rounded,
    };
  }

  Color _statusBgColor(String? rawStatus) {
    final s = (rawStatus ?? '').trim().toLowerCase();
    if (s == 'selesai' || s == 'lunas') {
      return const Color(0xFFD9F3DF);
    }
    if (s == 'terlambat' || s == 'belum_bayar' || s == 'dibatalkan') {
      return const Color(0xFFFDE2E2);
    }
    if (s == 'diproses' || s == 'proses' || s == 'dibayar_sebagian') {
      return const Color(0xFFFFEED2);
    }
    return const Color(0xFFECE7FF);
  }

  Color _statusTextColor(String? rawStatus) {
    final s = (rawStatus ?? '').trim().toLowerCase();
    if (s == 'selesai' || s == 'lunas') {
      return const Color(0xFF1F7A45);
    }
    if (s == 'terlambat' || s == 'belum_bayar' || s == 'dibatalkan') {
      return const Color(0xFFB42318);
    }
    if (s == 'diproses' || s == 'proses' || s == 'dibayar_sebagian') {
      return const Color(0xFFA65A00);
    }
    return const Color(0xFF5B3FD6);
  }

  /// Mengambil agenda dari Supabase (Tagihan, Maintenance, Keluhan, Acara)
  Future<List<Map<String, dynamic>>> _fetchAgendaKalender() async {
    if (!SupabaseService.isAvailable) return const [];
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null) return const [];

    final role = await const AuthService().currentRole();
    final isTenant = role == 'penghuni';
    final List<Map<String, dynamic>> combinedAgenda = [];

    // 0. Resolusi kos_id secara ketat sesuai akun (multi-tenant isolation)
    final allowedKosIdsSet = <String>{};
    String? tenantRoomNumber;
    try {
      if (!isTenant) {
        final kosRows = await supabase
            .from('kos')
            .select('id')
            .eq('pemilik_id', user.id);
        for (final r in kosRows) {
          if (r['id'] != null) allowedKosIdsSet.add(r['id'].toString());
        }
        final anggotaRows = await supabase
            .from('anggota_kos')
            .select('kos_id')
            .eq('pengguna_id', user.id)
            .eq('peran', 'pemilik')
            .eq('status', 'aktif');
        for (final r in anggotaRows) {
          if (r['kos_id'] != null) allowedKosIdsSet.add(r['kos_id'].toString());
        }
      } else {
        final sewaRows = await supabase
            .from('penyewaan')
            .select('kamar!inner ( nomor_kamar, kos_id )')
            .eq('penghuni_id', user.id)
            .inFilter('status', ['aktif', 'menunggu_mulai']);
        for (final r in sewaRows) {
          final kamar = r['kamar'] as Map<String, dynamic>?;
          final kid = kamar?['kos_id']?.toString();
          if (kid != null && kid.isNotEmpty) allowedKosIdsSet.add(kid);
          final noKamar = kamar?['nomor_kamar']?.toString();
          if (tenantRoomNumber == null &&
              noKamar != null &&
              noKamar.isNotEmpty) {
            tenantRoomNumber = noKamar;
          }
        }
        final anggotaRows = await supabase
            .from('anggota_kos')
            .select('kos_id')
            .eq('pengguna_id', user.id)
            .eq('status', 'aktif');
        for (final r in anggotaRows) {
          if (r['kos_id'] != null) allowedKosIdsSet.add(r['kos_id'].toString());
        }
      }
    } catch (e) {
      debugPrint('Error fetch kos_id kalender: $e');
    }
    final allowedKosIds = allowedKosIdsSet.toList();

    // 1. Ambil data jatuh tempo tagihan (H+30 / 1 bulan dari mulai sewa)
    try {
      if (isTenant || allowedKosIds.isNotEmpty) {
        var query = supabase
            .from('tagihan')
            .select('''
              id,
              periode_mulai,
              periode_selesai,
              tanggal_jatuh_tempo,
              jumlah_tagihan,
              status,
              penyewaan!inner (
                id,
                penghuni_id,
                pengguna ( nama_lengkap ),
                kamar!inner ( nomor_kamar, kos_id )
              )
            ''')
            .inFilter('status', ['belum_bayar', 'terlambat', 'dibayar_sebagian']);
        if (isTenant) {
          query = query.eq('penyewaan.penghuni_id', user.id);
        } else {
          query = query.inFilter('penyewaan.kamar.kos_id', allowedKosIds);
        }

        final tagihan = await query;

        for (final t in tagihan) {
          final periodeMulai = _parseLocalDateTime(t['periode_mulai']);
          final periodeSelesai = _parseLocalDateTime(t['periode_selesai']);
          final rawJatuhTempo = _parseLocalDateTime(t['tanggal_jatuh_tempo']);
          final dueDate = _resolveDueDate(periodeMulai, rawJatuhTempo);

          if (dueDate != null) {
            final penyewaan = t['penyewaan'] as Map<String, dynamic>?;
            final rawNama =
                penyewaan?['pengguna']?['nama_lengkap']?.toString().trim();
            final hasCustomNama = rawNama != null && rawNama.isNotEmpty;
            final nama = hasCustomNama ? rawNama : 'Penghuni';
            final kamar =
                penyewaan?['kamar']?['nomor_kamar']?.toString() ?? '-';
            final nominalFormatted = _formatRupiah(t['jumlah_tagihan']);
            final statusTagihan = t['status']?.toString() ?? 'belum_bayar';

            String? periodeInfo;
            if (periodeMulai != null && periodeSelesai != null) {
              periodeInfo =
                  'Periode ${periodeMulai.day} ${_shortMonthNamesId[periodeMulai.month - 1]} ${periodeMulai.year} - ${periodeSelesai.day} ${_shortMonthNamesId[periodeSelesai.month - 1]} ${periodeSelesai.year}';
            }

            combinedAgenda.add({
              'id': t['id']?.toString(),
              'tanggal': dueDate,
              'judul': isTenant
                  ? 'Jatuh Tempo - $nominalFormatted'
                  : 'Jatuh Tempo: $nama (Kamar $kamar)',
              'catatan': periodeInfo ??
                  (statusTagihan == 'terlambat'
                      ? 'Tagihan sewa bulanan telah melewati tanggal jatuh tempo. Mohon segera lakukan pembayaran.'
                      : 'Tagihan sewa bulanan untuk Kamar $kamar sebesar $nominalFormatted.'),
              'nominal': nominalFormatted,
              'kamar': kamar,
              'pelapor': isTenant ? null : nama,
              'has_custom_pelapor': hasCustomNama,
              'is_tenant': isTenant,
              'periode_mulai': periodeMulai,
              'periode_selesai': periodeSelesai,
              'status': statusTagihan,
              'tipe': 'pembayaran',
            });
          }
        }

        // Fallback jika penyewaan aktif belum punya baris tagihan
        if (isTenant) {
          final semuaTagihan = await supabase
              .from('tagihan')
              .select('id, penyewaan!inner ( penghuni_id )')
              .eq('penyewaan.penghuni_id', user.id)
              .limit(1);
          if (semuaTagihan.isEmpty) {
            final sewa = await supabase
                .from('penyewaan')
                .select(
                  'tanggal_mulai, harga_sewa_disepakati, kamar ( nomor_kamar )',
                )
                .eq('penghuni_id', user.id)
                .inFilter('status', ['aktif', 'menunggu_mulai'])
                .order('tanggal_mulai', ascending: true)
                .limit(1)
                .maybeSingle();

            if (sewa?['tanggal_mulai'] != null) {
              final mulai = _parseLocalDateTime(sewa!['tanggal_mulai']);
              if (mulai != null) {
                final jatuhTempo = DateTime(
                  mulai.year,
                  mulai.month + 1,
                  mulai.day,
                );
                final kamar = sewa['kamar'] as Map<String, dynamic>?;
                final nomorKamar = kamar?['nomor_kamar']?.toString() ?? '-';
                final nominal = _formatRupiah(sewa['harga_sewa_disepakati']);
                combinedAgenda.add({
                  'tanggal': jatuhTempo,
                  'judul': 'Jatuh Tempo - $nominal',
                  'catatan':
                      'Estimasi 1 bulan sejak mulai sewa (${mulai.day} ${_shortMonthNamesId[mulai.month - 1]} ${mulai.year}) • Kamar $nomorKamar',
                  'nominal': nominal,
                  'kamar': nomorKamar,
                  'is_tenant': true,
                  'is_fallback_sewa': true,
                  'sewa_mulai': mulai,
                  'status': 'belum_bayar',
                  'tipe': 'pembayaran',
                });
              }
            }
          }
        } else if (allowedKosIds.isNotEmpty) {
          final sewaAktif = await supabase
              .from('penyewaan')
              .select(
                'id, tanggal_mulai, harga_sewa_disepakati, '
                'pengguna ( nama_lengkap ), '
                'kamar!inner ( nomor_kamar, kos_id )',
              )
              .inFilter('kamar.kos_id', allowedKosIds)
              .inFilter('status', ['aktif', 'menunggu_mulai']);

          final sewaIds = sewaAktif
              .map((s) => s['id']?.toString())
              .whereType<String>()
              .toList();

          if (sewaIds.isNotEmpty) {
            final existingTagihan = await supabase
                .from('tagihan')
                .select('penyewaan_id')
                .inFilter('penyewaan_id', sewaIds);
            final sewaWithTagihan = existingTagihan
                .map((e) => e['penyewaan_id']?.toString())
                .whereType<String>()
                .toSet();

            for (final s in sewaAktif) {
              final sid = s['id']?.toString();
              if (sid == null || sewaWithTagihan.contains(sid)) continue;
              final mulai = _parseLocalDateTime(s['tanggal_mulai']);
              if (mulai == null) continue;
              final jatuhTempo = DateTime(
                mulai.year,
                mulai.month + 1,
                mulai.day,
              );
              final rawNama =
                  (s['pengguna'] as Map?)?['nama_lengkap']?.toString().trim();
              final hasCustomNama = rawNama != null && rawNama.isNotEmpty;
              final nama = hasCustomNama ? rawNama : 'Penghuni';
              final nomorKamar =
                  (s['kamar'] as Map?)?['nomor_kamar']?.toString() ?? '-';
              final nominal = _formatRupiah(s['harga_sewa_disepakati']);
              combinedAgenda.add({
                'tanggal': jatuhTempo,
                'judul': 'Jatuh Tempo: $nama (Kamar $nomorKamar)',
                'catatan':
                    'Estimasi 1 bulan sejak mulai sewa (${mulai.day} ${_shortMonthNamesId[mulai.month - 1]} ${mulai.year})',
                'nominal': nominal,
                'kamar': nomorKamar,
                'pelapor': nama,
                'has_custom_pelapor': hasCustomNama,
                'is_tenant': false,
                'is_fallback_sewa': true,
                'sewa_mulai': mulai,
                'status': 'belum_bayar',
                'tipe': 'pembayaran',
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetch tagihan kalender: $e');
    }

    // 2. Ambil jadwal pemeliharaan (Maintenance) + foto_url khusus kos milik user
    var maintenanceDitemukan = false;
    if (allowedKosIds.isNotEmpty) {
      try {
        List<dynamic> maintenance;
        try {
          maintenance = await supabase
              .from('maintenance')
              .select(
                'id, tanggal_perawatan, jenis_perawatan, status, catatan, '
                'teknisi, foto_url, kamar!inner ( nomor_kamar, kos_id )',
              )
              .inFilter('kamar.kos_id', allowedKosIds);
        } catch (_) {
          // Fallback jika kolom foto_url belum tersedia
          maintenance = await supabase
              .from('maintenance')
              .select(
                'id, tanggal_perawatan, jenis_perawatan, status, catatan, '
                'teknisi, kamar!inner ( nomor_kamar, kos_id )',
              )
              .inFilter('kamar.kos_id', allowedKosIds);
        }

        for (final raw in maintenance) {
          final m = Map<String, dynamic>.from(raw as Map);
          final parsed = _parseLocalDateTime(m['tanggal_perawatan']);
          if (parsed == null) continue;

          final kamar = m['kamar'];
          final nomorKamar = kamar is Map
              ? kamar['nomor_kamar']?.toString()
              : null;
          final rawJenis = m['jenis_perawatan']?.toString().trim();
          final hasCustomJenis = rawJenis != null && rawJenis.isNotEmpty;
          final jenis = hasCustomJenis ? rawJenis : 'Maintenance Fasilitas';
          final status = m['status']?.toString().trim();
          final catatan = m['catatan']?.toString().trim();
          final teknisi = m['teknisi']?.toString().trim();
          final fotoUrl = m['foto_url']?.toString().trim();

          final judul = [
            jenis,
            if (nomorKamar != null && nomorKamar.isNotEmpty)
              'Kamar $nomorKamar',
          ].join(' • ');

          combinedAgenda.add({
            'id': m['id']?.toString(),
            'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
            'judul': judul,
            'jenis_perawatan': jenis,
            'has_custom_jenis': hasCustomJenis,
            'catatan': catatan != null && catatan.isNotEmpty ? catatan : null,
            'teknisi': teknisi != null && teknisi.isNotEmpty ? teknisi : null,
            'kamar': nomorKamar,
            'status': status ?? 'Terjadwal',
            'foto_selesai_url':
                fotoUrl != null && fotoUrl.isNotEmpty ? fotoUrl : null,
            'tipe': 'maintenance',
          });
          maintenanceDitemukan = true;
        }
      } catch (e) {
        debugPrint('Error fetch maintenance kalender: $e');
      }

      // Fallback untuk database lama yang masih memakai jadwal_pemeliharaan
      if (!maintenanceDitemukan) {
        try {
          final maintenance = await supabase
              .from('jadwal_pemeliharaan')
              .select(
                'id, jadwal_pada, jenis_pemeliharaan, deskripsi, status, '
                'fasilitas_kamar!inner ( kamar!inner ( nomor_kamar, kos_id ) )',
              )
              .inFilter('fasilitas_kamar.kamar.kos_id', allowedKosIds);

          for (final raw in maintenance) {
            final m = Map<String, dynamic>.from(raw as Map);
            final parsed = _parseLocalDateTime(m['jadwal_pada']);
            if (parsed == null) continue;

            final fasilitas = m['fasilitas_kamar'];
            final kamar = fasilitas is Map ? fasilitas['kamar'] : null;
            final nomorKamar = kamar is Map
                ? kamar['nomor_kamar']?.toString()
                : null;
            final rawJenis = m['jenis_pemeliharaan']?.toString().trim();
            final hasCustomJenis = rawJenis != null && rawJenis.isNotEmpty;
            final jenis = hasCustomJenis ? rawJenis : 'Maintenance Fasilitas';
            final deskripsi = m['deskripsi']?.toString().trim();
            combinedAgenda.add({
              'id': m['id']?.toString(),
              'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
              'judul': [
                jenis,
                if (nomorKamar != null && nomorKamar.isNotEmpty)
                  'Kamar $nomorKamar',
              ].join(' • '),
              'jenis_perawatan': jenis,
              'has_custom_jenis': hasCustomJenis,
              'catatan': deskripsi != null && deskripsi.isNotEmpty
                  ? deskripsi
                  : null,
              'kamar': nomorKamar,
              'status': m['status']?.toString().trim() ?? 'Terjadwal',
              'tipe': 'maintenance',
            });
          }
        } catch (e) {
          debugPrint('Error fetch jadwal pemeliharaan kalender: $e');
        }
      }
    }

    // 3. Ambil Keluhan (laporan_kerusakan) scoped ketat ke akun/kos user
    try {
      if (isTenant || allowedKosIds.isNotEmpty) {
        final kamarByPelapor = <String, String>{};
        final pelaporDiKosPemilik = <String>{};

        if (!isTenant && allowedKosIds.isNotEmpty) {
          try {
            final sewaRows = await supabase
                .from('penyewaan')
                .select(
                  'penghuni_id, status, kamar!inner ( nomor_kamar, kos_id )',
                )
                .inFilter('kamar.kos_id', allowedKosIds)
                .order('tanggal_mulai', ascending: false);

            final activeRows = <Map<String, dynamic>>[];
            final otherRows = <Map<String, dynamic>>[];
            for (final raw in sewaRows) {
              final row = Map<String, dynamic>.from(raw as Map);
              final st = (row['status']?.toString() ?? '').toLowerCase();
              if (st == 'aktif') {
                activeRows.add(row);
              } else {
                otherRows.add(row);
              }
            }

            for (final row in [...activeRows, ...otherRows]) {
              final pid = row['penghuni_id']?.toString();
              final kamar = row['kamar'] as Map<String, dynamic>?;
              final nomor = kamar?['nomor_kamar']?.toString();
              if (pid != null && pid.isNotEmpty) {
                pelaporDiKosPemilik.add(pid);
                if (nomor != null &&
                    nomor.isNotEmpty &&
                    !kamarByPelapor.containsKey(pid)) {
                  kamarByPelapor[pid] = nomor;
                }
              }
            }
          } catch (e) {
            debugPrint('Error fetch penyewaan lookup keluhan kalender: $e');
          }
        }

        List<dynamic> keluhanRows;
        Future<List<dynamic>> runKeluhanQuery(String columns) {
          var q = supabase.from('laporan_kerusakan').select(columns);
          if (isTenant) {
            q = q.eq('pelapor_id', user.id);
          }
          return q.order('dilaporkan_pada', ascending: false);
        }

        try {
          keluhanRows = await runKeluhanQuery(
            'id, pelapor_id, judul, deskripsi, status, dilaporkan_pada, '
            'diselesaikan_pada, fasilitas_nama, foto_url, foto_selesai_url, '
            'pengguna!laporan_kerusakan_pelapor_id_fkey ( nama_lengkap ), '
            'fasilitas_kamar ( kamar ( nomor_kamar, kos_id ), '
            'jenis_fasilitas ( nama_fasilitas ) )',
          );
        } catch (_) {
          try {
            // Fallback jika kolom foto_selesai_url belum dimigrasi
            keluhanRows = await runKeluhanQuery(
              'id, pelapor_id, judul, deskripsi, status, dilaporkan_pada, '
              'diselesaikan_pada, fasilitas_nama, foto_url, '
              'pengguna!laporan_kerusakan_pelapor_id_fkey ( nama_lengkap ), '
              'fasilitas_kamar ( kamar ( nomor_kamar, kos_id ), '
              'jenis_fasilitas ( nama_fasilitas ) )',
            );
          } catch (_) {
            // Fallback jika kolom foto_url / fasilitas_nama belum dimigrasi
            keluhanRows = await runKeluhanQuery(
              'id, pelapor_id, judul, deskripsi, status, dilaporkan_pada, '
              'diselesaikan_pada, '
              'pengguna!laporan_kerusakan_pelapor_id_fkey ( nama_lengkap ), '
              'fasilitas_kamar ( kamar ( nomor_kamar, kos_id ), '
              'jenis_fasilitas ( nama_fasilitas ) )',
            );
          }
        }

        for (final raw in keluhanRows) {
          final row = Map<String, dynamic>.from(raw as Map);
          final pelaporId = row['pelapor_id']?.toString() ?? '';
          final pengguna = row['pengguna'] as Map<String, dynamic>?;
          final fk = row['fasilitas_kamar'] as Map<String, dynamic>?;
          final fkKamar = fk?['kamar'] as Map<String, dynamic>?;
          final fkJenis = fk?['jenis_fasilitas'] as Map<String, dynamic>?;

          if (!isTenant) {
            final fkKosId = fkKamar?['kos_id']?.toString();
            final cocokKos =
                (fkKosId != null && allowedKosIds.contains(fkKosId)) ||
                pelaporDiKosPemilik.contains(pelaporId);
            if (!cocokKos) continue;
          }

          final statusRaw =
              (row['status']?.toString() ?? 'dilaporkan').trim().toLowerCase();
          final dilaporkanPada = _parseLocalDateTime(row['dilaporkan_pada']);
          final diselesaikanPada = _parseLocalDateTime(
            row['diselesaikan_pada'],
          );

          // Keluhan selesai tampil di tanggal diselesaikan (fallback dilaporkan_pada);
          // keluhan aktif tampil di tanggal dilaporkan_pada.
          final DateTime? eventDate = statusRaw == 'selesai'
              ? (diselesaikanPada ?? dilaporkanPada)
              : dilaporkanPada;
          if (eventDate == null) continue;

          final nomorKamar =
              fkKamar?['nomor_kamar']?.toString() ??
              (isTenant ? tenantRoomNumber : kamarByPelapor[pelaporId]);
          final fasilitasNama =
              fkJenis?['nama_fasilitas']?.toString() ??
              row['fasilitas_nama']?.toString();
          final rawPelapor = pengguna?['nama_lengkap']?.toString().trim();
          final hasCustomPelapor = rawPelapor != null && rawPelapor.isNotEmpty;
          final namaPelapor = hasCustomPelapor ? rawPelapor : 'Penghuni';
          final rawJudul = row['judul']?.toString().trim();
          final hasCustomJudul = rawJudul != null && rawJudul.isNotEmpty;
          final judulKeluhan = hasCustomJudul ? rawJudul : 'Keluhan Fasilitas';
          final deskripsi = row['deskripsi']?.toString().trim();
          final fotoKeluhanUrl = row['foto_url']?.toString().trim();
          final fotoSelesaiUrl = row['foto_selesai_url']?.toString().trim();

          combinedAgenda.add({
            'id': row['id']?.toString(),
            'tanggal': DateTime(eventDate.year, eventDate.month, eventDate.day),
            'judul': judulKeluhan,
            'has_custom_judul': hasCustomJudul,
            'catatan':
                deskripsi != null && deskripsi.isNotEmpty ? deskripsi : null,
            'status': statusRaw,
            'pelapor': namaPelapor,
            'has_custom_pelapor': hasCustomPelapor,
            'kamar': nomorKamar,
            'fasilitas':
                fasilitasNama != null && fasilitasNama.trim().isNotEmpty
                    ? fasilitasNama.trim()
                    : null,
            'foto_url': fotoKeluhanUrl != null && fotoKeluhanUrl.isNotEmpty
                ? fotoKeluhanUrl
                : null,
            'foto_selesai_url':
                fotoSelesaiUrl != null && fotoSelesaiUrl.isNotEmpty
                    ? fotoSelesaiUrl
                    : null,
            'dilaporkan_pada': dilaporkanPada,
            'diselesaikan_pada': diselesaikanPada,
            'tipe': 'keluhan',
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetch keluhan kalender: $e');
    }

    // 4. Ambil acara umum kalender khusus kos milik user
    if (allowedKosIds.isNotEmpty) {
      try {
        final acara = await supabase
            .from('acara_kalender')
            .select('id, mulai_pada, judul, deskripsi, kos_id')
            .inFilter('kos_id', allowedKosIds);

        for (final raw in acara) {
          final a = Map<String, dynamic>.from(raw as Map);
          final parsed = _parseLocalDateTime(a['mulai_pada']);
          if (parsed == null) continue;
          final deskripsi = a['deskripsi']?.toString().trim();
          final rawJudul = a['judul']?.toString().trim();
          final hasCustomJudul = rawJudul != null && rawJudul.isNotEmpty;
          combinedAgenda.add({
            'id': a['id']?.toString(),
            'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
            'judul': hasCustomJudul ? rawJudul : 'Agenda Kos',
            'has_custom_judul': hasCustomJudul,
            'catatan':
                deskripsi != null && deskripsi.isNotEmpty ? deskripsi : null,
            'status': 'Terjadwal',
            'tipe': 'acara',
          });
        }
      } catch (e) {
        debugPrint('Error fetch acara kalender: $e');
      }
    }

    // Gabungkan & hilangkan duplikasi antara keluhan dan maintenance turunannya
    final deduplicatedAgenda = deduplicateKeluhanMaintenanceAgenda(
      combinedAgenda,
    );

    // Urutkan berdasarkan tanggal terdekat
    deduplicatedAgenda.sort(
      (a, b) => (a['tanggal'] as DateTime).compareTo(b['tanggal'] as DateTime),
    );

    return deduplicatedAgenda;
  }

  String? _resolvePelapor(BuildContext context, Map<String, dynamic> item) {
    final pelapor = item['pelapor']?.toString().trim();
    if (pelapor == null || pelapor.isEmpty) return null;
    if (item['has_custom_pelapor'] == false) {
      return context.tr('Penghuni', 'Tenant');
    }
    return pelapor;
  }

  String _resolveAgendaTitle(BuildContext context, Map<String, dynamic> item) {
    final tipe = item['tipe']?.toString();
    if (tipe == 'pembayaran') {
      final isTenant = item['is_tenant'] == true;
      final nominal = item['nominal']?.toString() ?? '';
      if (isTenant) {
        return context.tr('Jatuh Tempo - $nominal', 'Due Date - $nominal');
      }
      final nama =
          _resolvePelapor(context, item) ?? context.tr('Penghuni', 'Tenant');
      final kamar = item['kamar']?.toString() ?? '-';
      return context.tr(
        'Jatuh Tempo: $nama (Kamar $kamar)',
        'Due Date: $nama (Room $kamar)',
      );
    }
    if (tipe == 'maintenance') {
      final jenis = item['has_custom_jenis'] == false
          ? context.tr('Maintenance Fasilitas', 'Facility Maintenance')
          : (item['jenis_perawatan']?.toString().trim() ??
                context.tr('Maintenance Fasilitas', 'Facility Maintenance'));
      final kamar = item['kamar']?.toString().trim();
      return [
        jenis,
        if (kamar != null && kamar.isNotEmpty)
          '${context.tr('Kamar', 'Room')} $kamar',
      ].join(' • ');
    }
    if (tipe == 'keluhan') {
      if (item['has_custom_judul'] == false) {
        return context.tr('Keluhan Fasilitas', 'Facility Complaint');
      }
      return item['judul']?.toString() ?? context.tr('Agenda', 'Event');
    }
    if (tipe == 'acara') {
      if (item['has_custom_judul'] == false) {
        return context.tr('Agenda Kos', 'Boarding House Event');
      }
      return item['judul']?.toString() ?? context.tr('Agenda', 'Event');
    }
    return item['judul']?.toString() ?? context.tr('Agenda', 'Event');
  }

  String? _resolveAgendaNote(BuildContext context, Map<String, dynamic> item) {
    final tipe = item['tipe']?.toString();
    if (tipe == 'pembayaran') {
      final kamar = item['kamar']?.toString() ?? '-';
      final nominal = item['nominal']?.toString() ?? '';
      final isTenant = item['is_tenant'] == true;
      final isFallbackSewa = item['is_fallback_sewa'] == true;
      final sewaMulai = item['sewa_mulai'] as DateTime?;
      if (isFallbackSewa && sewaMulai != null) {
        final mulaiText =
            '${sewaMulai.day} ${_shortMonthNames[sewaMulai.month - 1]} ${sewaMulai.year}';
        if (isTenant) {
          return context.tr(
            'Estimasi 1 bulan sejak mulai sewa ($mulaiText) • Kamar $kamar',
            'Estimated 1 month from lease start ($mulaiText) • Room $kamar',
          );
        }
        return context.tr(
          'Estimasi 1 bulan sejak mulai sewa ($mulaiText)',
          'Estimated 1 month from lease start ($mulaiText)',
        );
      }
      final periodeMulai = item['periode_mulai'] as DateTime?;
      final periodeSelesai = item['periode_selesai'] as DateTime?;
      if (periodeMulai != null && periodeSelesai != null) {
        final mulaiText =
            '${periodeMulai.day} ${_shortMonthNames[periodeMulai.month - 1]} ${periodeMulai.year}';
        final selesaiText =
            '${periodeSelesai.day} ${_shortMonthNames[periodeSelesai.month - 1]} ${periodeSelesai.year}';
        return context.tr(
          'Periode $mulaiText - $selesaiText',
          'Period $mulaiText - $selesaiText',
        );
      }
      final statusTagihan = (item['status']?.toString() ?? '').toLowerCase();
      if (statusTagihan == 'terlambat') {
        return context.tr(
          'Tagihan sewa bulanan telah melewati tanggal jatuh tempo. Mohon segera lakukan pembayaran.',
          'Monthly rent bill is past its due date. Please make a payment soon.',
        );
      }
      return context.tr(
        'Tagihan sewa bulanan untuk Kamar $kamar sebesar $nominal.',
        'Monthly rent bill for Room $kamar of $nominal.',
      );
    }
    final catatan = item['catatan']?.toString().trim();
    return catatan != null && catatan.isNotEmpty ? catatan : null;
  }

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Scaffold(
      backgroundColor: _background,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _agendaFuture,
        builder: (context, snapshot) {
          final allAgenda = snapshot.data ?? const <Map<String, dynamic>>[];
          final isLoading = snapshot.connectionState == ConnectionState.waiting;

          final agendaBulanIni = allAgenda.where((item) {
            final DateTime tgl = item['tanggal'] as DateTime;
            return tgl.year == _visibleMonth.year &&
                tgl.month == _visibleMonth.month;
          }).toList();

          final displayedAgenda = _filterBySelectedDate
              ? allAgenda
                  .where(
                    (item) => _isSameDay(
                      item['tanggal'] as DateTime,
                      _selectedDate,
                    ),
                  )
                  .toList()
              : agendaBulanIni;

          return Column(
            children: [
              _buildHeader(agendaBulanIni.length),
              Expanded(
                child: RefreshIndicator(
                  color: _brandOrange,
                  backgroundColor: _cardCream,
                  onRefresh: _refreshAgenda,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildCalendarCard(allAgenda),
                        const SizedBox(height: 18),
                        _buildAgendaSection(
                          displayedAgenda: displayedAgenda,
                          monthTotalCount: agendaBulanIni.length,
                          isLoading: isLoading,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(int monthCount) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_brandOrange, _brandOrangeDark],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: _brandOrangeDark.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 16),
          child: Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.18),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  tooltip: context.tr('Kembali', 'Back'),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr('Kalender', 'Calendar'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      monthCount > 0
                          ? context.tr(
                              '$monthCount agenda di ${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                              '$monthCount ${monthCount == 1 ? 'event' : 'events'} in ${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                            )
                          : '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              KostaraPressable(
                pressedScale: 0.96,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _jumpToToday,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.today_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            context.tr('Hari Ini', 'Today'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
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
        ),
      ),
    );
  }

  Widget _buildCalendarCard(List<Map<String, dynamic>> allAgenda) {
    final days = _buildVisibleDays();
    final weekCount = days.length ~/ 7;
    final weeks = List.generate(
      weekCount,
      (index) => days.sublist(index * 7, index * 7 + 7),
    );
    final selectedInVisibleMonth =
        _selectedDate.year == _visibleMonth.year &&
        _selectedDate.month == _visibleMonth.month;
    final shortYear = _visibleMonth.year.toString().substring(2);
    final primaryTitle = selectedInVisibleMonth
        ? '${_selectedDate.day} ${_shortMonthNames[_selectedDate.month - 1]}, $shortYear'
        : '${_monthNames[_visibleMonth.month - 1]}, ${_visibleMonth.year}';
    final secondaryDay = selectedInVisibleMonth
        ? _dayNames[(_selectedDate.weekday - 1).clamp(0, 6)]
        : '';

    return Container(
      decoration: BoxDecoration(
        color: _cardCream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _cardBorder, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6E4110).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
        child: Column(
          children: [
            // Header minimal selaras referensi: "10 Des, 26  Rabu" + "<  >"
            Row(
              children: [
                Expanded(
                  child: KostaraPressable(
                    pressedScale: 0.98,
                    child: InkWell(
                      onTap: _showMonthYearPicker,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                primaryTitle,
                                key: const Key('calendar-title'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF2B1810),
                                  fontSize: 16.5,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            if (secondaryDay.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                secondaryDay,
                                style: TextStyle(
                                  color: _mutedText.withValues(alpha: 0.85),
                                  fontSize: 15.5,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: _mutedText.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _buildMonthNavButton(
                  key: const Key('calendar-prev'),
                  icon: Icons.chevron_left_rounded,
                  tooltip: context.tr('Bulan sebelumnya', 'Previous month'),
                  onTap: () => _changeMonth(-1),
                ),
                const SizedBox(width: 2),
                _buildMonthNavButton(
                  key: const Key('calendar-next'),
                  icon: Icons.chevron_right_rounded,
                  tooltip: context.tr('Bulan berikutnya', 'Next month'),
                  onTap: () => _changeMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Baris Nama Hari (Min - Sab) bersih & tenang
            Row(
              children: List.generate(_weekdays.length, (idx) {
                return Expanded(
                  child: Center(
                    child: Text(
                      _weekdays[idx],
                      style: TextStyle(
                        color: _mutedText.withValues(alpha: 0.9),
                        fontSize: 12.5,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            // Grid Tanggal bersih (hanya tanggal bulan berjalan, seperti referensi)
            AnimatedSwitcher(
              duration: KostaraMotion.resolveDuration(
                context,
                KostaraMotion.navDuration,
              ),
              switchInCurve: KostaraMotion.standard,
              switchOutCurve: KostaraMotion.exit,
              transitionBuilder: (child, animation) {
                if (KostaraMotion.shouldReduceMotion(context)) return child;
                final slide = Tween<Offset>(
                  begin: const Offset(0, 0.025),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                );
              },
              child: Column(
                key: ValueKey('${_visibleMonth.year}-${_visibleMonth.month}'),
                children: weeks
                    .map((week) => _buildWeek(week, allAgenda))
                    .toList(),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFF0E2C8)),
            const SizedBox(height: 10),
            // Legenda 4 Kategori
            Wrap(
              spacing: 14,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildLegend(_tagihanColor, context.tr('Tagihan', 'Bill')),
                _buildLegend(
                  _maintenanceColor,
                  context.tr('Maintenance', 'Maintenance'),
                ),
                _buildLegend(_keluhanColor, context.tr('Keluhan', 'Complaint')),
                _buildLegend(_acaraColor, context.tr('Acara', 'Event')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthNavButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return KostaraPressable(
      pressedScale: 0.92,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: key,
          onTap: onTap,
          child: Tooltip(
            message: tooltip,
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(icon, size: 22, color: _mutedText),
            ),
          ),
        ),
      ),
    );
  }

  List<DateTime?> _buildVisibleDays() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    // Minggu = 0, Senin = 1, ..., Sabtu = 6
    final leadingBlanks = firstDay.weekday % 7;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return List<DateTime?>.generate(totalCells, (index) {
      final dayNumber = index - leadingBlanks + 1;
      if (dayNumber < 1 || dayNumber > daysInMonth) return null;
      return DateTime(_visibleMonth.year, _visibleMonth.month, dayNumber);
    });
  }

  Widget _buildWeek(List<DateTime?> days, List<Map<String, dynamic>> allAgenda) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: days
            .map((date) => Expanded(child: _buildDayCell(date, allAgenda)))
            .toList(),
      ),
    );
  }

  Widget _buildDayCell(DateTime? date, List<Map<String, dynamic>> allAgenda) {
    if (date == null) {
      return const SizedBox(height: 46);
    }

    final isSelected = _isSameDay(date, _selectedDate);
    final isToday = _isSameDay(date, DateTime.now());

    final eventsOnDay = allAgenda
        .where((item) => _isSameDay(item['tanggal'] as DateTime, date))
        .toList();

    final hasTagihan = eventsOnDay.any((e) => e['tipe'] == 'pembayaran');
    final hasMaintenance = eventsOnDay.any((e) => e['tipe'] == 'maintenance');
    final hasKeluhan = eventsOnDay.any((e) => e['tipe'] == 'keluhan');
    final hasAcara = eventsOnDay.any((e) => e['tipe'] == 'acara');

    final dotColors = <Color>[
      if (hasTagihan) _tagihanColor,
      if (hasMaintenance) _maintenanceColor,
      if (hasKeluhan) _keluhanColor,
      if (hasAcara) _acaraColor,
    ];

    BoxDecoration? circleDecoration;
    Color textColor;
    FontWeight fontWeight;

    if (isSelected) {
      circleDecoration = const BoxDecoration(
        color: _brandOrange,
        shape: BoxShape.circle,
      );
      textColor = Colors.white;
      fontWeight = FontWeight.w700;
    } else if (isToday) {
      circleDecoration = BoxDecoration(
        color: const Color(0xFFFFF0D4),
        shape: BoxShape.circle,
        border: Border.all(color: _brandOrange, width: 1.5),
      );
      textColor = _brandOrangeDark;
      fontWeight = FontWeight.w700;
    } else {
      circleDecoration = const BoxDecoration(
        color: Colors.transparent,
        shape: BoxShape.circle,
      );
      textColor = const Color(0xFF2B1810);
      fontWeight = FontWeight.w500;
    }

    final visibleDots = dotColors.take(3).toList();

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _selectDate(date),
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: KostaraMotion.resolveDuration(
                  context,
                  const Duration(milliseconds: 180),
                ),
                curve: KostaraMotion.standard,
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: circleDecoration,
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: fontWeight,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 5,
                child: visibleDots.isEmpty
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 0; i < visibleDots.length; i++) ...[
                            if (i > 0) const SizedBox(width: 2.5),
                            Container(
                              width: 4.5,
                              height: 4.5,
                              decoration: BoxDecoration(
                                color: visibleDots[i],
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: _primaryText,
            fontSize: 11.5,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildAgendaSection({
    required List<Map<String, dynamic>> displayedAgenda,
    required int monthTotalCount,
    required bool isLoading,
  }) {
    final headerTitle = _filterBySelectedDate
        ? context.tr(
            'Agenda ${_selectedDate.day} ${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}',
            'Agenda for ${_selectedDate.day} ${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}',
          )
        : context.tr(
            'Agenda ${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
            '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year} Agenda',
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bar judul + filter tanggal
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      headerTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _primaryText,
                        fontSize: 15.5,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isLoading)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: _brandOrange.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${displayedAgenda.length}',
                        style: const TextStyle(
                          color: _brandOrangeDark,
                          fontSize: 11.5,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (_filterBySelectedDate) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: _cardCream,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _filterBySelectedDate = false;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _brandOrange, width: 1.1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.view_agenda_rounded,
                        size: 14,
                        color: _brandOrangeDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        context.tr(
                          'Lihat Semua Bulan Ini',
                          'View All This Month',
                        ),
                        style: const TextStyle(
                          color: _brandOrangeDark,
                          fontSize: 11.5,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (isLoading)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 36),
            decoration: BoxDecoration(
              color: _cardCream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _cardBorder),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: _brandOrange),
                  const SizedBox(height: 12),
                  Text(
                    context.tr(
                      'Memuat agenda kalender...',
                      'Loading calendar agenda...',
                    ),
                    style: const TextStyle(
                      color: _mutedText,
                      fontSize: 13,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (displayedAgenda.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            decoration: BoxDecoration(
              color: _cardCream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _cardBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFF1DC),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.event_busy_rounded,
                    color: _brandOrange,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _filterBySelectedDate
                      ? context.tr(
                          'Tidak ada agenda pada tanggal ini',
                          'No events on this date',
                        )
                      : context.tr(
                          'Tidak ada agenda di bulan ini',
                          'No events this month',
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _filterBySelectedDate
                      ? context.tr(
                          'Pilih tanggal bertanda titik warna atau lihat semua agenda bulan ini.',
                          'Select a date with a colored dot or view all events this month.',
                        )
                      : context.tr(
                          'Jadwal tagihan, maintenance, keluhan, dan acara kos akan muncul di sini.',
                          'Billing, maintenance, complaint, and boarding house event schedules will appear here.',
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _mutedText,
                    fontSize: 12,
                    fontFamily: 'Inter',
                  ),
                ),
                if (_filterBySelectedDate && monthTotalCount > 0) ...[
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brandOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _filterBySelectedDate = false;
                      });
                    },
                    icon: const Icon(Icons.calendar_view_month_rounded, size: 17),
                    label: Text(
                      context.tr(
                        'Lihat Semua Bulan Ini ($monthTotalCount)',
                        'View All This Month ($monthTotalCount)',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: displayedAgenda.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _buildAgendaItemCard(displayedAgenda[index]),
          ),
      ],
    );
  }

  Widget _buildAgendaItemCard(Map<String, dynamic> item) {
    final DateTime tgl = item['tanggal'] as DateTime;
    final shortMonth = _shortMonthNames[tgl.month - 1];
    final tipe = item['tipe']?.toString();
    final accentColor = _categoryColor(tipe);
    final categoryLabel = _categoryLabel(tipe);
    final categoryIcon = _categoryIcon(tipe);
    final rawStatus = item['status']?.toString();
    final statusLabel = _formatStatusLabel(rawStatus, tipe);

    final kamar = item['kamar']?.toString().trim();
    final pelapor = _resolvePelapor(context, item);
    final teknisi = item['teknisi']?.toString().trim();
    final catatan = _resolveAgendaNote(context, item);
    final judulDisplay = _resolveAgendaTitle(context, item);
    final fotoSelesai = item['foto_selesai_url']?.toString().trim();
    final fotoKeluhan = item['foto_url']?.toString().trim();
    final hasAdminPhoto = fotoSelesai != null && fotoSelesai.isNotEmpty;
    final hasAnyPhoto =
        hasAdminPhoto || (fotoKeluhan != null && fotoKeluhan.isNotEmpty);

    final subtitleParts = <String>[
      if (kamar != null && kamar.isNotEmpty && kamar != '-')
        '${context.tr('Kamar', 'Room')} $kamar',
      if (pelapor != null && pelapor.isNotEmpty && tipe == 'keluhan') pelapor,
      if (teknisi != null && teknisi.isNotEmpty)
        '${context.tr('Teknisi', 'Technician')}: $teknisi',
      if (catatan != null && catatan.isNotEmpty) catatan,
    ];
    final subtitle = subtitleParts.join(' • ');

    final tintTop = Color.lerp(const Color(0xFFFFFDF9), accentColor, 0.04)!;
    final tintBottom = Color.lerp(const Color(0xFFFFF8EC), accentColor, 0.14)!;

    return KostaraPressable(
      pressedScale: 0.98,
      child: Container(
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
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _tampilkanDetailAgenda(item),
            splashColor: accentColor.withValues(alpha: 0.14),
            highlightColor: accentColor.withValues(alpha: 0.06),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tintTop, tintBottom],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 16, 15),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Kiri: Eyebrow kategori, judul utama, deskripsi & chip status
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Icon(categoryIcon, size: 16, color: accentColor),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  categoryLabel.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: accentColor,
                                    fontSize: 11.5,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            judulDisplay,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF2F221C),
                              fontSize: 15.5,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                              height: 1.28,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _mutedText,
                                fontSize: 12,
                                fontFamily: 'Inter',
                                height: 1.35,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _statusBgColor(rawStatus),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.75),
                                  ),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color: _statusTextColor(rawStatus),
                                    fontSize: 10.5,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (hasAnyPhoto)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: hasAdminPhoto
                                        ? const Color(0xFFD9F3DF)
                                        : const Color(0xFFFFF0D4),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        hasAdminPhoto
                                            ? Icons.verified_rounded
                                            : Icons.photo_camera_rounded,
                                        size: 11.5,
                                        color: hasAdminPhoto
                                            ? const Color(0xFF1F7A45)
                                            : _brandOrangeDark,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        hasAdminPhoto
                                            ? context.tr(
                                                'Foto Admin',
                                                'Admin Photo',
                                              )
                                            : context.tr('Foto', 'Photo'),
                                        style: TextStyle(
                                          color: hasAdminPhoto
                                              ? const Color(0xFF1F7A45)
                                              : _brandOrangeDark,
                                          fontSize: 10,
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    context.tr('Detail', 'Details'),
                                    style: TextStyle(
                                      color: accentColor.withValues(alpha: 0.9),
                                      fontSize: 11,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 15,
                                    color: accentColor.withValues(alpha: 0.9),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Kanan: Medali lingkaran putih mengambang berisi tanggal
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.16),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${tgl.day}',
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 17,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            shortMonth.toUpperCase(),
                            style: TextStyle(
                              color: accentColor.withValues(alpha: 0.85),
                              fontSize: 9.5,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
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

  /// Menampilkan detail lengkap agenda + foto bukti penyelesaian dari admin
  void _tampilkanDetailAgenda(Map<String, dynamic> event) {
    final DateTime tgl = event['tanggal'] as DateTime;
    final tipe = event['tipe']?.toString();
    final accentColor = _categoryColor(tipe);
    final categoryIcon = _categoryIcon(tipe);
    final rawStatus = event['status']?.toString();

    final kamar = event['kamar']?.toString().trim();
    final fasilitas = event['fasilitas']?.toString().trim();
    final teknisi = event['teknisi']?.toString().trim();
    final nominal = event['nominal']?.toString().trim();
    final fotoKeluhanUrl = event['foto_url']?.toString().trim();
    final fotoSelesaiUrl = event['foto_selesai_url']?.toString().trim();
    final DateTime? dilaporkanPada = event['dilaporkan_pada'] as DateTime?;
    final DateTime? diselesaikanPada = event['diselesaikan_pada'] as DateTime?;

    final isSelesai = (rawStatus ?? '').trim().toLowerCase() == 'selesai';
    final hasAdminPhoto = fotoSelesaiUrl != null && fotoSelesaiUrl.isNotEmpty;
    final hasKeluhanPhoto = fotoKeluhanUrl != null && fotoKeluhanUrl.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        KostaraLocaleScope.of(ctx);
        final categoryLabel = _categoryLabel(tipe);
        final statusLabel = _formatStatusLabel(rawStatus, tipe);
        final judul = _resolveAgendaTitle(ctx, event);
        final catatan = _resolveAgendaNote(ctx, event);
        final pelapor = _resolvePelapor(ctx, event);
        final maxHeight = MediaQuery.of(ctx).size.height * 0.86;
        return Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          decoration: const BoxDecoration(
            color: Color(0xFFFFFCF5),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8C5A5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                // Header badge + tombol tutup
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 12, 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(categoryIcon, size: 15, color: accentColor),
                            const SizedBox(width: 5),
                            Text(
                              categoryLabel,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 12,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _statusBgColor(rawStatus),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: _statusTextColor(rawStatus),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: ctx.tr('Tutup', 'Close'),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: _mutedText,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF0E2C8)),
                // Isi detail yang bisa di-scroll
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          judul,
                          style: const TextStyle(
                            color: _primaryText,
                            fontSize: 18,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Kartu info terstruktur
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF6E3),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFEBD7B5)),
                          ),
                          child: Column(
                            children: [
                              _buildDetailInfoRow(
                                icon: Icons.calendar_today_rounded,
                                label: tipe == 'keluhan' && isSelesai
                                    ? ctx.tr(
                                        'Tanggal Selesai',
                                        'Completed Date',
                                      )
                                    : ctx.tr('Tanggal', 'Date'),
                                value: _formatLongDate(tgl),
                              ),
                              if (tipe == 'keluhan' &&
                                  dilaporkanPada != null) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.schedule_rounded,
                                  label: ctx.tr('Dilaporkan', 'Reported'),
                                  value: _formatDateTimeShort(dilaporkanPada),
                                ),
                              ],
                              if (tipe == 'keluhan' &&
                                  diselesaikanPada != null) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.check_circle_outline_rounded,
                                  label: ctx.tr('Diselesaikan', 'Completed'),
                                  value: _formatDateTimeShort(diselesaikanPada),
                                ),
                              ],
                              if (nominal != null && nominal.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.payments_rounded,
                                  label: ctx.tr('Nominal', 'Amount'),
                                  value: nominal,
                                ),
                              ],
                              if (kamar != null &&
                                  kamar.isNotEmpty &&
                                  kamar != '-') ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.meeting_room_rounded,
                                  label: ctx.tr('Kamar', 'Room'),
                                  value: '${ctx.tr('Kamar', 'Room')} $kamar',
                                ),
                              ],
                              if (fasilitas != null &&
                                  fasilitas.isNotEmpty &&
                                  fasilitas != '-') ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.home_repair_service_rounded,
                                  label: ctx.tr('Fasilitas', 'Facility'),
                                  value: fasilitas,
                                ),
                              ],
                              if (pelapor != null && pelapor.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.person_rounded,
                                  label: tipe == 'pembayaran'
                                      ? ctx.tr('Penghuni', 'Tenant')
                                      : ctx.tr('Pelapor', 'Reporter'),
                                  value: pelapor,
                                ),
                              ],
                              if (teknisi != null && teknisi.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.engineering_rounded,
                                  label: ctx.tr('Teknisi', 'Technician'),
                                  value: teknisi,
                                ),
                              ],
                            ],
                          ),
                        ),
                        // Deskripsi / Catatan
                        if (catatan != null && catatan.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            ctx.tr(
                              'Deskripsi / Catatan',
                              'Description / Notes',
                            ),
                            style: const TextStyle(
                              color: _mutedText,
                              fontSize: 12.5,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFECE0CA),
                              ),
                            ),
                            child: Text(
                              catatan,
                              style: const TextStyle(
                                color: _primaryText,
                                fontSize: 13.5,
                                fontFamily: 'Inter',
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                        // Foto Bukti Penyelesaian dari Admin (Keluhan selesai / Maintenance)
                        if (hasAdminPhoto) ...[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9F3DF),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFF1F7A45),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  ctx.tr(
                                    'Bukti Penyelesaian dari Admin',
                                    'Completion Proof from Admin',
                                  ),
                                  style: const TextStyle(
                                    color: Color(0xFF1F7A45),
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildZoomablePhotoCard(
                            imageUrl: fotoSelesaiUrl,
                            title: ctx.tr(
                              'Bukti Penyelesaian dari Admin',
                              'Completion Proof from Admin',
                            ),
                            badgeColor: const Color(0xFF1F7A45),
                            errorText: ctx.tr(
                              'Foto bukti penyelesaian dari admin gagal dimuat',
                              'Failed to load completion proof photo from admin',
                            ),
                          ),
                        ],
                        // Foto Keluhan awal dari Penghuni
                        if (hasKeluhanPhoto) ...[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0D4),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.photo_camera_rounded,
                                  size: 15,
                                  color: _brandOrangeDark,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  ctx.tr(
                                    'Foto Keluhan Penghuni',
                                    'Tenant Complaint Photo',
                                  ),
                                  style: const TextStyle(
                                    color: _brandOrangeDark,
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildZoomablePhotoCard(
                            imageUrl: fotoKeluhanUrl,
                            title: ctx.tr(
                              'Foto Keluhan Penghuni',
                              'Tenant Complaint Photo',
                            ),
                            badgeColor: Colors.black.withValues(alpha: 0.72),
                            errorText: ctx.tr(
                              'Foto keluhan gagal dimuat',
                              'Failed to load complaint photo',
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                // Tombol tutup di bagian bawah
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brandOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        ctx.tr('Tutup', 'Close'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: _brandOrange),
        const SizedBox(width: 10),
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: const TextStyle(
              color: _mutedText,
              fontSize: 12.5,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: _primaryText,
              fontSize: 13,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildZoomablePhotoCard({
    required String imageUrl,
    required String title,
    required Color badgeColor,
    required String errorText,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _tampilkanFotoZoom(imageUrl, title),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _cardBorder),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Image.network(
                  imageUrl,
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 190,
                      width: double.infinity,
                      color: const Color(0xFFF6ECD8),
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(
                        color: _brandOrange,
                        strokeWidth: 2.5,
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => Container(
                    height: 110,
                    width: double.infinity,
                    color: const Color(0xFFF3E7CF),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.broken_image_rounded,
                          color: _mutedText,
                          size: 28,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          errorText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _mutedText,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.all(10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.zoom_in_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.tr('Ketuk untuk Perbesar', 'Tap to Zoom'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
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

  void _tampilkanFotoZoom(String imageUrl, String title) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: Colors.black87,
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: ctx.tr('Tutup', 'Close'),
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (errCtx, _, _) => Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        errCtx.tr(
                          'Foto tidak dapat dimuat',
                          'Photo could not be loaded',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _filterBySelectedDate = false;
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _visibleMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
      _filterBySelectedDate = false;
    });
  }

  void _showMonthYearPicker() async {
    int tempYear = _visibleMonth.year;
    final int activeYear = _visibleMonth.year;
    final int activeMonth = _visibleMonth.month;
    bool selectingYear = false;
    // Blok 12 tahun yang mencakup tempYear (selaras referensi 3×4 tahun)
    int rangeStartYear = tempYear - ((tempYear - 2016) % 12 + 12) % 12;

    Widget buildPickerArrow({
      required IconData icon,
      required String tooltip,
      required VoidCallback onTap,
    }) {
      return KostaraPressable(
        pressedScale: 0.92,
        child: Material(
          color: const Color(0xFFFFFCF5),
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Tooltip(
              message: tooltip,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _cardBorder.withValues(alpha: 0.9),
                    width: 1,
                  ),
                ),
                child: Icon(icon, size: 20, color: _mutedText),
              ),
            ),
          ),
        ),
      );
    }

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            KostaraLocaleScope.of(ctx);
            final rangeEndYear = rangeStartYear + 11;
            final switchDuration = KostaraMotion.resolveDuration(
              ctx,
              const Duration(milliseconds: 180),
            );

            return Dialog(
              backgroundColor: const Color(0xFFFFFDF9),
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 28),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: _cardBorder.withValues(alpha: 0.85),
                  width: 1.1,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header: [<]   2026 / 2016-2027   [>]
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                      child: Row(
                        children: [
                          buildPickerArrow(
                            icon: Icons.chevron_left_rounded,
                            tooltip: selectingYear
                                ? ctx.tr(
                                    '12 tahun sebelumnya',
                                    'Previous 12 years',
                                  )
                                : ctx.tr('Tahun sebelumnya', 'Previous year'),
                            onTap: () {
                              setStateDialog(() {
                                if (selectingYear) {
                                  rangeStartYear -= 12;
                                } else {
                                  tempYear--;
                                }
                              });
                            },
                          ),
                          Expanded(
                            child: Center(
                              child: KostaraPressable(
                                pressedScale: 0.96,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    setStateDialog(() {
                                      selectingYear = !selectingYear;
                                      if (selectingYear) {
                                        rangeStartYear =
                                            tempYear -
                                            ((tempYear - 2016) % 12 + 12) % 12;
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      selectingYear
                                          ? '$rangeStartYear-$rangeEndYear'
                                          : '$tempYear',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'Inter',
                                        color: Color(0xFF2B1810),
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          buildPickerArrow(
                            icon: Icons.chevron_right_rounded,
                            tooltip: selectingYear
                                ? ctx.tr('12 tahun berikutnya', 'Next 12 years')
                                : ctx.tr('Tahun berikutnya', 'Next year'),
                            onTap: () {
                              setStateDialog(() {
                                if (selectingYear) {
                                  rangeStartYear += 12;
                                } else {
                                  tempYear++;
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFF0E2C8)),
                    // Grid 3×4 (Tahun atau Bulan) dengan transisi halus
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                      child: AnimatedSwitcher(
                        duration: switchDuration,
                        switchInCurve: KostaraMotion.standard,
                        switchOutCurve: KostaraMotion.exit,
                        child: selectingYear
                            ? GridView.builder(
                                key: ValueKey('years-$rangeStartYear'),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      childAspectRatio: 2.15,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                itemCount: 12,
                                itemBuilder: (_, index) {
                                  final year = rangeStartYear + index;
                                  final isSelected = year == tempYear;
                                  return KostaraPressable(
                                    pressedScale: 0.95,
                                    child: Material(
                                      color: isSelected
                                          ? _brandOrange
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        splashColor: _brandOrange.withValues(
                                          alpha: 0.14,
                                        ),
                                        highlightColor: const Color(0xFFF5EBDC),
                                        onTap: () {
                                          setStateDialog(() {
                                            tempYear = year;
                                            selectingYear = false;
                                          });
                                        },
                                        child: Center(
                                          child: Text(
                                            '$year',
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : const Color(0xFF2B1810),
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              fontSize: 14,
                                              fontFamily: 'Inter',
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              )
                            : GridView.builder(
                                key: ValueKey('months-$tempYear'),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      childAspectRatio: 2.15,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                itemCount: 12,
                                itemBuilder: (_, index) {
                                  final monthIndex = index + 1;
                                  final isSelected =
                                      tempYear == activeYear &&
                                      monthIndex == activeMonth;
                                  return KostaraPressable(
                                    pressedScale: 0.95,
                                    child: Material(
                                      color: isSelected
                                          ? _brandOrange
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        splashColor: _brandOrange.withValues(
                                          alpha: 0.14,
                                        ),
                                        highlightColor: const Color(0xFFF5EBDC),
                                        onTap: () {
                                          setState(() {
                                            _visibleMonth = DateTime(
                                              tempYear,
                                              monthIndex,
                                            );
                                            _filterBySelectedDate = false;
                                          });
                                          Navigator.of(dialogContext).pop();
                                        },
                                        child: Center(
                                          child: Text(
                                            _shortMonthNames[index],
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : const Color(0xFF2B1810),
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              fontSize: 14,
                                              fontFamily: 'Inter',
                                            ),
                                          ),
                                        ),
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
            );
          },
        );
      },
    );
  }

  void _selectDate(DateTime date) {
    setState(() {
      if (_isSameDay(date, _selectedDate) && _filterBySelectedDate) {
        _filterBySelectedDate = false;
      } else {
        _selectedDate = date;
        _filterBySelectedDate = true;
      }
      if (date.month != _visibleMonth.month ||
          date.year != _visibleMonth.year) {
        _visibleMonth = DateTime(date.year, date.month);
      }
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
