import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

import '../../../data/services/maintenance_service.dart';

class AdminKeluhanScreen extends StatefulWidget {
  const AdminKeluhanScreen({super.key});

  @override
  State<AdminKeluhanScreen> createState() => _AdminKeluhanScreenState();
}

class _AdminKeluhanScreenState extends State<AdminKeluhanScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final MaintenanceService _maintenanceService = MaintenanceService();

  static const List<String> _filters = [
    'Semua',
    'dilaporkan',
    'diproses',
    'selesai',
  ];

  String _selectedFilter = 'Semua';
  bool _isLoading = true;
  bool _isUpdatingStatus = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _muatKeluhan();
  }

  Future<List<String>> _ambilKosIdsPemilik() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return const [];

    final ids = <String>{};
    try {
      final kosList = await _supabase
          .from('kos')
          .select('id')
          .eq('pemilik_id', user.id);
      for (final row in kosList) {
        final id = row['id']?.toString();
        if (id != null && id.isNotEmpty) ids.add(id);
      }
    } catch (_) {}

    try {
      final anggota = await _supabase
          .from('anggota_kos')
          .select('kos_id')
          .eq('pengguna_id', user.id)
          .eq('peran', 'pemilik')
          .eq('status', 'aktif');
      for (final row in anggota) {
        final id = row['kos_id']?.toString();
        if (id != null && id.isNotEmpty) ids.add(id);
      }
    } catch (_) {}

    return ids.toList();
  }

  Future<void> _muatKeluhan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final kosIds = await _ambilKosIdsPemilik();
      if (kosIds.isEmpty) {
        if (!mounted) return;
        setState(() {
          _items = [];
          _isLoading = false;
        });
        return;
      }

      // Peta pelapor_id -> nomor kamar & kamar_id dari penyewaan (prioritas aktif)
      final kamarByPelapor = <String, String>{};
      final kamarIdByPelapor = <String, String>{};
      final pelaporDiKosPemilik = <String>{};
      try {
        final sewaRows = await _supabase
            .from('penyewaan')
            .select(
              'penghuni_id, kamar_id, status, '
              'kamar!inner ( id, nomor_kamar, kos_id )',
            )
            .inFilter('kamar.kos_id', kosIds)
            .order('tanggal_mulai', ascending: false);

        final activeRows = <Map<String, dynamic>>[];
        final otherRows = <Map<String, dynamic>>[];
        for (final raw in sewaRows) {
          final row = Map<String, dynamic>.from(raw as Map);
          final status = (row['status']?.toString() ?? '').toLowerCase();
          if (status == 'aktif') {
            activeRows.add(row);
          } else {
            otherRows.add(row);
          }
        }

        for (final row in [...activeRows, ...otherRows]) {
          final pid = row['penghuni_id']?.toString();
          final kamar = row['kamar'] as Map<String, dynamic>?;
          final nomor = kamar?['nomor_kamar']?.toString();
          final kamarId =
              row['kamar_id']?.toString() ?? kamar?['id']?.toString();
          if (pid != null) {
            pelaporDiKosPemilik.add(pid);
            if (nomor != null && !kamarByPelapor.containsKey(pid)) {
              kamarByPelapor[pid] = nomor;
            }
            if (kamarId != null &&
                kamarId.isNotEmpty &&
                !kamarIdByPelapor.containsKey(pid)) {
              kamarIdByPelapor[pid] = kamarId;
            }
          }
        }
      } catch (e) {
        debugPrint('AdminKeluhanScreen penyewaan lookup: $e');
      }

      List<dynamic> rows;
      try {
        rows = await _supabase
            .from('laporan_kerusakan')
            .select(
              'id, pelapor_id, fasilitas_kamar_id, fasilitas_nama, foto_url, '
              'foto_selesai_url, judul, deskripsi, status, dilaporkan_pada, '
              'diselesaikan_pada, '
              'pengguna!laporan_kerusakan_pelapor_id_fkey ( nama_lengkap ), '
              'fasilitas_kamar ( kamar ( id, nomor_kamar, kos_id ), '
              'jenis_fasilitas ( nama_fasilitas ) )',
            )
            .order('dilaporkan_pada', ascending: false);
      } catch (_) {
        try {
          // Fallback jika kolom foto_selesai_url belum ditambahkan di DB.
          rows = await _supabase
              .from('laporan_kerusakan')
              .select(
                'id, pelapor_id, fasilitas_kamar_id, fasilitas_nama, foto_url, '
                'judul, deskripsi, status, dilaporkan_pada, diselesaikan_pada, '
                'pengguna!laporan_kerusakan_pelapor_id_fkey ( nama_lengkap ), '
                'fasilitas_kamar ( kamar ( id, nomor_kamar, kos_id ), '
                'jenis_fasilitas ( nama_fasilitas ) )',
              )
              .order('dilaporkan_pada', ascending: false);
        } catch (_) {
          // Fallback jika kolom foto_url / fasilitas_nama belum ditambahkan di DB.
          rows = await _supabase
              .from('laporan_kerusakan')
              .select(
                'id, pelapor_id, fasilitas_kamar_id, '
                'judul, deskripsi, status, dilaporkan_pada, diselesaikan_pada, '
                'pengguna!laporan_kerusakan_pelapor_id_fkey ( nama_lengkap ), '
                'fasilitas_kamar ( kamar ( id, nomor_kamar, kos_id ), '
                'jenis_fasilitas ( nama_fasilitas ) )',
              )
              .order('dilaporkan_pada', ascending: false);
        }
      }

      final fotoProfilByPelapor = <String, String>{};
      final allPelaporIds = <String>{
        ...pelaporDiKosPemilik,
        for (final raw in rows)
          if ((raw as Map)['pelapor_id'] != null)
            raw['pelapor_id'].toString(),
      }..removeWhere((id) => id.isEmpty);
      if (allPelaporIds.isNotEmpty) {
        try {
          final profilRows = await _supabase
              .from('profil_pengguna')
              .select('pengguna_id, foto_url')
              .inFilter('pengguna_id', allPelaporIds.toList());
          for (final raw in profilRows) {
            final pRow = Map<String, dynamic>.from(raw as Map);
            final uid = pRow['pengguna_id']?.toString();
            final url = pRow['foto_url']?.toString().trim();
            if (uid != null && url != null && url.isNotEmpty) {
              fotoProfilByPelapor[uid] = url;
            }
          }
        } catch (e) {
          debugPrint('AdminKeluhanScreen profil_pengguna lookup: $e');
        }
      }

      final parsed = <Map<String, dynamic>>[];
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw as Map);
        final pelaporId = row['pelapor_id']?.toString() ?? '';
        final pengguna = row['pengguna'] as Map<String, dynamic>?;
        final fk = row['fasilitas_kamar'] as Map<String, dynamic>?;
        final fkKamar = fk?['kamar'] as Map<String, dynamic>?;
        final fkJenis = fk?['jenis_fasilitas'] as Map<String, dynamic>?;

        final fkKosId = fkKamar?['kos_id']?.toString();
        final cocokKos =
            (fkKosId != null && kosIds.contains(fkKosId)) ||
            pelaporDiKosPemilik.contains(pelaporId);
        if (!cocokKos) continue;

        final kamarId =
            fkKamar?['id']?.toString() ?? kamarIdByPelapor[pelaporId];
        final nomorKamar =
            fkKamar?['nomor_kamar']?.toString() ??
            kamarByPelapor[pelaporId] ??
            '-';
        final fasilitasNama =
            fkJenis?['nama_fasilitas']?.toString() ??
            row['fasilitas_nama']?.toString() ??
            '-';

        final rawJudul = row['judul']?.toString().trim();
        final rawPelapor = pengguna?['nama_lengkap']?.toString().trim();

        parsed.add({
          'id': row['id']?.toString() ?? '',
          'judul': (rawJudul != null && rawJudul.isNotEmpty)
              ? rawJudul
              : 'Keluhan',
          'has_custom_judul': rawJudul != null && rawJudul.isNotEmpty,
          'deskripsi': row['deskripsi']?.toString() ?? '-',
          'status': (row['status']?.toString() ?? 'dilaporkan').toLowerCase(),
          'pelapor': (rawPelapor != null && rawPelapor.isNotEmpty)
              ? rawPelapor
              : 'Penghuni',
          'has_custom_pelapor': rawPelapor != null && rawPelapor.isNotEmpty,
          'pelapor_foto_url': fotoProfilByPelapor[pelaporId],
          'kamar_id': kamarId,
          'kamar': nomorKamar,
          'fasilitas': fasilitasNama,
          'foto_url': row['foto_url']?.toString(),
          'foto_selesai_url': row['foto_selesai_url']?.toString(),
          'dilaporkan_pada': row['dilaporkan_pada']?.toString() ?? '',
          'diselesaikan_pada': row['diselesaikan_pada']?.toString() ?? '',
        });
      }

      if (!mounted) return;
      setState(() {
        _items = parsed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = kostaraTr(
          'Gagal memuat daftar keluhan: $e',
          'Failed to load complaints list: $e',
        );
      });
    }
  }

  Future<void> _ubahStatus(Map<String, dynamic> item, String statusBaru) async {
    if (_isUpdatingStatus) return;

    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      await _supabase
          .from('laporan_kerusakan')
          .update({
            'status': statusBaru,
            'diselesaikan_pada': statusBaru == 'selesai'
                ? DateTime.now().toIso8601String()
                : null,
          })
          .eq('id', item['id']);

      String pesanSnackBar = kostaraTr(
        'Status keluhan diubah menjadi ${_labelStatus(statusBaru)}',
        'Complaint status changed to ${_labelStatus(statusBaru)}',
      );

      final syncedMaintenance = await _maintenanceService.sinkronDariKeluhan(
        kamarId: item['kamar_id']?.toString(),
        judul: item['judul']?.toString() ?? 'Keluhan',
        fasilitas: item['fasilitas']?.toString() ?? '-',
        pelapor: item['pelapor']?.toString() ?? 'Penghuni',
        deskripsi: item['deskripsi']?.toString() ?? '-',
        statusKeluhan: statusBaru,
      );

      if (statusBaru == 'diproses' && syncedMaintenance) {
        pesanSnackBar = kostaraTr(
          'Status diubah ke Diproses & otomatis masuk ke daftar Maintenance',
          'Status changed to In Progress & automatically added to Maintenance list',
        );
      } else if (syncedMaintenance) {
        pesanSnackBar = kostaraTr(
          'Status keluhan & Maintenance diperbarui menjadi ${_labelStatus(statusBaru)}',
          'Complaint & Maintenance status updated to ${_labelStatus(statusBaru)}',
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanSnackBar)),
      );
      await _muatKeluhan();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Gagal memperbarui status: $e',
              'Failed to update status: $e',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingStatus = false;
        });
      }
    }
  }

  void _pilihStatusDariDropdown(Map<String, dynamic> item, String statusBaru) {
    if (_isUpdatingStatus) return;
    final statusSaatIni = item['status'] as String;
    if (statusBaru == 'selesai') {
      if (statusBaru != statusSaatIni ||
          (item['foto_selesai_url'] as String?)?.trim().isNotEmpty != true) {
        _tampilkanDialogFotoSelesai(item);
      }
    } else if (statusBaru != statusSaatIni) {
      _ubahStatus(item, statusBaru);
    }
  }

  String _ekstensiDariNama(String nama) {
    final clean = nama.split('?').first;
    if (!clean.contains('.')) return 'jpg';
    final ext = clean.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' => ext,
      _ => 'jpg',
    };
  }

  String _mimeTypeDariEkstensi(String ext) {
    return switch (ext.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
  }

  Future<void> _tampilkanDialogFotoSelesai(Map<String, dynamic> item) async {
    Uint8List? fotoBytes;
    String fotoNama = 'bukti.jpg';
    bool sedangMengunggah = false;
    String? errorLokal;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> pilihSumberFoto(ImageSource source) async {
              if (sedangMengunggah) return;
              try {
                final picked = await ImagePicker().pickImage(
                  source: source,
                  imageQuality: 80,
                );
                if (picked == null) return;
                final bytes = await picked.readAsBytes();
                if (!dialogCtx.mounted) return;
                setDialogState(() {
                  fotoBytes = bytes;
                  fotoNama = picked.name.isNotEmpty ? picked.name : picked.path;
                  errorLokal = null;
                });
              } catch (e) {
                if (!dialogCtx.mounted) return;
                setDialogState(() {
                  errorLokal = kostaraTr(
                    'Gagal mengambil foto: $e',
                    'Failed to pick photo: $e',
                  );
                });
              }
            }

            Future<void> simpanDanSelesaikan() async {
              if (fotoBytes == null || sedangMengunggah) {
                if (fotoBytes == null) {
                  setDialogState(() {
                    errorLokal = kostaraTr(
                      'Foto bukti penyelesaian wajib diunggah terlebih dahulu.',
                      'Completion proof photo must be uploaded first.',
                    );
                  });
                }
                return;
              }

              setDialogState(() {
                sedangMengunggah = true;
                errorLokal = null;
              });

              try {
                final ext = _ekstensiDariNama(fotoNama);
                final mimeType = _mimeTypeDariEkstensi(ext);
                final storagePath =
                    'selesai/${item['id']}/${DateTime.now().millisecondsSinceEpoch}.$ext';

                await _supabase.storage
                    .from('foto-keluhan')
                    .uploadBinary(
                      storagePath,
                      fotoBytes!,
                      fileOptions: FileOptions(
                        contentType: mimeType,
                        upsert: true,
                      ),
                    );

                final fotoSelesaiUrl = _supabase.storage
                    .from('foto-keluhan')
                    .getPublicUrl(storagePath);

                await _supabase
                    .from('laporan_kerusakan')
                    .update({
                      'status': 'selesai',
                      'diselesaikan_pada': DateTime.now().toIso8601String(),
                      'foto_selesai_url': fotoSelesaiUrl,
                    })
                    .eq('id', item['id']);

                var syncedMaintenance = false;
                try {
                  syncedMaintenance = await _maintenanceService
                      .sinkronDariKeluhan(
                        kamarId: item['kamar_id']?.toString(),
                        judul: item['judul']?.toString() ?? 'Keluhan',
                        fasilitas: item['fasilitas']?.toString() ?? '-',
                        pelapor: item['pelapor']?.toString() ?? 'Penghuni',
                        deskripsi: item['deskripsi']?.toString() ?? '-',
                        statusKeluhan: 'selesai',
                        fotoSelesaiUrl: fotoSelesaiUrl,
                      );
                } catch (e) {
                  debugPrint('Sinkron maintenance saat selesai keluhan: $e');
                }

                if (dialogCtx.mounted) {
                  Navigator.of(dialogCtx).pop();
                }
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      syncedMaintenance
                          ? kostaraTr(
                              'Keluhan selesai, foto bukti tersimpan & Maintenance ikut diperbarui',
                              'Complaint completed, proof photo saved & Maintenance updated',
                            )
                          : kostaraTr(
                              'Keluhan selesai & foto bukti penyelesaian tersimpan',
                              'Complaint completed & completion proof photo saved',
                            ),
                    ),
                  ),
                );
                await _muatKeluhan();
              } catch (e) {
                if (!dialogCtx.mounted) return;
                setDialogState(() {
                  sedangMengunggah = false;
                  errorLokal = kostaraTr(
                    'Gagal menyimpan penyelesaian: $e',
                    'Failed to save completion: $e',
                  );
                });
              }
            }

            final judulDialog = item['has_custom_judul'] == false
                ? ctx.tr('Keluhan', 'Complaint')
                : item['judul'].toString();

            return Dialog(
              backgroundColor: const Color(0xFFFFFBF3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD9F3DF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.verified_outlined,
                              color: Color(0xFF2E8B57),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ctx.tr(
                                    'Bukti Penyelesaian Keluhan',
                                    'Complaint Completion Proof',
                                  ),
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2B1810),
                                  ),
                                ),
                                Text(
                                  '$judulDialog • ${ctx.tr('Kamar', 'Room')} ${item['kamar']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0C2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(
                              0xFFE69500,
                            ).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: Color(0xFF854836),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                ctx.tr(
                                  'Wajib unggah foto bukti penyelesaian keluhan sebelum menandai Selesai.',
                                  'Please upload a completion proof photo before marking as Completed.',
                                ),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF4A3427),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: sedangMengunggah
                                  ? null
                                  : () => pilihSumberFoto(ImageSource.camera),
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                size: 18,
                              ),
                              label: Text(
                                ctx.tr('Kamera', 'Camera'),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF854836),
                                side: const BorderSide(
                                  color: Color(0xFF854836),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: sedangMengunggah
                                  ? null
                                  : () => pilihSumberFoto(ImageSource.gallery),
                              icon: const Icon(
                                Icons.photo_library_outlined,
                                size: 18,
                              ),
                              label: Text(
                                ctx.tr('Galeri', 'Gallery'),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF854836),
                                side: const BorderSide(
                                  color: Color(0xFF854836),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (fotoBytes != null)
                        Stack(
                          alignment: Alignment.topRight,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                fotoBytes!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            if (!sedangMengunggah)
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: CircleAvatar(
                                  radius: 14,
                                  backgroundColor: Colors.black.withValues(
                                    alpha: 0.65,
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    onPressed: () {
                                      setDialogState(() {
                                        fotoBytes = null;
                                      });
                                    },
                                  ),
                                ),
                              ),
                          ],
                        )
                      else
                        Container(
                          height: 130,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6ECDC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDEC9A4)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.add_a_photo_outlined,
                                size: 32,
                                color: Color(0xFF854836),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ctx.tr(
                                  'Belum ada foto bukti dipilih',
                                  'No proof photo selected yet',
                                ),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF4A3427),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ctx.tr(
                                  'Pilih dari Kamera atau Galeri di atas',
                                  'Choose from Camera or Gallery above',
                                ),
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (errorLokal != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          errorLokal!,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFFD9534F),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: sedangMengunggah
                                  ? null
                                  : () => Navigator.of(dialogCtx).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF4A3427),
                                side: const BorderSide(
                                  color: Color(0xFFDEC9A4),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                ctx.tr('Batal', 'Cancel'),
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed:
                                  (fotoBytes == null || sedangMengunggah)
                                  ? null
                                  : simpanDanSelesaikan,
                              icon: sedangMengunggah
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 18,
                                    ),
                              label: Text(
                                sedangMengunggah
                                    ? ctx.tr('Menyimpan...', 'Saving...')
                                    : ctx.tr(
                                        'Simpan & Selesaikan',
                                        'Save & Complete',
                                      ),
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2E8B57),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey.shade300,
                                disabledForegroundColor: Colors.grey.shade600,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _labelStatus(String status) {
    return switch (status.toLowerCase()) {
      'dilaporkan' => kostaraTr('Dilaporkan', 'Reported'),
      'diproses' => kostaraTr('Diproses', 'In Progress'),
      'selesai' => kostaraTr('Selesai', 'Completed'),
      'ditolak' => kostaraTr('Ditolak', 'Rejected'),
      _ => status,
    };
  }

  Color _warnaStatus(String status) {
    return switch (status.toLowerCase()) {
      'dilaporkan' => const Color(0xFFD9534F),
      'diproses' => const Color(0xFFE69500),
      'selesai' => const Color(0xFF2E8B57),
      _ => Colors.grey,
    };
  }

  Color _bgStatus(String status) {
    return switch (status.toLowerCase()) {
      'dilaporkan' => const Color(0xFFFFE3E1),
      'diproses' => const Color(0xFFFFF0C2),
      'selesai' => const Color(0xFFD9F3DF),
      _ => const Color(0xFFEDEDED),
    };
  }

  String _formatTanggal(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '-';
    final bulan = KostaraLocaleService.instance.isEnglish
        ? const [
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
          ]
        : const [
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
    return '${dt.day} ${bulan[dt.month - 1]} ${dt.year}';
  }

  List<Map<String, dynamic>> get _filteredItems {
    if (_selectedFilter == 'Semua') return _items;
    return _items.where((e) => e['status'] == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final list = _filteredItems;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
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
                      Text(
                        context.tr('Daftar Keluhan', 'Complaints List'),
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                          '${_items.length} laporan penghuni',
                          _items.length == 1
                              ? '1 tenant report'
                              : '${_items.length} tenant reports',
                        ),
                        style: GoogleFonts.inter(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _muatKeluhan,
                  tooltip: context.tr('Muat ulang', 'Refresh'),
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
                    ? _items.length
                    : _items.where((e) => e['status'] == filter).length;
                final label = filter == 'Semua'
                    ? context.tr('Semua', 'All')
                    : _labelStatus(filter);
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
                              ? const Color(0xFF854836)
                              : const Color(0xFFFFF0D4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$label ($count)',
                          style: GoogleFonts.inter(
                            color: selected
                                ? Colors.white
                                : const Color(0xFF4A3427),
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
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF854836)),
                  )
                : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(color: Colors.red),
                      ),
                    ),
                  )
                : list.isEmpty
                ? Center(
                    child: Text(
                      context.tr('Belum ada keluhan', 'No complaints yet'),
                      style: GoogleFonts.inter(color: Colors.black54),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _muatKeluhan,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          _buildKeluhanCard(list[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarBubble({
    required Widget child,
    Color backgroundColor = const Color(0xFFFFF0D4),
  }) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _buildPhotoThumb({
    required String imageUrl,
    required String label,
    required Color badgeColor,
  }) {
    return Expanded(
      child: KostaraPressable(
        pressedScale: 0.98,
        child: GestureDetector(
          onTap: () => _tampilkanFotoKeluhan(imageUrl),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Image.network(
                  imageUrl,
                  height: 112,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, _, _) => Container(
                    height: 84,
                    color: const Color(0xFFF3E7CF),
                    alignment: Alignment.center,
                    child: Text(
                      ctx.tr('Foto gagal dimuat', 'Failed to load photo'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.all(6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.zoom_in_rounded,
                        color: Colors.white,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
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

  Widget _buildKeluhanCard(Map<String, dynamic> item) {
    final status = item['status'] as String;
    final judulDisplay = item['has_custom_judul'] == false
        ? context.tr('Keluhan', 'Complaint')
        : (item['judul'] as String);
    final pelapor = item['has_custom_pelapor'] == false
        ? context.tr('Penghuni', 'Tenant')
        : (item['pelapor'] as String? ?? context.tr('Penghuni', 'Tenant'))
            .trim();
    final pelaporFotoUrl =
        (item['pelapor_foto_url'] as String?)?.trim() ?? '';
    final initial = pelapor.isNotEmpty ? pelapor[0].toUpperCase() : 'P';
    final fotoUrl = (item['foto_url'] as String?)?.trim() ?? '';
    final fotoSelesaiUrl = (item['foto_selesai_url'] as String?)?.trim() ?? '';
    final dilaporkan = item['dilaporkan_pada'] as String? ?? '';
    final diselesaikan = item['diselesaikan_pada'] as String? ?? '';
    final tanggalBaris = (status == 'selesai' && diselesaikan.isNotEmpty)
        ? '${_formatTanggal(dilaporkan)} – ${_formatTanggal(diselesaikan)}'
        : context.tr(
            'Dilaporkan ${_formatTanggal(dilaporkan)}',
            'Reported ${_formatTanggal(dilaporkan)}',
          );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDEC9A4), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris Atas: Judul + Rentang Tanggal di kiri, Arrow Dropdown Status di kanan
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judulDisplay,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2B1810),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tanggalBaris,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF7D6A58),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Khusus Admin: arrow dropdown memicu pemilihan status keluhan
              PopupMenuButton<String>(
                enabled: !_isUpdatingStatus,
                tooltip: context.tr(
                  'Ubah status keluhan',
                  'Change complaint status',
                ),
                color: const Color(0xFFFFFCF5),
                elevation: 6,
                offset: const Offset(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFDEC9A4)),
                ),
                onSelected: (st) => _pilihStatusDariDropdown(item, st),
                itemBuilder: (ctx) => [
                  for (final st in ['dilaporkan', 'diproses', 'selesai'])
                    PopupMenuItem<String>(
                      value: st,
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: _warnaStatus(st),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _labelStatus(st),
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: st == status
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: const Color(0xFF2B1810),
                                  ),
                                ),
                                if (st == 'selesai')
                                  Text(
                                    ctx.tr(
                                      'Wajib foto bukti',
                                      'Proof photo required',
                                    ),
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      color: const Color(0xFF2E8B57),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (st == status)
                            Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: _warnaStatus(st),
                            ),
                        ],
                      ),
                    ),
                ],
                child: KostaraPressable(
                  pressedScale: 0.92,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFF4A3427),
                      size: 21,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Pill putih tanpa outline: cukup foto profil + nama akun penghuni
          Container(
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildAvatarBubble(
                  backgroundColor: const Color(0xFFFFE5B4),
                  child: pelaporFotoUrl.isNotEmpty
                      ? Image.network(
                          pelaporFotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              initial,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF854836),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initial,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF854836),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    pelapor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF5D4D42),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item['deskripsi'] as String,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: const Color(0xFF3A2D28),
              height: 1.4,
            ),
          ),
          if (fotoUrl.isNotEmpty || fotoSelesaiUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (fotoUrl.isNotEmpty)
                  _buildPhotoThumb(
                    imageUrl: fotoUrl,
                    label: context.tr('Foto Keluhan', 'Complaint Photo'),
                    badgeColor: const Color(0xFF4A3427),
                  ),
                if (fotoUrl.isNotEmpty && fotoSelesaiUrl.isNotEmpty)
                  const SizedBox(width: 10),
                if (fotoSelesaiUrl.isNotEmpty)
                  _buildPhotoThumb(
                    imageUrl: fotoSelesaiUrl,
                    label: context.tr('Bukti Selesai', 'Completion Proof'),
                    badgeColor: const Color(0xFF2E8B57),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          // Baris Bawah: Kamar & Fasilitas di kiri, Pill Status lembut di kanan
          Row(
            children: [
              Expanded(
                child: Text(
                  '${context.tr('Kamar', 'Room')} ${item['kamar']} • ${item['fasilitas']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF7D6A58),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _bgStatus(status),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  _labelStatus(status),
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _warnaStatus(status),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _tampilkanFotoKeluhan(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: Colors.black,
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (errCtx, _, _) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        errCtx.tr(
                          'Foto gagal dimuat',
                          'Failed to load photo',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: ctx.tr('Tutup', 'Close'),
              onPressed: () => Navigator.of(ctx).pop(),
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
            ),
          ],
        ),
      ),
    );
  }
}
