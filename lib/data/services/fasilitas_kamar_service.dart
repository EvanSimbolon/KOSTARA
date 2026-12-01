import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/jenis_fasilitas_model.dart';
import '../../domain/models/supabase_fasilitas_kamar_model.dart';

class FasilitasKamarService {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  // =========================
  // READ FASILITAS KAMAR
  // =========================

  Future<List<SupabaseFasilitasKamarModel>>
  getFasilitasKamar() async {
    final data = await _supabase
        .from('fasilitas_kamar')
        .select()
        .order('tanggal_pemasangan');

    return (data as List)
        .map(
          (item) =>
          SupabaseFasilitasKamarModel.fromMap(
            Map<String, dynamic>.from(item),
          ),
    )
        .toList();
  }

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
  // READ JENIS FASILITAS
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

  // =========================
  // CREATE
  // =========================

  Future<void> tambahFasilitasKamar(
      SupabaseFasilitasKamarModel fasilitas,
      ) async {
    await _supabase
        .from('fasilitas_kamar')
        .insert({
      'kamar_id': fasilitas.kamarId,
      'jenis_fasilitas_id':
      fasilitas.jenisFasilitasId,
      'jumlah': fasilitas.jumlah,
      'kondisi': fasilitas.kondisi,
      'tanggal_pemasangan':
      fasilitas.tanggalPemasangan
          ?.toIso8601String()
          .split('T')
          .first,
    });
  }

  // =========================
  // UPDATE
  // =========================

  Future<void> ubahFasilitasKamar(
      SupabaseFasilitasKamarModel fasilitas,
      ) async {
    await _supabase
        .from('fasilitas_kamar')
        .update({
      'kamar_id': fasilitas.kamarId,
      'jenis_fasilitas_id':
      fasilitas.jenisFasilitasId,
      'jumlah': fasilitas.jumlah,
      'kondisi': fasilitas.kondisi,
      'tanggal_pemasangan':
      fasilitas.tanggalPemasangan
          ?.toIso8601String()
          .split('T')
          .first,
    }).eq('id', fasilitas.id);
  }

  // =========================
  // DELETE
  // =========================

  Future<void> hapusFasilitasKamar(
      String id,
      ) async {
    await _supabase
        .from('fasilitas_kamar')
        .delete()
        .eq('id', id);
  }
}