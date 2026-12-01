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

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _weekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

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
        'pembayaran' => 'Belum Bayar',
        'maintenance' => 'Terjadwal',
        'keluhan' => 'Dilaporkan',
        _ => 'Terjadwal',
      };
    }
    return switch (normalized) {
      'belum_bayar' => 'Belum Bayar',
      'dibayar_sebagian' => 'Dibayar Sebagian',
      'terlambat' => 'Terlambat',
      'lunas' => 'Lunas',
      'dilaporkan' => 'Dilaporkan',
      'diproses' || 'proses' => 'Diproses',
      'selesai' => 'Selesai',
      'terjadwal' => 'Terjadwal',
      'dibatalkan' => 'Dibatalkan',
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
      'pembayaran' => 'Tagihan',
      'maintenance' => 'Maintenance',
      'keluhan' => 'Keluhan',
      _ => 'Acara',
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
            final nama =
                penyewaan?['pengguna']?['nama_lengkap']?.toString() ??
                'Penghuni';
            final kamar =
                penyewaan?['kamar']?['nomor_kamar']?.toString() ?? '-';
            final nominalFormatted = _formatRupiah(t['jumlah_tagihan']);
            final statusTagihan = t['status']?.toString() ?? 'belum_bayar';

            String? periodeInfo;
            if (periodeMulai != null && periodeSelesai != null) {
              periodeInfo =
                  'Periode ${periodeMulai.day} ${_shortMonthNames[periodeMulai.month - 1]} ${periodeMulai.year} - ${periodeSelesai.day} ${_shortMonthNames[periodeSelesai.month - 1]} ${periodeSelesai.year}';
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
                      'Estimasi 1 bulan sejak mulai sewa (${mulai.day} ${_shortMonthNames[mulai.month - 1]} ${mulai.year}) • Kamar $nomorKamar',
                  'nominal': nominal,
                  'kamar': nomorKamar,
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
              final nama =
                  (s['pengguna'] as Map?)?['nama_lengkap']?.toString() ??
                  'Penghuni';
              final nomorKamar =
                  (s['kamar'] as Map?)?['nomor_kamar']?.toString() ?? '-';
              final nominal = _formatRupiah(s['harga_sewa_disepakati']);
              combinedAgenda.add({
                'tanggal': jatuhTempo,
                'judul': 'Jatuh Tempo: $nama (Kamar $nomorKamar)',
                'catatan':
                    'Estimasi 1 bulan sejak mulai sewa (${mulai.day} ${_shortMonthNames[mulai.month - 1]} ${mulai.year})',
                'nominal': nominal,
                'kamar': nomorKamar,
                'pelapor': nama,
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
          final jenis =
              m['jenis_perawatan']?.toString().trim() ??
              'Maintenance Fasilitas';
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
            final jenis =
                m['jenis_pemeliharaan']?.toString().trim() ??
                'Maintenance Fasilitas';
            final deskripsi = m['deskripsi']?.toString().trim();
            combinedAgenda.add({
              'id': m['id']?.toString(),
              'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
              'judul': [
                jenis,
                if (nomorKamar != null && nomorKamar.isNotEmpty)
                  'Kamar $nomorKamar',
              ].join(' • '),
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
          final namaPelapor =
              pengguna?['nama_lengkap']?.toString() ?? 'Penghuni';
          final judulKeluhan =
              row['judul']?.toString().trim().isNotEmpty == true
                  ? row['judul'].toString().trim()
                  : 'Keluhan Fasilitas';
          final deskripsi = row['deskripsi']?.toString().trim();
          final fotoKeluhanUrl = row['foto_url']?.toString().trim();
          final fotoSelesaiUrl = row['foto_selesai_url']?.toString().trim();

          combinedAgenda.add({
            'id': row['id']?.toString(),
            'tanggal': DateTime(eventDate.year, eventDate.month, eventDate.day),
            'judul': judulKeluhan,
            'catatan':
                deskripsi != null && deskripsi.isNotEmpty ? deskripsi : null,
            'status': statusRaw,
            'pelapor': namaPelapor,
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
          combinedAgenda.add({
            'id': a['id']?.toString(),
            'tanggal': DateTime(parsed.year, parsed.month, parsed.day),
            'judul': a['judul']?.toString().trim() ?? 'Agenda Kos',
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
                  tooltip: 'Kembali',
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
                    const Text(
                      'Kalender',
                      style: TextStyle(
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
                          ? '$monthCount agenda di ${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}'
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
              Material(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _jumpToToday,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.today_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Hari Ini',
                          style: TextStyle(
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
            ],
          ),
        ),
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
      decoration: BoxDecoration(
        color: _cardCream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6E4110).withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        child: Column(
          children: [
            // Navigasi Bulan & Tahun
            Row(
              children: [
                _buildMonthNavButton(
                  key: const Key('calendar-prev'),
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Bulan sebelumnya',
                  onTap: () => _changeMonth(-1),
                ),
                Expanded(
                  child: Center(
                    child: Material(
                      color: const Color(0xFFFFF1DC),
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _showMonthYearPicker,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_month_rounded,
                                size: 17,
                                color: _brandOrangeDark,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                                key: const Key('calendar-title'),
                                style: const TextStyle(
                                  color: _primaryText,
                                  fontSize: 15,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 19,
                                color: _brandOrangeDark,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _buildMonthNavButton(
                  key: const Key('calendar-next'),
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Bulan berikutnya',
                  onTap: () => _changeMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: Color(0xFFF0E2C8)),
            const SizedBox(height: 10),
            // Header Nama Hari (Sen - Min)
            Row(
              children: List.generate(_weekdays.length, (idx) {
                final isSunday = idx == 6;
                final isSaturday = idx == 5;
                return Expanded(
                  child: Center(
                    child: Text(
                      _weekdays[idx],
                      style: TextStyle(
                        color: isSunday
                            ? _tagihanColor
                            : isSaturday
                                ? _brandOrangeDark
                                : _mutedText,
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            // Grid Tanggal 6 Minggu
            Column(
              children: weeks
                  .map((week) => _buildWeek(week, allAgenda))
                  .toList(),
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
                _buildLegend(_tagihanColor, 'Tagihan'),
                _buildLegend(_maintenanceColor, 'Maintenance'),
                _buildLegend(_keluhanColor, 'Keluhan'),
                _buildLegend(_acaraColor, 'Acara'),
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
    return Material(
      color: const Color(0xFFFFF1DC),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 24, color: _brandOrangeDark),
          ),
        ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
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
    final isSunday = date.weekday == DateTime.sunday;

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
    final hasEvents = isCurrentMonth && dotColors.isNotEmpty;

    BoxDecoration? cellDecoration;
    Color textColor;
    FontWeight fontWeight;

    if (isSelected) {
      cellDecoration = BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEA9628), _brandOrange],
        ),
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(
            color: _brandOrange.withValues(alpha: 0.38),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      );
      textColor = Colors.white;
      fontWeight = FontWeight.w700;
    } else if (isToday) {
      cellDecoration = BoxDecoration(
        color: const Color(0xFFFFF0D4),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _brandOrange, width: 2),
      );
      textColor = _primaryText;
      fontWeight = FontWeight.w800;
    } else if (hasEvents) {
      cellDecoration = BoxDecoration(
        color: const Color(0xFFF9EFE0),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEBD7B5), width: 1),
      );
      textColor = isSunday ? _tagihanColor : _primaryText;
      fontWeight = FontWeight.w700;
    } else {
      cellDecoration = BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(13),
      );
      if (!isCurrentMonth) {
        textColor = const Color(0x557D6A58);
        fontWeight = FontWeight.w400;
      } else {
        textColor = isSunday ? _tagihanColor : _primaryText;
        fontWeight = FontWeight.w500;
      }
    }

    final visibleDots = dotColors.take(3).toList();

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _selectDate(date),
        child: SizedBox(
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: cellDecoration,
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13.5,
                    fontFamily: 'Inter',
                    fontWeight: fontWeight,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 6,
                child: visibleDots.isEmpty
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 0; i < visibleDots.length; i++) ...[
                            if (i > 0) const SizedBox(width: 2.5),
                            Container(
                              width: 5.5,
                              height: 5.5,
                              decoration: BoxDecoration(
                                color: isCurrentMonth
                                    ? visibleDots[i]
                                    : visibleDots[i].withValues(alpha: 0.4),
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
        ? 'Agenda ${_selectedDate.day} ${_monthNames[_selectedDate.month - 1]} ${_selectedDate.year}'
        : 'Agenda ${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}';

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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.view_agenda_rounded,
                        size: 14,
                        color: _brandOrangeDark,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Lihat Semua Bulan Ini',
                        style: TextStyle(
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
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: _brandOrange),
                  SizedBox(height: 12),
                  Text(
                    'Memuat agenda kalender...',
                    style: TextStyle(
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
                      ? 'Tidak ada agenda pada tanggal ini'
                      : 'Tidak ada agenda di bulan ini',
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
                      ? 'Pilih tanggal bertanda titik warna atau lihat semua agenda bulan ini.'
                      : 'Jadwal tagihan, maintenance, keluhan, dan acara kos akan muncul di sini.',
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
                      'Lihat Semua Bulan Ini ($monthTotalCount)',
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
            separatorBuilder: (_, _) => const SizedBox(height: 10),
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
    final rawStatus = item['status']?.toString();
    final statusLabel = _formatStatusLabel(rawStatus, tipe);

    final kamar = item['kamar']?.toString().trim();
    final pelapor = item['pelapor']?.toString().trim();
    final teknisi = item['teknisi']?.toString().trim();
    final catatan = item['catatan']?.toString().trim();
    final fotoSelesai = item['foto_selesai_url']?.toString().trim();
    final fotoKeluhan = item['foto_url']?.toString().trim();
    final hasAdminPhoto = fotoSelesai != null && fotoSelesai.isNotEmpty;
    final hasAnyPhoto =
        hasAdminPhoto || (fotoKeluhan != null && fotoKeluhan.isNotEmpty);

    final subtitleParts = <String>[
      if (kamar != null && kamar.isNotEmpty && kamar != '-') 'Kamar $kamar',
      if (pelapor != null && pelapor.isNotEmpty && tipe == 'keluhan') pelapor,
      if (teknisi != null && teknisi.isNotEmpty) 'Teknisi: $teknisi',
      if (catatan != null && catatan.isNotEmpty) catatan,
    ];
    final subtitle = subtitleParts.join(' • ');

    return Material(
      color: _cardCream,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: () => _tampilkanDetailAgenda(item),
        splashColor: accentColor.withValues(alpha: 0.14),
        highlightColor: accentColor.withValues(alpha: 0.08),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _cardBorder, width: 1.1),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Strip warna kategori di sisi kiri
                Container(width: 5, color: accentColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Kotak tanggal
                        Container(
                          width: 48,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${tgl.day}',
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 16,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w800,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                shortMonth,
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 10.5,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Konten utama agenda
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accentColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      categoryLabel,
                                      style: TextStyle(
                                        color: accentColor,
                                        fontSize: 10,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _statusBgColor(rawStatus),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        color: _statusTextColor(rawStatus),
                                        fontSize: 10,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (hasAnyPhoto)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: hasAdminPhoto
                                            ? const Color(0xFFD9F3DF)
                                            : const Color(0xFFFFF0D4),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            hasAdminPhoto
                                                ? Icons.verified_rounded
                                                : Icons.photo_camera_rounded,
                                            size: 11,
                                            color: hasAdminPhoto
                                                ? const Color(0xFF1F7A45)
                                                : _brandOrangeDark,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            hasAdminPhoto
                                                ? 'Foto Admin'
                                                : 'Foto',
                                            style: TextStyle(
                                              color: hasAdminPhoto
                                                  ? const Color(0xFF1F7A45)
                                                  : _brandOrangeDark,
                                              fontSize: 9.5,
                                              fontFamily: 'Inter',
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item['judul']?.toString() ?? 'Agenda',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _primaryText,
                                  fontSize: 13.5,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                ),
                              ),
                              if (subtitle.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _mutedText,
                                    fontSize: 11.5,
                                    fontFamily: 'Inter',
                                    height: 1.3,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 5),
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.touch_app_rounded,
                                    size: 11.5,
                                    color: _brandOrangeDark,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Ketuk untuk lihat detail',
                                    style: TextStyle(
                                      color: _brandOrangeDark,
                                      fontSize: 10.5,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: _mutedText,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
    final categoryLabel = _categoryLabel(tipe);
    final categoryIcon = _categoryIcon(tipe);
    final rawStatus = event['status']?.toString();
    final statusLabel = _formatStatusLabel(rawStatus, tipe);

    final judul = event['judul']?.toString() ?? 'Agenda';
    final catatan = event['catatan']?.toString().trim();
    final kamar = event['kamar']?.toString().trim();
    final fasilitas = event['fasilitas']?.toString().trim();
    final pelapor = event['pelapor']?.toString().trim();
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
                        tooltip: 'Tutup',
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
                                    ? 'Tanggal Selesai'
                                    : 'Tanggal',
                                value: _formatLongDate(tgl),
                              ),
                              if (tipe == 'keluhan' &&
                                  dilaporkanPada != null) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.schedule_rounded,
                                  label: 'Dilaporkan',
                                  value: _formatDateTimeShort(dilaporkanPada),
                                ),
                              ],
                              if (tipe == 'keluhan' &&
                                  diselesaikanPada != null) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.check_circle_outline_rounded,
                                  label: 'Diselesaikan',
                                  value: _formatDateTimeShort(diselesaikanPada),
                                ),
                              ],
                              if (nominal != null && nominal.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.payments_rounded,
                                  label: 'Nominal',
                                  value: nominal,
                                ),
                              ],
                              if (kamar != null &&
                                  kamar.isNotEmpty &&
                                  kamar != '-') ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.meeting_room_rounded,
                                  label: 'Kamar',
                                  value: 'Kamar $kamar',
                                ),
                              ],
                              if (fasilitas != null &&
                                  fasilitas.isNotEmpty &&
                                  fasilitas != '-') ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.home_repair_service_rounded,
                                  label: 'Fasilitas',
                                  value: fasilitas,
                                ),
                              ],
                              if (pelapor != null && pelapor.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.person_rounded,
                                  label: tipe == 'pembayaran'
                                      ? 'Penghuni'
                                      : 'Pelapor',
                                  value: pelapor,
                                ),
                              ],
                              if (teknisi != null && teknisi.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                _buildDetailInfoRow(
                                  icon: Icons.engineering_rounded,
                                  label: 'Teknisi',
                                  value: teknisi,
                                ),
                              ],
                            ],
                          ),
                        ),
                        // Deskripsi / Catatan
                        if (catatan != null && catatan.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Deskripsi / Catatan',
                            style: TextStyle(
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
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFF1F7A45),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Bukti Penyelesaian dari Admin',
                                  style: TextStyle(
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
                            title: 'Bukti Penyelesaian dari Admin',
                            badgeColor: const Color(0xFF1F7A45),
                            errorText:
                                'Foto bukti penyelesaian dari admin gagal dimuat',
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
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.photo_camera_rounded,
                                  size: 15,
                                  color: _brandOrangeDark,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Foto Keluhan Penghuni',
                                  style: TextStyle(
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
                            title: 'Foto Keluhan Penghuni',
                            badgeColor: Colors.black.withValues(alpha: 0.72),
                            errorText: 'Foto keluhan gagal dimuat',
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
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.zoom_in_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Ketuk untuk Perbesar',
                        style: TextStyle(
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
                      tooltip: 'Tutup',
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
                    errorBuilder: (_, _, _) => const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Foto tidak dapat dimuat',
                        style: TextStyle(color: Colors.white70),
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
    int tempMonth = _visibleMonth.month;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: const Color(0xFFFFFCF5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Pilih Bulan & Tahun',
                style: TextStyle(
                  color: _primaryText,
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
                          icon: const Icon(Icons.chevron_left_rounded),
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
                            color: _primaryText,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () {
                            setStateDialog(() {
                              tempYear++;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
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
                        return Material(
                          color: isSelected
                              ? _brandOrange
                              : const Color(0xFFF8EBD2),
                          borderRadius: BorderRadius.circular(10),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              setStateDialog(() {
                                tempMonth = monthIndex;
                              });
                            },
                            child: Center(
                              child: Text(
                                _shortMonthNames[index],
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : _primaryText,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  fontFamily: 'Inter',
                                ),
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
                    style: TextStyle(color: _mutedText),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brandOrange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _visibleMonth = DateTime(tempYear, tempMonth);
                      _filterBySelectedDate = false;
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
