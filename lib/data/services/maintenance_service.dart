import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/supabase_kamar_model.dart';
import '../../domain/models/supabase_maintenance_model.dart';

class MaintenanceService {
  final SupabaseClient _supabase = Supabase.instance.client;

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
  }

  Future<void> ubahMaintenance(SupabaseMaintenanceModel maintenance) =>
      updateMaintenance(maintenance);

  Future<void> hapusMaintenance(String id) async {
    await _supabase.from('maintenance').delete().eq('id', id);
  }
}
