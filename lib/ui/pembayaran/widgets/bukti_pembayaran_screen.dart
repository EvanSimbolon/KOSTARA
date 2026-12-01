import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:belajar_dart/ui/core/themes/app_colors.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:belajar_dart/utils/formatters.dart';

// ---------- HALAMAN: BUKTI PEMBAYARAN ----------
class BuktiPembayaranScreen extends StatefulWidget {
  final VoidCallback onBack;
  const BuktiPembayaranScreen({super.key, required this.onBack});

  @override
  State<BuktiPembayaranScreen> createState() => _BuktiPembayaranScreenState();
}

class _BuktiPembayaranScreenState extends State<BuktiPembayaranScreen> {
  static const String _bucket = 'bukti-pembayaran';

  XFile? _fotoFile;
  Uint8List? _fotoBytes;

  bool _memuatTagihan = true;
  bool loading = false;
  String? _errorTagihan;

  String? _tagihanId;
  double _nominalTagihan = 0;
  String _periodeText = '-';
  String _jatuhTempoText = '-';
  String _nomorKamar = '-';
  final String _metode = 'Transfer Bank';

  String? _statusPembayaranSaatIni;
  String? _catatanPenolakan;
  bool _periodeSudahLunas = false;

  @override
  void initState() {
    super.initState();
    _muatTagihanAktif();
  }

  DateTime? _resolveJatuhTempo(DateTime? periodeMulai, DateTime? jatuhTempo) {
    if (periodeMulai != null) {
      final satuBulan = DateTime(
        periodeMulai.year,
        periodeMulai.month + 1,
        periodeMulai.day,
      );
      if (jatuhTempo == null ||
          jatuhTempo.difference(periodeMulai).inDays < 28) {
        return satuBulan;
      }
    }
    return jatuhTempo;
  }

  Future<void> _muatTagihanAktif() async {
    setState(() {
      _memuatTagihan = true;
      _errorTagihan = null;
      _statusPembayaranSaatIni = null;
      _catatanPenolakan = null;
      _periodeSudahLunas = false;
    });

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        if (!mounted) return;
        setState(() {
          _errorTagihan = 'Sesi login tidak ditemukan.';
          _memuatTagihan = false;
        });
        return;
      }

      final penyewaan = await client
          .from('penyewaan')
          .select(
            'id, harga_sewa_disepakati, tanggal_mulai, '
            'kamar!inner ( nomor_kamar, kos_id )',
          )
          .eq('penghuni_id', user.id)
          .inFilter('status', ['aktif', 'menunggu_mulai'])
          .order('tanggal_mulai', ascending: false)
          .limit(1)
          .maybeSingle();

      if (penyewaan == null) {
        if (!mounted) return;
        setState(() {
          _errorTagihan = 'Data penyewaan aktif belum ditemukan.';
          _memuatTagihan = false;
        });
        return;
      }

      final penyewaanId = penyewaan['id']?.toString();
      if (penyewaanId == null || penyewaanId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _errorTagihan = 'Data penyewaan aktif tidak valid.';
          _memuatTagihan = false;
        });
        return;
      }
      final kamar = penyewaan['kamar'] as Map<String, dynamic>?;
      final nomorKamar = kamar?['nomor_kamar']?.toString() ?? '-';

      // Cari tagihan aktif (belum_bayar / terlambat / dibayar_sebagian) milik penyewaan ini
      Map<String, dynamic>? tagihan = await client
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

      // Jika belum ada tagihan di DB, otomatis terbitkan lewat RPC pastikan_tagihan_aktif
      if (tagihan == null) {
        try {
          final rpcResult = await client.rpc('pastikan_tagihan_aktif');
          if (rpcResult is List && rpcResult.isNotEmpty) {
            tagihan = Map<String, dynamic>.from(rpcResult.first as Map);
          } else if (rpcResult is Map) {
            tagihan = Map<String, dynamic>.from(rpcResult);
          }
        } catch (e) {
          debugPrint('RPC pastikan_tagihan_aktif gagal: $e');
        }
      }

      // Jika masih tidak ada tagihan belum dibayar, cek apakah tagihan periode ini sudah lunas
      if (tagihan == null) {
        final tagihanLunas = await client
            .from('tagihan')
            .select(
              'id, periode_mulai, periode_selesai, tanggal_jatuh_tempo, '
              'jumlah_tagihan, status',
            )
            .eq('penyewaan_id', penyewaanId)
            .eq('status', 'lunas')
            .order('periode_mulai', ascending: false)
            .limit(1)
            .maybeSingle();

        if (!mounted) return;
        if (tagihanLunas != null) {
          final periodeMulai = Formatters.parseDate(
            tagihanLunas['periode_mulai'],
          );
          final jatuhTempo = _resolveJatuhTempo(
            periodeMulai,
            Formatters.parseDate(tagihanLunas['tanggal_jatuh_tempo']),
          );
          setState(() {
            _tagihanId = tagihanLunas['id']?.toString();
            _nomorKamar = nomorKamar;
            _nominalTagihan =
                double.tryParse(tagihanLunas['jumlah_tagihan'].toString()) ?? 0;
            _periodeText = periodeMulai != null
                ? Formatters.bulanTahun(periodeMulai)
                : (jatuhTempo != null ? Formatters.bulanTahun(jatuhTempo) : '-');
            _jatuhTempoText = jatuhTempo != null
                ? Formatters.tanggalPanjang(jatuhTempo)
                : '-';
            _statusPembayaranSaatIni = 'terverifikasi';
            _periodeSudahLunas = true;
            _errorTagihan = null;
            _memuatTagihan = false;
          });
          return;
        }

        setState(() {
          _tagihanId = null;
          _nomorKamar = nomorKamar;
          _nominalTagihan =
              double.tryParse(penyewaan['harga_sewa_disepakati'].toString()) ??
              0;
          _periodeText = 'Tidak ada tagihan aktif';
          _jatuhTempoText = '-';
          _errorTagihan =
              'Saat ini tidak ada tagihan aktif yang perlu dibayar. Hubungi pemilik kos jika tagihan belum diterbitkan.';
          _memuatTagihan = false;
        });
        return;
      }

      final tagihanAktif = tagihan;
      final tagihanId = tagihanAktif['id']?.toString();
      final statusTagihan = tagihanAktif['status']?.toString();
      final periodeMulai = Formatters.parseDate(tagihanAktif['periode_mulai']);
      final jatuhTempo = _resolveJatuhTempo(
        periodeMulai,
        Formatters.parseDate(tagihanAktif['tanggal_jatuh_tempo']),
      );

      String? statusPembayaran;
      String? catatanPenolakan;
      bool periodeLunas = statusTagihan == 'lunas';

      if (tagihanId != null && tagihanId.isNotEmpty) {
        final latestPayment = await client
            .from('pembayaran')
            .select('id, status, catatan, dibayar_pada')
            .eq('tagihan_id', tagihanId)
            .order('dibayar_pada', ascending: false)
            .limit(1)
            .maybeSingle();

        if (latestPayment != null) {
          statusPembayaran = latestPayment['status']?.toString();
          final rawCatatan = latestPayment['catatan']?.toString().trim();
          if (statusPembayaran == 'ditolak' &&
              rawCatatan != null &&
              rawCatatan.isNotEmpty) {
            catatanPenolakan = rawCatatan;
          }
          if (statusPembayaran == 'terverifikasi') {
            periodeLunas = true;
          }
        }
      }

      if (periodeLunas) {
        statusPembayaran = 'terverifikasi';
      }

      if (!mounted) return;
      setState(() {
        _tagihanId = tagihanId;
        _nomorKamar = nomorKamar;
        _nominalTagihan =
            double.tryParse(tagihanAktif['jumlah_tagihan'].toString()) ?? 0;
        _periodeText = periodeMulai != null
            ? Formatters.bulanTahun(periodeMulai)
            : (jatuhTempo != null ? Formatters.bulanTahun(jatuhTempo) : '-');
        _jatuhTempoText = jatuhTempo != null
            ? Formatters.tanggalPanjang(jatuhTempo)
            : '-';
        _statusPembayaranSaatIni = statusPembayaran;
        _catatanPenolakan = catatanPenolakan;
        _periodeSudahLunas = periodeLunas;
        _memuatTagihan = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorTagihan = 'Gagal memuat tagihan: $e';
        _memuatTagihan = false;
      });
    }
  }

  bool get _bolehKirimBukti {
    if (_tagihanId == null || _tagihanId!.isEmpty) return false;
    if (_periodeSudahLunas) return false;
    if (_statusPembayaranSaatIni == 'menunggu_verifikasi' ||
        _statusPembayaranSaatIni == 'terverifikasi') {
      return false;
    }
    return true;
  }

  Future<void> pilihFoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File foto kosong. Silakan pilih foto lain.'),
          ),
        );
        return;
      }
      setState(() {
        _fotoFile = picked;
        _fotoBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  ({String ext, String mimeType}) _resolveImageFormat(XFile file) {
    final name = file.name.isNotEmpty ? file.name : file.path;
    final cleanName = name.split(RegExp(r'[\\/]')).last.toLowerCase();
    final rawExt = cleanName.contains('.') ? cleanName.split('.').last : 'jpg';
    switch (rawExt) {
      case 'png':
        return (ext: 'png', mimeType: 'image/png');
      case 'webp':
        return (ext: 'webp', mimeType: 'image/webp');
      case 'jpeg':
      case 'jpg':
      default:
        return (ext: 'jpg', mimeType: 'image/jpeg');
    }
  }

  Future<void> kirimBukti() async {
    if (!_bolehKirimBukti) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _periodeSudahLunas || _statusPembayaranSaatIni == 'terverifikasi'
                ? 'Tagihan periode ini sudah lunas.'
                : _statusPembayaranSaatIni == 'menunggu_verifikasi'
                    ? 'Bukti pembayaran periode ini sudah terkirim dan menunggu verifikasi.'
                    : (_errorTagihan ?? 'Tidak ada tagihan aktif untuk dibayar.'),
          ),
        ),
      );
      return;
    }

    if (_fotoFile == null || _fotoBytes == null || _fotoBytes!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih foto bukti pembayaran dulu')),
      );
      return;
    }

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kamu belum login')),
      );
      return;
    }

    setState(() => loading = true);
    String? pembayaranId;
    String? uploadedStoragePath;

    try {
      // 0. Double-check agar tidak bisa membayar 2x dalam 1 tagihan/periode
      final existingPayment = await client
          .from('pembayaran')
          .select('id, status')
          .eq('tagihan_id', _tagihanId!)
          .inFilter('status', ['menunggu_verifikasi', 'terverifikasi'])
          .limit(1)
          .maybeSingle();

      if (existingPayment != null) {
        final existingStatus = existingPayment['status']?.toString();
        if (!mounted) return;
        setState(() {
          _statusPembayaranSaatIni = existingStatus;
          if (existingStatus == 'terverifikasi') {
            _periodeSudahLunas = true;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existingStatus == 'terverifikasi'
                  ? 'Tagihan periode ini sudah lunas.'
                  : 'Bukti pembayaran untuk periode ini sudah terkirim dan sedang menunggu verifikasi.',
            ),
          ),
        );
        return;
      }

      // 1. Buat baris pembayaran dengan status menunggu_verifikasi & timestamp otomatis sekarang
      final pembayaranRow = await client
          .from('pembayaran')
          .insert({
            'tagihan_id': _tagihanId,
            'pembayar_id': user.id,
            'jumlah_pembayaran': _nominalTagihan > 0 ? _nominalTagihan : 1,
            'metode_pembayaran': _metode,
            'dibayar_pada': DateTime.now().toUtc().toIso8601String(),
            'status': 'menunggu_verifikasi',
          })
          .select('id')
          .single();

      pembayaranId = pembayaranRow['id'].toString();

      // 2. Upload foto binary ke bucket bukti-pembayaran/<pembayaranId>/<timestamp>.<ext>
      // Format folder pertama = pembayaranId sesuai RLS policy storage.objects.
      final format = _resolveImageFormat(_fotoFile!);
      final path =
          '$pembayaranId/${DateTime.now().millisecondsSinceEpoch}.${format.ext}';

      await client.storage.from(_bucket).uploadBinary(
            path,
            _fotoBytes!,
            fileOptions: FileOptions(
              contentType: format.mimeType,
              upsert: true,
            ),
          );
      uploadedStoragePath = path;

      final url = client.storage.from(_bucket).getPublicUrl(path);

      // 3. Simpan ke tabel bukti_pembayaran
      await client.from('bukti_pembayaran').insert({
        'pembayaran_id': pembayaranId,
        'lokasi_berkas': url,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bukti pembayaran terkirim dan menunggu verifikasi pemilik kos',
          ),
        ),
      );
      setState(() {
        _fotoFile = null;
        _fotoBytes = null;
        _statusPembayaranSaatIni = 'menunggu_verifikasi';
      });
      widget.onBack();
    } catch (e) {
      // Rollback foto & baris pembayaran jika upload/insert bukti gagal
      if (uploadedStoragePath != null) {
        try {
          await client.storage.from(_bucket).remove([uploadedStoragePath]);
        } catch (_) {}
      }
      if (pembayaranId != null) {
        try {
          await client.from('pembayaran').delete().eq('id', pembayaranId);
        } catch (rollbackError) {
          debugPrint('Rollback pembayaran gagal: $rollbackError');
        }
      }
      if (!mounted) return;
      String pesan;
      if (e is PostgrestException) {
        if (e.code == '23505') {
          pesan = 'Pembayaran untuk periode ini sudah tercatat.';
          _muatTagihanAktif();
        } else {
          pesan = e.message;
        }
      } else if (e is StorageException) {
        pesan = 'Gagal mengunggah foto bukti: ${e.message}';
      } else {
        pesan = e.toString();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFB3261E),
          content: Text('Gagal mengirim bukti pembayaran: $pesan'),
        ),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget _buildStatusBanner() {
    if (_periodeSudahLunas || _statusPembayaranSaatIni == 'terverifikasi') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F4EA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF34A853)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF1E7E34),
              size: 22,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tagihan periode ini sudah lunas',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E7E34),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Pembayaran Anda telah diverifikasi oleh pemilik kos. Anda tidak perlu mengirim bukti lagi untuk periode ini.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF2E5D38)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_statusPembayaranSaatIni == 'menunggu_verifikasi') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4D6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFDF871F)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.hourglass_top_rounded,
              color: Color(0xFFB55D00),
              size: 22,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Menunggu Verifikasi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7A3E00),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Bukti pembayaran Anda untuk periode ini sudah terkirim dan sedang menunggu verifikasi pemilik kos.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF6B4226)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_statusPembayaranSaatIni == 'ditolak') {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFDECEA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD32F2F)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFB3261E),
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pembayaran Sebelumnya Ditolak',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB3261E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _catatanPenolakan != null
                        ? 'Pembayaran sebelumnya ditolak pemilik kos ($_catatanPenolakan). Silakan kirim ulang bukti yang valid.'
                        : 'Pembayaran sebelumnya ditolak pemilik kos. Silakan kirim ulang bukti yang valid.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF7F1D1D),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildTicketStatusChip() {
    String label;
    Color bg;
    Color fg;

    if (_periodeSudahLunas || _statusPembayaranSaatIni == 'terverifikasi') {
      label = 'Lunas';
      bg = const Color(0xFFDCE9D4);
      fg = const Color(0xFF2E6B3E);
    } else if (_statusPembayaranSaatIni == 'menunggu_verifikasi') {
      label = 'Menunggu Verifikasi';
      bg = const Color(0xFFFFF0C2);
      fg = const Color(0xFFB55D00);
    } else if (_statusPembayaranSaatIni == 'ditolak') {
      label = 'Kirim Ulang';
      bg = const Color(0xFFFDECEA);
      fg = const Color(0xFFB3261E);
    } else if (_tagihanId != null) {
      label = 'Belum Dibayar';
      bg = const Color(0xFFFFE3E1);
      fg = const Color(0xFFC64A4A);
    } else {
      label = 'Tidak Ada Tagihan';
      bg = const Color(0xFFECE6D8);
      fg = const Color(0xFF5D4B3B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildUploadPhotoBox() {
    return GestureDetector(
      onTap: loading ? null : pilihFoto,
      child: Container(
        width: double.infinity,
        height: 170,
        decoration: BoxDecoration(
          color: uploadGray,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _fotoBytes != null ? const Color(0xFFDF871F) : selectedBlue,
            width: 2.5,
          ),
        ),
        child: _fotoBytes != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _fotoBytes!,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Ganti Foto',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt, size: 36),
                  SizedBox(height: 8),
                  Text(
                    'Pilih Foto Bukti Pembayaran',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'atau unggah dari galeri (JPG/PNG/WEBP)',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
      ),
    );
  }

  Widget infoRow(String label, String value, {bool emphasize = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B5B4D)),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: emphasize ? 13 : 11.5,
                  fontWeight: FontWeight.bold,
                  color: emphasize
                      ? const Color(0xFF854836)
                      : const Color(0xFF3E2723),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tanggalPengajuan = Formatters.tanggalPanjang(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          PageHeader('Bukti Pembayaran', onBack: widget.onBack),
          if (_memuatTagihan)
            const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )
          else ...[
            if (_periodeSudahLunas ||
                _statusPembayaranSaatIni == 'terverifikasi' ||
                _statusPembayaranSaatIni == 'menunggu_verifikasi' ||
                _statusPembayaranSaatIni == 'ditolak') ...[
              _buildStatusBanner(),
              const SizedBox(height: 12),
            ],
            SectionCard(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.confirmation_number_rounded,
                      size: 18,
                      color: Color(0xFF854836),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Tiket Pembayaran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4A3427),
                      ),
                    ),
                    const Spacer(),
                    _buildTicketStatusChip(),
                  ],
                ),
                const Divider(height: 18, color: borderCream),
                infoRow('Periode Tagihan', _periodeText),
                infoRow('No. Kamar', _nomorKamar),
                infoRow('Jatuh Tempo', _jatuhTempoText),
                infoRow(
                  'Nominal Tagihan',
                  Formatters.rupiah(_nominalTagihan),
                  emphasize: true,
                ),
                infoRow('Metode Pembayaran', _metode),
                infoRow('Tanggal Pengajuan', tanggalPengajuan),
                if (_errorTagihan != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorTagihan!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB3261E),
                    ),
                  ),
                ],
              ],
            ),
            if (_bolehKirimBukti) ...[
              const SizedBox(height: 12),
              SectionCard(
                children: [
                  const Text('Unggah Bukti Transfer', style: labelStyle),
                  const SizedBox(height: 8),
                  _buildUploadPhotoBox(),
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: Color(0xFF7A6A58),
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Tanggal pengajuan dicatat otomatis sesuai waktu kirim hari ini.',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF7A6A58),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ActionButtons(
                onCancel: () {
                  if (loading) return;
                  setState(() {
                    _fotoFile = null;
                    _fotoBytes = null;
                  });
                },
                onSubmit: loading ? () {} : kirimBukti,
                submitLabel: loading ? 'Mengirim...' : 'Kirim Bukti',
              ),
            ],
          ],
        ],
      ),
    );
  }
}
