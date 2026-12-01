import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/jenis_fasilitas_model.dart';
import '../../domain/models/supabase_fasilitas_kamar_model.dart';

class FasilitasKamarService {
  final SupabaseClient _supabase = Supabase.instance.client;

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  JenisFasilitasModel _parseJenisFasilitas(Map<String, dynamic> map) {
    final id = _parseInt(map['id']);
    if (id == null) {
      throw const FormatException('ID jenis fasilitas tidak valid.');
    }
    return JenisFasilitasModel(
      id: id,
      namaFasilitas: map['nama_fasilitas']?.toString() ?? '',
      deskripsi: map['deskripsi']?.toString(),
    );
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

    final result = <SupabaseFasilitasKamarModel>[];
    for (final raw in (data as List)) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final id = map['id']?.toString() ?? '';
      final jenisId = _parseInt(map['jenis_fasilitas_id']);
      if (id.isEmpty || jenisId == null) continue;

      final rawTanggal = map['tanggal_pemasangan']?.toString();
      result.add(
        SupabaseFasilitasKamarModel(
          id: id,
          kamarId: map['kamar_id']?.toString() ?? kamarId,
          jenisFasilitasId: jenisId,
          jumlah: _parseInt(map['jumlah']) ?? 1,
          kondisi: map['kondisi']?.toString() ?? 'baik',
          tanggalPemasangan: rawTanggal != null && rawTanggal.isNotEmpty
              ? DateTime.tryParse(rawTanggal)
              : null,
        ),
      );
    }
    return result;
  }

  // =========================
  // READ JENIS FASILITAS (MASTER)
  // =========================

  Future<List<JenisFasilitasModel>> getJenisFasilitas() async {
    final data = await _supabase
        .from('jenis_fasilitas')
        .select()
        .order('nama_fasilitas');

    final result = <JenisFasilitasModel>[];
    for (final raw in (data as List)) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final id = _parseInt(map['id']);
      final nama = map['nama_fasilitas']?.toString().trim() ?? '';
      if (id == null || nama.isEmpty) continue;
      result.add(
        JenisFasilitasModel(
          id: id,
          namaFasilitas: nama,
          deskripsi: map['deskripsi']?.toString(),
        ),
      );
    }
    return result;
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

    return _parseJenisFasilitas(Map<String, dynamic>.from(inserted));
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

    return _parseJenisFasilitas(Map<String, dynamic>.from(updated));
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
    final cleanKamarId = kamarId.trim();
    if (cleanKamarId.isEmpty) {
      throw ArgumentError('ID kamar tidak valid.');
    }

    final rawExisting = await _supabase
        .from('fasilitas_kamar')
        .select('id, jenis_fasilitas_id')
        .eq('kamar_id', cleanKamarId);

    final existingById = <String, int>{};
    final existingJenisIds = <int>{};
    for (final raw in (rawExisting as List)) {
      if (raw is! Map) continue;
      final rowId = raw['id']?.toString();
      final jenisId = _parseInt(raw['jenis_fasilitas_id']);
      if (rowId == null || rowId.isEmpty || jenisId == null) continue;
      existingById[rowId] = jenisId;
      existingJenisIds.add(jenisId);
    }

    final desiredIds = jenisFasilitasIds.where((id) => id > 0).toSet();

    final missingIds =
        desiredIds.where((id) => !existingJenisIds.contains(id)).toList();

    if (missingIds.isNotEmpty) {
      // Coba tanpa mengirim kolom 'kondisi' terlebih dahulu agar memakai DEFAULT
      // kolom database, lalu fallback ke 'Baik' / 'baik' bila kena check constraint 23514.
      final kandidatKondisi = <String?>[null, 'Baik', 'baik', 'Normal'];
      Object? lastError;
      var berhasil = false;

      for (final kondisi in kandidatKondisi) {
        final rowsToUpsert = missingIds
            .map(
              (jenisId) => <String, dynamic>{
                'kamar_id': cleanKamarId,
                'jenis_fasilitas_id': jenisId,
                'jumlah': 1,
                if (kondisi != null) 'kondisi': kondisi,
              },
            )
            .toList();

        try {
          try {
            await _supabase.from('fasilitas_kamar').upsert(
                  rowsToUpsert,
                  onConflict: 'kamar_id,jenis_fasilitas_id',
                  ignoreDuplicates: true,
                );
          } on PostgrestException catch (e) {
            if (e.code == '42P10') {
              await _supabase.from('fasilitas_kamar').insert(rowsToUpsert);
            } else {
              rethrow;
            }
          }
          berhasil = true;
          break;
        } on PostgrestException catch (e) {
          lastError = e;
          if (e.code == '23514' || e.code == '23502') {
            continue;
          }
          rethrow;
        }
      }

      if (!berhasil && lastError != null) {
        throw lastError;
      }
    }

    for (final entry in existingById.entries) {
      if (desiredIds.contains(entry.value)) continue;
      try {
        await _supabase.from('fasilitas_kamar').delete().eq('id', entry.key);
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
