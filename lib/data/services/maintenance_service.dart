import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/supabase_kamar_model.dart';
import '../../domain/models/supabase_maintenance_model.dart';

class MaintenanceService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static String buildJenisPerawatanDariKeluhan({
    required String judul,
    required String fasilitas,
  }) {
    return '${judul.trim()} (${fasilitas.trim()})';
  }

  static String buildCatatanDariKeluhan({
    required String pelapor,
    required String deskripsi,
  }) {
    return 'Dari keluhan ${pelapor.trim()}: ${deskripsi.trim()}';
  }

  static bool isCatatanDariKeluhan(String? catatan) {
    return (catatan ?? '').trim().toLowerCase().startsWith('dari keluhan');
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

  Future<List<SupabaseMaintenanceModel>> ambilSemuaMaintenance() async {
    final kosIds = await _ambilKosIdsPemilik();
    if (kosIds.isEmpty) return [];

    final data = await _supabase
        .from('maintenance')
        .select('*, kamar!inner(nomor_kamar, kos_id)')
        .inFilter('kamar.kos_id', kosIds)
        .order('tanggal_perawatan', ascending: false);

    return (data as List)
        .map(
          (item) => SupabaseMaintenanceModel.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<List<SupabaseMaintenanceModel>> getMaintenance() =>
      ambilSemuaMaintenance();

  Future<List<SupabaseKamarModel>> getKamar() async {
    final kosIds = await _ambilKosIdsPemilik();
    if (kosIds.isEmpty) return [];

    final data = await _supabase
        .from('kamar')
        .select()
        .inFilter('kos_id', kosIds)
        .order('nomor_kamar');

    return (data as List)
        .map(
          (item) => SupabaseKamarModel.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  (String ext, String contentType) _resolveImageFormat({
    required Uint8List bytes,
    String? fileName,
    String? mimeType,
  }) {
    // Deteksi signature header gambar terlebih dahulu agar sesuai dengan
    // allowed_mime_types bucket (image/jpeg, image/png, image/webp).
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return ('png', 'image/png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return ('webp', 'image/webp');
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return ('jpg', 'image/jpeg');
    }

    final mime = (mimeType ?? '').toLowerCase();
    final name = (fileName ?? '').toLowerCase();
    if (mime.contains('png') || name.endsWith('.png')) {
      return ('png', 'image/png');
    }
    if (mime.contains('webp') || name.endsWith('.webp')) {
      return ('webp', 'image/webp');
    }
    return ('jpg', 'image/jpeg');
  }

  Future<String> uploadFotoVerifikasi({
    required Uint8List bytes,
    required String kamarId,
    String? fileName,
    String? mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw const StorageException('File foto kosong atau tidak valid.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw const StorageException(
        'Ukuran foto melebihi batas maksimal 5 MB.',
      );
    }

    final (ext, contentType) = _resolveImageFormat(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );
    final path = '$kamarId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final storage = _supabase.storage.from('foto-maintenance');

    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        contentType: contentType,
        upsert: true,
      ),
    );
    return storage.getPublicUrl(path);
  }

  Future<void> tambahMaintenance(
    SupabaseMaintenanceModel maintenance,
  ) async {
    final payload = <String, dynamic>{
      'kamar_id': maintenance.kamarId,
      'jenis_perawatan': maintenance.jenisPerawatan,
      'tanggal_perawatan': maintenance.tanggalPerawatan
          .toIso8601String()
          .split('T')
          .first,
      'teknisi': maintenance.teknisi,
      'status': maintenance.status,
      'catatan': maintenance.catatan,
      if (maintenance.fotoUrl != null && maintenance.fotoUrl!.trim().isNotEmpty)
        'foto_url': maintenance.fotoUrl!.trim(),
    };

    await _supabase.from('maintenance').insert(payload);
  }

  Future<void> updateMaintenance(
    SupabaseMaintenanceModel maintenance,
  ) async {
    final payload = <String, dynamic>{
      'kamar_id': maintenance.kamarId,
      'jenis_perawatan': maintenance.jenisPerawatan,
      'tanggal_perawatan': maintenance.tanggalPerawatan
          .toIso8601String()
          .split('T')
          .first,
      'teknisi': maintenance.teknisi,
      'status': maintenance.status,
      'catatan': maintenance.catatan,
      if (maintenance.fotoUrl != null && maintenance.fotoUrl!.trim().isNotEmpty)
        'foto_url': maintenance.fotoUrl!.trim(),
    };

    final updated = await _supabase
        .from('maintenance')
        .update(payload)
        .eq('id', maintenance.id)
        .select('id, foto_url')
        .maybeSingle();

    if (updated == null) {
      throw const PostgrestException(
        message:
            'Data maintenance tidak ditemukan atau Anda tidak memiliki izin untuk mengubahnya.',
      );
    }

    // Jika maintenance ini berasal dari keluhan penghuni, sinkronkan balik
    // status (dan foto bukti jika ada) ke tabel laporan_kerusakan.
    await _sinkronBalikKeKeluhan(maintenance);
  }

  /// Menyelaraskan data di tabel `maintenance` setiap kali status keluhan
  /// berubah (`diproses`, `selesai`, `dilaporkan`, `dibatalkan`).
  /// Mengembalikan `true` jika ada baris maintenance yang dibuat atau diperbarui.
  Future<bool> sinkronDariKeluhan({
    required String? kamarId,
    required String judul,
    required String fasilitas,
    required String pelapor,
    required String deskripsi,
    required String statusKeluhan,
    String? fotoSelesaiUrl,
  }) async {
    final cleanKamarId = kamarId?.trim() ?? '';
    if (cleanKamarId.isEmpty) return false;

    final jenisPerawatan = buildJenisPerawatanDariKeluhan(
      judul: judul,
      fasilitas: fasilitas,
    );
    final catatanKeluhan = buildCatatanDariKeluhan(
      pelapor: pelapor,
      deskripsi: deskripsi,
    );
    final normalizedStatus = statusKeluhan.trim().toLowerCase();

    List<Map<String, dynamic>> candidates;
    try {
      final raw = await _supabase
          .from('maintenance')
          .select('id, status, catatan, tanggal_perawatan')
          .eq('kamar_id', cleanKamarId)
          .eq('jenis_perawatan', jenisPerawatan)
          .order('dibuat_pada', ascending: false);
      candidates = (raw as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      final raw = await _supabase
          .from('maintenance')
          .select('id, status, catatan, tanggal_perawatan')
          .eq('kamar_id', cleanKamarId)
          .eq('jenis_perawatan', jenisPerawatan)
          .order('tanggal_perawatan', ascending: false);
      candidates = (raw as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }

    final exactPrefix = 'dari keluhan ${pelapor.trim().toLowerCase()}:';
    final expectedLower = catatanKeluhan.toLowerCase();

    final exactMatches = candidates.where((row) {
      final note = (row['catatan']?.toString() ?? '').trim().toLowerCase();
      return note == expectedLower || note.startsWith(exactPrefix);
    }).toList();

    final keluhanMatches = exactMatches.isNotEmpty
        ? exactMatches
        : candidates
              .where((row) => isCatatanDariKeluhan(row['catatan']?.toString()))
              .toList();

    final linked = keluhanMatches.isNotEmpty ? keluhanMatches : candidates;

    if (normalizedStatus == 'diproses') {
      if (linked.isEmpty) {
        await tambahMaintenance(
          SupabaseMaintenanceModel(
            id: '',
            kamarId: cleanKamarId,
            jenisPerawatan: jenisPerawatan,
            tanggalPerawatan: DateTime.now(),
            status: 'Proses',
            catatan: catatanKeluhan,
          ),
        );
        return true;
      }

      final latest = linked.first;
      final latestId = latest['id']?.toString() ?? '';
      final latestStatus = (latest['status']?.toString() ?? '').toLowerCase();
      if (latestId.isNotEmpty && latestStatus != 'proses') {
        await _updateMaintenanceRows([latestId], {'status': 'Proses'});
      }
      return true;
    }

    if (normalizedStatus == 'selesai') {
      if (linked.isEmpty) return false;

      final activeIds = linked
          .where((row) {
            final st = (row['status']?.toString() ?? '').toLowerCase();
            return st == 'terjadwal' || st == 'proses';
          })
          .map((row) => row['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      final targetIds = activeIds.isNotEmpty
          ? activeIds
          : [linked.first['id']?.toString() ?? '']
                .where((id) => id.isNotEmpty)
                .toList();
      if (targetIds.isEmpty) return false;

      final payload = <String, dynamic>{
        'status': 'Selesai',
        if (fotoSelesaiUrl != null && fotoSelesaiUrl.trim().isNotEmpty)
          'foto_url': fotoSelesaiUrl.trim(),
      };
      await _updateMaintenanceRows(targetIds, payload);
      return true;
    }

    if (normalizedStatus == 'dilaporkan') {
      final prosesIds = linked
          .where(
            (row) => (row['status']?.toString() ?? '').toLowerCase() == 'proses',
          )
          .map((row) => row['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
      if (prosesIds.isEmpty) return false;
      await _updateMaintenanceRows(prosesIds, {'status': 'Terjadwal'});
      return true;
    }

    if (normalizedStatus == 'dibatalkan') {
      final activeIds = linked
          .where((row) {
            final st = (row['status']?.toString() ?? '').toLowerCase();
            return st == 'terjadwal' || st == 'proses';
          })
          .map((row) => row['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
      if (activeIds.isEmpty) return false;
      await _updateMaintenanceRows(activeIds, {'status': 'Dibatalkan'});
      return true;
    }

    return false;
  }

  Future<void> _updateMaintenanceRows(
    List<String> ids,
    Map<String, dynamic> payload,
  ) async {
    if (ids.isEmpty) return;
    try {
      await _supabase
          .from('maintenance')
          .update(payload)
          .inFilter('id', ids);
    } catch (_) {
      if (payload.containsKey('foto_url')) {
        final fallback = Map<String, dynamic>.from(payload)..remove('foto_url');
        await _supabase
            .from('maintenance')
            .update(fallback)
            .inFilter('id', ids);
      } else {
        rethrow;
      }
    }
  }

  Future<void> _sinkronBalikKeKeluhan(
    SupabaseMaintenanceModel maintenance,
  ) async {
    if (!isCatatanDariKeluhan(maintenance.catatan)) return;
    final st = maintenance.status.trim().toLowerCase();
    final String? targetKeluhanStatus = switch (st) {
      'selesai' => 'selesai',
      'proses' => 'diproses',
      'terjadwal' => 'dilaporkan',
      _ => null,
    };
    if (targetKeluhanStatus == null) return;

    try {
      final jenis = maintenance.jenisPerawatan.trim();
      final parenIdx = jenis.lastIndexOf(' (');
      final judulKeluhan = parenIdx > 0 ? jenis.substring(0, parenIdx).trim() : jenis;
      if (judulKeluhan.isEmpty) return;

      final rows = await _supabase
          .from('laporan_kerusakan')
          .select(
            'id, pelapor_id, judul, status, '
            'fasilitas_kamar ( kamar_id )',
          )
          .eq('judul', judulKeluhan)
          .order('dilaporkan_pada', ascending: false);

      final sewaRows = await _supabase
          .from('penyewaan')
          .select('penghuni_id')
          .eq('kamar_id', maintenance.kamarId);
      final pelaporDiKamar = (sewaRows as List)
          .map((r) => (r as Map)['penghuni_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();

      for (final raw in rows as List) {
        final row = Map<String, dynamic>.from(raw as Map);
        final fk = row['fasilitas_kamar'] as Map<String, dynamic>?;
        final fkKamarId = fk?['kamar_id']?.toString();
        final pelaporId = row['pelapor_id']?.toString() ?? '';
        final cocokKamar =
            fkKamarId == maintenance.kamarId || pelaporDiKamar.contains(pelaporId);
        if (!cocokKamar) continue;

        final currentStatus = (row['status']?.toString() ?? '').toLowerCase();
        if (currentStatus == targetKeluhanStatus &&
            (targetKeluhanStatus != 'selesai' ||
                (maintenance.fotoUrl ?? '').trim().isEmpty)) {
          break;
        }

        final updatePayload = <String, dynamic>{
          'status': targetKeluhanStatus,
          if (targetKeluhanStatus == 'selesai')
            'diselesaikan_pada': DateTime.now().toIso8601String(),
          if (targetKeluhanStatus == 'selesai' &&
              (maintenance.fotoUrl ?? '').trim().isNotEmpty)
            'foto_selesai_url': maintenance.fotoUrl!.trim(),
        };
        try {
          await _supabase
              .from('laporan_kerusakan')
              .update(updatePayload)
              .eq('id', row['id']);
        } catch (_) {
          updatePayload.remove('foto_selesai_url');
          await _supabase
              .from('laporan_kerusakan')
              .update(updatePayload)
              .eq('id', row['id']);
        }
        break;
      }
    } catch (e) {
      debugPrint('MaintenanceService._sinkronBalikKeKeluhan error: $e');
    }
  }

  Future<void> ubahMaintenance(SupabaseMaintenanceModel maintenance) =>
      updateMaintenance(maintenance);

  Future<void> hapusMaintenance(String id) async {
    await _supabase.from('maintenance').delete().eq('id', id);
  }
}
