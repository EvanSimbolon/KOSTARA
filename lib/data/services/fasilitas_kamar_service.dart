import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/jenis_fasilitas_model.dart';
import '../../domain/models/supabase_fasilitas_kamar_model.dart';

class FasilitasKamarService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // =========================
  // READ FASILITAS BY KAMAR
  // =========================

  Future<List<SupabaseFasilitasKamarModel>> ambilFasilitasByKamar(
    String kamarId,
  ) async {
    final data = await _supabase
        .from('fasilitas_kamar')
        .select()
        .eq('kamar_id', kamarId)
        .order('tanggal_pemasangan');

    return (data as List)
        .map(
          (item) => SupabaseFasilitasKamarModel.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  // =========================
  // READ JENIS FASILITAS (MASTER)
  // =========================

  Future<List<JenisFasilitasModel>> getJenisFasilitas() async {
    final data = await _supabase
        .from('jenis_fasilitas')
        .select()
        .order('nama_fasilitas');

    return (data as List)
        .map(
          (item) => JenisFasilitasModel.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<List<JenisFasilitasModel>> ambilSemuaJenisFasilitas() {
    return getJenisFasilitas();
  }

  // =========================
  // CREATE JENIS FASILITAS (MASTER)
  // =========================

  Future<JenisFasilitasModel> tambahJenisFasilitas({
    required String namaFasilitas,
    String? deskripsi,
  }) async {
    final trimmedNama = namaFasilitas.trim();
    if (trimmedNama.isEmpty) {
      throw ArgumentError('Nama fasilitas wajib diisi.');
    }

    final existingList = await getJenisFasilitas();
    final targetLower = trimmedNama.toLowerCase();
    for (final item in existingList) {
      if (item.namaFasilitas.trim().toLowerCase() == targetLower) {
        return item;
      }
    }

    final trimmedDeskripsi = deskripsi?.trim();
    final payload = <String, dynamic>{
      'nama_fasilitas': trimmedNama,
      if (trimmedDeskripsi != null && trimmedDeskripsi.isNotEmpty)
        'deskripsi': trimmedDeskripsi,
    };

    final inserted = await _supabase
        .from('jenis_fasilitas')
        .insert(payload)
        .select()
        .single();

    return JenisFasilitasModel.fromMap(
      Map<String, dynamic>.from(inserted),
    );
  }

  // =========================
  // UPDATE JENIS FASILITAS (MASTER)
  // =========================

  Future<JenisFasilitasModel> ubahJenisFasilitas({
    required int id,
    required String namaFasilitas,
    String? deskripsi,
  }) async {
    final trimmedNama = namaFasilitas.trim();
    if (trimmedNama.isEmpty) {
      throw ArgumentError('Nama fasilitas wajib diisi.');
    }

    final existingList = await getJenisFasilitas();
    final targetLower = trimmedNama.toLowerCase();
    for (final item in existingList) {
      if (item.id != id &&
          item.namaFasilitas.trim().toLowerCase() == targetLower) {
        throw Exception('Fasilitas "$trimmedNama" sudah terdaftar.');
      }
    }

    final trimmedDeskripsi = deskripsi?.trim();
    final payload = <String, dynamic>{
      'nama_fasilitas': trimmedNama,
      'deskripsi': (trimmedDeskripsi == null || trimmedDeskripsi.isEmpty)
          ? null
          : trimmedDeskripsi,
    };

    final updated = await _supabase
        .from('jenis_fasilitas')
        .update(payload)
        .eq('id', id)
        .select()
        .single();

    return JenisFasilitasModel.fromMap(
      Map<String, dynamic>.from(updated),
    );
  }

  // =========================
  // DELETE JENIS FASILITAS (MASTER)
  // =========================

  Future<void> hapusJenisFasilitas(int id) async {
    try {
      await _supabase.from('jenis_fasilitas').delete().eq('id', id);
    } on PostgrestException catch (e) {
      final msg =
          '${e.code ?? ''} ${e.message} ${e.details ?? ''}'.toLowerCase();
      if (e.code == '23503' ||
          msg.contains('foreign key') ||
          msg.contains('violates')) {
        throw Exception(
          'Fasilitas tidak dapat dihapus karena masih digunakan oleh kamar.',
        );
      }
      rethrow;
    }
  }

  // =========================
  // SYNC FASILITAS UNTUK KAMAR
  // =========================

  Future<void> simpanFasilitasUntukKamar({
    required String kamarId,
    required List<int> jenisFasilitasIds,
  }) async {
    final existingRows = await ambilFasilitasByKamar(kamarId);
    final desiredIds = jenisFasilitasIds.toSet();
    final existingJenisIds = existingRows
        .map((row) => row.jenisFasilitasId)
        .toSet();

    final toInsert = desiredIds
        .where((id) => !existingJenisIds.contains(id))
        .map(
          (jenisId) => <String, dynamic>{
            'kamar_id': kamarId,
            'jenis_fasilitas_id': jenisId,
            'jumlah': 1,
            'kondisi': 'baik',
          },
        )
        .toList();

    if (toInsert.isNotEmpty) {
      await _supabase.from('fasilitas_kamar').insert(toInsert);
    }

    final toRemove = existingRows
        .where((row) => !desiredIds.contains(row.jenisFasilitasId))
        .toList();

    for (final row in toRemove) {
      try {
        await _supabase.from('fasilitas_kamar').delete().eq('id', row.id);
      } on PostgrestException catch (e) {
        final msg =
            '${e.code ?? ''} ${e.message} ${e.details ?? ''}'.toLowerCase();
        if (e.code == '23503' ||
            msg.contains('foreign key') ||
            msg.contains('violates')) {
          continue;
        }
        rethrow;
      }
    }
  }
}
