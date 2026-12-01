import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:belajar_dart/data/services/auth_service.dart';
import 'package:belajar_dart/data/services/supabase_service.dart';

class KalenderScreen extends StatefulWidget {
  const KalenderScreen({super.key});

  @override
  State<KalenderScreen> createState() => _KalenderScreenState();
}

class _KalenderScreenState extends State<KalenderScreen> {
  static const Color _background = Color(0xFFFFF7D4);
  static const Color _calendarBackground = Color(0xFFDF871F);
  static const Color _primaryText = Color(0xFF4C3D3D);
  static const Color _purple = Color(0xFF7D8CFF);
  static const Color _red = Color(0xFFC64A4A);
  static const Color _lightGreen = Color(0xFFABD29E);
  static const Color _brightGreen = Color(0xFF30C100);
  static const Color _blueEvent = Color(0xFF8CC5FF);

  static const TextStyle _titleStyle = TextStyle(
    color: _primaryText,
    fontSize: 20,
    fontFamily: 'Inter',
    fontWeight: FontWeight.w700,
  );

  static const TextStyle _monthStyle = TextStyle(
    color: Colors.black,
    fontSize: 20,
    fontFamily: 'Inter',
    fontWeight: FontWeight.w500,
  );

  static const TextStyle _weekdayStyle = TextStyle(
    color: Colors.black,
    fontSize: 15,
    fontFamily: 'Inter',
    fontWeight: FontWeight.w500,
  );

  static const TextStyle _legendStyle = TextStyle(
    color: Colors.black,
    fontSize: 10,
    fontFamily: 'Inter',
    fontWeight: FontWeight.w400,
  );

  static const List<String> _monthNames = [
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

  static const List<String> _shortMonthNames = [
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

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  late Future<List<Map<String, dynamic>>> _agendaFuture;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _agendaFuture = _fetchAgendaKalender();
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

  /// Mengambil agenda dari Supabase (Tagihan Jatuh Tempo, Maintenance, Acara)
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
            .select('kamar!inner ( kos_id )')
            .eq('penghuni_id', user.id)
            .inFilter('status', ['aktif', 'menunggu_mulai']);
        for (final r in sewaRows) {
          final kamar = r['kamar'] as Map<String, dynamic>?;
          final kid = kamar?['kos_id']?.toString();
          if (kid != null && kid.isNotEmpty) allowedKosIdsSet.add(kid);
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

        for (var t in tagihan) {
          final periodeMulai = t['periode_mulai'] != null
              ? DateTime.tryParse(t['periode_mulai'].toString())
              : null;
          final rawJatuhTempo = t['tanggal_jatuh_tempo'] != null
              ? DateTime.tryParse(t['tanggal_jatuh_tempo'].toString())
              : null;
          final dueDate = _resolveDueDate(periodeMulai, rawJatuhTempo);

          if (dueDate != null) {
            final penyewaan = t['penyewaan'] as Map<String, dynamic>?;
            final nama = penyewaan?['pengguna']?['nama_lengkap'] ?? 'Penghuni';
            final kamar = penyewaan?['kamar']?['nomor_kamar'] ?? '-';
            final nominalFormatted = _formatRupiah(t['jumlah_tagihan']);
            final statusTagihan = t['status']?.toString();

            combinedAgenda.add({
              'tanggal': dueDate,
              'judul': isTenant
                  ? 'Jatuh Tempo - $nominalFormatted'
                  : 'Jatuh Tempo: $nama (Kamar $kamar) - $nominalFormatted',
              'catatan': statusTagihan == 'terlambat'
                  ? 'Status: Terlambat'
                  : 'Tagihan sewa bulanan (Kamar $kamar)',
              'tipe': 'pembayaran',
            });
          }
        }

        // Jika penyewaan aktif belum memiliki baris tagihan sama sekali,
        // tampilkan jadwal jatuh tempo 1 bulan sejak tanggal_mulai sewa.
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
              final mulai = DateTime.tryParse(
                sewa!['tanggal_mulai'].toString(),
              );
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
                      '1 bulan sejak mulai sewa (${mulai.day} ${_shortMonthNames[mulai.month - 1]} ${mulai.year}) • Kamar $nomorKamar',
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
              final mulai = s['tanggal_mulai'] != null
                  ? DateTime.tryParse(s['tanggal_mulai'].toString())
                  : null;
              if (mulai == null) continue;
              final jatuhTempo = DateTime(
                mulai.year,
                mulai.month + 1,
                mulai.day,
              );
              final nama =
                  (s['pengguna'] as Map?)?['nama_lengkap']?.toString() ??
                  'Penghuni';
              final nomorKamar =
                  (s['kamar'] as Map?)?['nomor_kamar']?.toString() ?? '-';
              final nominal = _formatRupiah(s['harga_sewa_disepakati']);
              combinedAgenda.add({
                'tanggal': jatuhTempo,
                'judul': 'Jatuh Tempo: $nama (Kamar $nomorKamar) - $nominal',
                'catatan':
                    '1 bulan sejak mulai sewa (${mulai.day} ${_shortMonthNames[mulai.month - 1]} ${mulai.year})',
                'tipe': 'pembayaran',
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetch tagihan kalender: $e');
    }

    // 2. Ambil jadwal pemeliharaan (Maintenance) khusus kos milik user (strict isolation)
    var maintenanceDitemukan = false;
    if (allowedKosIds.isNotEmpty) {
      try {
        final maintenance = await supabase
            .from('maintenance')
            .select(
              'id, tanggal_perawatan, jenis_perawatan, status, catatan, teknisi, '
              'kamar!inner ( nomor_kamar, kos_id )',
            )
            .inFilter('kamar.kos_id', allowedKosIds);

        for (var m in maintenance) {
          if (m['tanggal_perawatan'] != null) {
            final parsed = DateTime.tryParse(m['tanggal_perawatan'].toString());
            if (parsed == null) continue;
            final kamar = m['kamar'];
            final nomorKamar = kamar is Map
                ? kamar['nomor_kamar']?.toString()
                : null;
            final jenis = m['jenis_perawatan'] ?? 'Maintenance Fasilitas';
            final status = m['status']?.toString().trim();
            final catatan = m['catatan']?.toString().trim();
            final teknisi = m['teknisi']?.toString().trim();

            final judul = [
              jenis.toString(),
              if (nomorKamar != null && nomorKamar.isNotEmpty)
                'Kamar $nomorKamar',
              if (status != null &&
                  status.isNotEmpty &&
                  status.toLowerCase() != 'terjadwal')
                status,
            ].join(' • ');

            combinedAgenda.add({
              'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
              'judul': judul,
              'catatan': catatan != null && catatan.isNotEmpty ? catatan : null,
              'teknisi': teknisi != null && teknisi.isNotEmpty ? teknisi : null,
              'status': status,
              'tipe': 'maintenance',
            });
            maintenanceDitemukan = true;
          }
        }
      } catch (e) {
        debugPrint('Error fetch maintenance kalender: $e');
      }

      // Fallback untuk database yang masih memakai jadwal_pemeliharaan (strict kos filter)
      if (!maintenanceDitemukan) {
        try {
          final maintenance = await supabase
              .from('jadwal_pemeliharaan')
              .select(
                'id, jadwal_pada, jenis_pemeliharaan, deskripsi, status, '
                'fasilitas_kamar!inner ( kamar!inner ( nomor_kamar, kos_id ) )',
              )
              .inFilter('fasilitas_kamar.kamar.kos_id', allowedKosIds);

          for (var m in maintenance) {
            if (m['jadwal_pada'] != null) {
              final parsed = DateTime.tryParse(m['jadwal_pada'].toString());
              if (parsed == null) continue;
              final fasilitas = m['fasilitas_kamar'];
              final kamar = fasilitas is Map ? fasilitas['kamar'] : null;
              final nomorKamar = kamar is Map
                  ? kamar['nomor_kamar']?.toString()
                  : null;
              final jenis = m['jenis_pemeliharaan'] ?? 'Maintenance Fasilitas';
              final deskripsi = m['deskripsi']?.toString().trim();
              combinedAgenda.add({
                'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
                'judul': [
                  jenis.toString(),
                  if (nomorKamar != null && nomorKamar.isNotEmpty)
                    'Kamar $nomorKamar',
                ].join(' • '),
                'catatan': deskripsi != null && deskripsi.isNotEmpty
                    ? deskripsi
                    : null,
                'tipe': 'maintenance',
              });
            }
          }
        } catch (e) {
          debugPrint('Error fetch jadwal pemeliharaan kalender: $e');
        }
      }

      // 3. Ambil acara umum kalender khusus kos milik user
      try {
        final acara = await supabase
            .from('acara_kalender')
            .select('id, mulai_pada, judul, deskripsi, kos_id')
            .inFilter('kos_id', allowedKosIds);

        for (var a in acara) {
          if (a['mulai_pada'] != null) {
            final parsed = DateTime.tryParse(a['mulai_pada'].toString());
            if (parsed == null) continue;
            final deskripsi = a['deskripsi']?.toString().trim();
            combinedAgenda.add({
              'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
              'judul': a['judul'] ?? 'Agenda Kos',
              'catatan': deskripsi != null && deskripsi.isNotEmpty
                  ? deskripsi
                  : null,
              'tipe': 'acara',
            });
          }
        }
      } catch (e) {
        debugPrint('Error fetch acara kalender: $e');
      }
    }

    // Urutkan berdasarkan tanggal terdekat
    combinedAgenda.sort(
      (a, b) => (a['tanggal'] as DateTime).compareTo(b['tanggal'] as DateTime),
    );

    return combinedAgenda;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _agendaFuture,
        builder: (context, snapshot) {
          final allAgenda = snapshot.data ?? [];

          // Filter agenda sesuai bulan & tahun yang sedang ditampilkan
          final agendaBulanIni = allAgenda.where((item) {
            final DateTime tgl = item['tanggal'];
            return tgl.year == _visibleMonth.year &&
                tgl.month == _visibleMonth.month;
          }).toList();

          return Center(
            child: FittedBox(
              fit: BoxFit.contain,
              child: Container(
                width: 428,
                height: 926,
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(color: _background),
                child: Stack(
                  children: [
                    // Tombol Kembali
                    Positioned(
                      left: 22,
                      top: 39,
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          splashRadius: 20,
                          icon: const Icon(
                            Icons.chevron_left,
                            size: 30,
                            color: _primaryText,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    ),
                    // Judul Halaman
                    const Positioned(
                      left: 57,
                      top: 46,
                      child: SizedBox(
                        width: 185,
                        height: 31,
                        child: Text('Kalender', style: _titleStyle),
                      ),
                    ),
                    // Kartu Kalender Utama
                    Positioned(
                      left: 25,
                      top: 106,
                      child: _buildCalendarCard(allAgenda),
                    ),
                    // Kartu Daftar Agenda Bulan Ini
                    Positioned(
                      left: 23,
                      top: 576,
                      child: _buildEventCard(
                        agendaBulanIni,
                        isLoading:
                            snapshot.connectionState == ConnectionState.waiting,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarCard(List<Map<String, dynamic>> allAgenda) {
    final days = _buildVisibleDays();
    final weeks = List.generate(
      6,
      (index) => days.sublist(index * 7, index * 7 + 7),
    );

    return Container(
      width: 377,
      height: 441,
      decoration: BoxDecoration(
        color: _calendarBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          // Panah Bulan Sebelumnya
          Positioned(
            left: 8,
            top: 10,
            child: IconButton(
              key: const Key('calendar-prev'),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 40, height: 40),
              icon: const Icon(
                Icons.chevron_left,
                size: 30,
                color: Colors.black,
              ),
              onPressed: () => _changeMonth(-1),
            ),
          ),
          // Judul Bulan & Tahun (Klik untuk Picker)
          Positioned(
            left: 0,
            right: 0,
            top: 15,
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _showMonthYearPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                        key: const Key('calendar-title'),
                        style: _monthStyle,
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.black,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Panah Bulan Berikutnya
          Positioned(
            right: 8,
            top: 10,
            child: IconButton(
              key: const Key('calendar-next'),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 40, height: 40),
              icon: const Icon(
                Icons.chevron_right,
                size: 30,
                color: Colors.black,
              ),
              onPressed: () => _changeMonth(1),
            ),
          ),
          // Header Nama Hari
          Positioned(
            left: 29,
            right: 17,
            top: 68,
            child: Row(
              children: _weekdays
                  .map(
                    (day) => Expanded(
                      child: Center(child: Text(day, style: _weekdayStyle)),
                    ),
                  )
                  .toList(),
            ),
          ),
          // Grid Tanggal 6 Minggu
          Positioned(
            left: 29,
            right: 17,
            top: 112,
            child: Column(
              children: weeks
                  .map((week) => _buildWeek(week, allAgenda))
                  .toList(),
            ),
          ),
          // Legenda Kiri
          Positioned(
            left: 28,
            top: 386,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLegend(_purple, 'Hari Ini'),
                const SizedBox(height: 6),
                _buildLegend(_red, 'Jatuh Tempo Pembayaran'),
              ],
            ),
          ),
          // Legenda Kanan
          Positioned(
            left: 192,
            top: 387,
            child: _buildLegend(_lightGreen, 'Maintenance'),
          ),
        ],
      ),
    );
  }

  List<DateTime> _buildVisibleDays() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final start = firstDay.subtract(Duration(days: firstDay.weekday - 1));
    return List.generate(
      42,
      (index) => DateTime(start.year, start.month, start.day + index),
    );
  }

  Widget _buildWeek(List<DateTime> days, List<Map<String, dynamic>> allAgenda) {
    return SizedBox(
      height: 42,
      child: Row(
        children: days
            .map((date) => Expanded(child: _buildDayCell(date, allAgenda)))
            .toList(),
      ),
    );
  }

  Widget _buildDayCell(DateTime date, List<Map<String, dynamic>> allAgenda) {
    final isCurrentMonth =
        date.month == _visibleMonth.month && date.year == _visibleMonth.year;
    final isSelected = _isSameDay(date, _selectedDate);
    final isToday = _isSameDay(date, DateTime.now());

    // Cek agenda dinamis dari Supabase pada tanggal ini
    final eventsOnDay = allAgenda
        .where((item) => _isSameDay(item['tanggal'] as DateTime, date))
        .toList();

    final hasPayment =
        isCurrentMonth && eventsOnDay.any((e) => e['tipe'] == 'pembayaran');
    final hasMaintenance =
        isCurrentMonth && eventsOnDay.any((e) => e['tipe'] == 'maintenance');
    final hasAcara =
        isCurrentMonth && eventsOnDay.any((e) => e['tipe'] == 'acara');
    final showTodayDot =
        isToday && !isSelected && !hasPayment && !hasMaintenance && !hasAcara;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectDate(date),
      child: SizedBox(
        height: 42,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            if (isSelected)
              Positioned(
                top: 0,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _purple,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            Positioned(
              top: isSelected ? 6 : 3,
              child: Text(
                '${date.day}',
                style: TextStyle(
                  color: isCurrentMonth
                      ? Colors.black
                      : const Color(0x664C3D3D),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: isCurrentMonth
                      ? FontWeight.w500
                      : FontWeight.w300,
                ),
              ),
            ),
            // Indikator Titik Agenda
            if (hasPayment || hasMaintenance || hasAcara || showTodayDot)
              Positioned(
                top: 29,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasPayment) _buildDot(_red),
                    if (hasPayment && (hasMaintenance || hasAcara))
                      const SizedBox(width: 2),
                    if (hasMaintenance) _buildDot(_brightGreen),
                    if (hasMaintenance && hasAcara) const SizedBox(width: 2),
                    if (hasAcara) _buildDot(_blueEvent),
                    if (showTodayDot) _buildDot(_purple),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDot(color),
        const SizedBox(width: 8),
        Text(label, style: _legendStyle),
      ],
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildEventCard(
    List<Map<String, dynamic>> agendaBulanIni, {
    required bool isLoading,
  }) {
    return Container(
      width: 377,
      constraints: const BoxConstraints(minHeight: 134, maxHeight: 310),
      padding: const EdgeInsets.fromLTRB(27, 20, 12, 20),
      decoration: BoxDecoration(
        color: _calendarBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text(
                'Agenda & Notifikasi',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (!isLoading && agendaBulanIni.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${agendaBulanIni.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(width: 12),
            ],
          ),
          const SizedBox(height: 12),
          Flexible(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : agendaBulanIni.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada agenda di bulan ini',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: agendaBulanIni.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = agendaBulanIni[index];
                      final DateTime tgl = item['tanggal'];
                      final shortMonth = _shortMonthNames[tgl.month - 1];
                      final catatan = item['catatan']?.toString().trim();
                      final teknisi = item['teknisi']?.toString().trim();

                      final subtitleParts = <String>[
                        if (catatan != null && catatan.isNotEmpty) catatan,
                        if (teknisi != null && teknisi.isNotEmpty)
                          'Teknisi: $teknisi',
                      ];
                      final subtitle = subtitleParts.isNotEmpty
                          ? subtitleParts.join(' • ')
                          : null;

                      final Color rowColor = switch (item['tipe']) {
                        'pembayaran' => _red,
                        'maintenance' => _lightGreen,
                        _ => _blueEvent,
                      };

                      return _buildEventRow(
                        date: '${tgl.day}\n$shortMonth',
                        title: item['judul'].toString(),
                        subtitle: subtitle,
                        color: rowColor,
                        onTap: () => _showAgendaDetail(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showAgendaDetail(Map<String, dynamic> item) {
    final DateTime tgl = item['tanggal'];
    final tanggalText = '${tgl.day} ${_monthNames[tgl.month - 1]} ${tgl.year}';
    final judul = item['judul']?.toString() ?? 'Agenda';
    final catatan = item['catatan']?.toString().trim();
    final teknisi = item['teknisi']?.toString().trim();
    final status = item['status']?.toString().trim();
    final tipe = item['tipe']?.toString();

    final tipeLabel = switch (tipe) {
      'pembayaran' => 'Jatuh Tempo Pembayaran',
      'maintenance' => 'Jadwal Maintenance',
      _ => 'Acara Kos',
    };

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFCF5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _calendarBackground.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tipeLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7A3E00),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              judul,
              style: const TextStyle(
                color: _primaryText,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                fontFamily: 'Inter',
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: _calendarBackground,
                ),
                const SizedBox(width: 8),
                Text(
                  tanggalText,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _primaryText,
                  ),
                ),
              ],
            ),
            if (teknisi != null && teknisi.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.engineering_rounded,
                    size: 16,
                    color: _calendarBackground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Teknisi: $teknisi',
                      style: const TextStyle(
                        fontSize: 13,
                        color: _primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (status != null && status.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: _calendarBackground,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Status: $status',
                    style: const TextStyle(fontSize: 13, color: _primaryText),
                  ),
                ],
              ),
            ],
            if (catatan != null && catatan.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Catatan / Keterangan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7A6A58),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8EBD2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  catatan,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _primaryText,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _calendarBackground,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildEventRow({
    required String date,
    required String title,
    String? subtitle,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                date,
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 10,
                  height: 1.15,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(width: 1, height: 28, color: const Color(0xFF6B6B6B)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF2B2B2B),
                        fontSize: 10.5,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _showMonthYearPicker() async {
    int tempYear = _visibleMonth.year;
    int tempMonth = _visibleMonth.month;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: const Color(0xFFFFFCF5),
              title: const Text(
                'Pilih Bulan & Tahun',
                style: TextStyle(
                  color: Color(0xFF4C3D3D),
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              content: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () {
                            setStateDialog(() {
                              tempYear--;
                            });
                          },
                        ),
                        Text(
                          '$tempYear',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Inter',
                            color: Color(0xFF4C3D3D),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () {
                            setStateDialog(() {
                              tempYear++;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 2.2,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        final monthIndex = index + 1;
                        final isSelected = monthIndex == tempMonth;
                        return InkWell(
                          onTap: () {
                            setStateDialog(() {
                              tempMonth = monthIndex;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? _calendarBackground
                                  : const Color(0xFFF8EBD2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _shortMonthNames[index],
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF4C3D3D),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Color(0xFF8A7C6B)),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _calendarBackground,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _visibleMonth = DateTime(tempYear, tempMonth);
                    });
                    Navigator.of(context).pop();
                  },
                  child: const Text('Pilih'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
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
