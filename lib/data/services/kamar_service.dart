import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/supabase_kamar_model.dart';

class KamarService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<String>> getOwnerKosIds() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return const [];

    final ids = <String>{};
    try {
      final kosList = await _supabase
          .from('kos')
          .select('id')
          .eq('pemilik_id', user.id);
      for (final r in kosList) {
        if (r['id'] != null) ids.add(r['id'].toString());
      }
    } catch (_) {}

    try {
      final anggota = await _supabase
          .from('anggota_kos')
          .select('kos_id')
          .eq('pengguna_id', user.id)
          .eq('peran', 'pemilik')
          .eq('status', 'aktif');
      for (final r in anggota) {
        if (r['kos_id'] != null) ids.add(r['kos_id'].toString());
      }
    } catch (_) {}

    return ids.toList();
  }

  Future<String> getOwnerKosId() async {
    final ids = await getOwnerKosIds();
    if (ids.isEmpty) {
      throw StateError('Data kos pemilik tidak ditemukan untuk akun ini.');
    }
    return ids.first;
  }

  // =========================
  // MENGAMBIL SEMUA DATA KAMAR + STATUS TERISI
  // =========================
  Future<List<SupabaseKamarModel>> getKamar() async {
    final kosIds = await getOwnerKosIds();
    var query = _supabase.from('kamar').select();
    if (kosIds.isNotEmpty) {
      query = query.inFilter('kos_id', kosIds);
    }
    final data = await query.order('nomor_kamar');
    final kamarRows = (data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    final kamarIds = kamarRows
        .map((r) => r['id']?.toString())
        .whereType<String>()
        .toList();

    final occupiedIds = <String>{};
    if (kamarIds.isNotEmpty) {
      try {
        final penyewaanRows = await _supabase
            .from('penyewaan')
            .select('kamar_id, status')
            .inFilter('kamar_id', kamarIds)
            .inFilter('status', ['aktif', 'menunggu_mulai']);

        for (final row in penyewaanRows) {
          final kamarId = row['kamar_id']?.toString();
          if (kamarId != null) {
            occupiedIds.add(kamarId);
          }
        }
      } catch (_) {}
    }

    return kamarRows
        .map(
          (item) => SupabaseKamarModel.fromMap(
            item,
            isTerisi: occupiedIds.contains(item['id']?.toString()),
          ),
        )
        .toList();
  }

  // =========================
  // UPLOAD FOTO KAMAR
  // =========================
  Future<String> uploadFotoKamarBytes({
    required Uint8List bytes,
    required String kosId,
    String? fileName,
  }) async {
    final rawName = (fileName ?? '').trim();
    final rawExt = rawName.contains('.')
        ? rawName.split('.').last.toLowerCase()
        : 'jpg';
    final (ext, contentType) = switch (rawExt) {
      'png' => ('png', 'image/png'),
      'webp' => ('webp', 'image/webp'),
      'jpeg' || 'jpg' => ('jpg', 'image/jpeg'),
      _ => ('jpg', 'image/jpeg'),
    };

    final path = '$kosId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final storage = _supabase.storage.from('foto-kamar');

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

  Future<String> uploadFotoKamar(File foto, String kosId) async {
    final namaFile = foto.path.split(RegExp(r'[\\/]')).last;
    final bytes = await foto.readAsBytes();
    return uploadFotoKamarBytes(
      bytes: bytes,
      kosId: kosId,
      fileName: namaFile,
    );
  }

  bool _isMissingFotoUrlColumn(PostgrestException e) {
    final combined =
        '${e.code ?? ''} ${e.message} ${e.details ?? ''}'.toLowerCase();
    return combined.contains('foto_url') &&
        (e.code == 'PGRST204' ||
            e.code == '42703' ||
            combined.contains('column') ||
            combined.contains('schema cache'));
  }

  // =========================
  // MENAMBAHKAN KAMAR
  // =========================
  Future<String> tambahKamar(SupabaseKamarModel kamar) async {
    final payload = <String, dynamic>{
      'kos_id': kamar.kosId,
      'nomor_kamar': kamar.nomorKamar,
      'tipe_kamar': kamar.tipeKamar,
      'harga_sewa_bulanan': kamar.hargaSewaBulanan,
      'deskripsi': kamar.deskripsi,
      if (kamar.fotoUrl != null) 'foto_url': kamar.fotoUrl,
    };

    try {
      final result = await _supabase
          .from('kamar')
          .insert(payload)
          .select('id')
          .single();
      return result['id'].toString();
    } on PostgrestException catch (e) {
      if (kamar.fotoUrl != null && _isMissingFotoUrlColumn(e)) {
        payload.remove('foto_url');
        final result = await _supabase
            .from('kamar')
            .insert(payload)
            .select('id')
            .single();
        return result['id'].toString();
      }
      if (e.code == '23505') {
        throw Exception(
          'Nomor kamar "${kamar.nomorKamar}" sudah digunakan di kos ini.',
        );
      }
      rethrow;
    }
  }

  // =========================
  // MENGUBAH KAMAR
  // =========================
  Future<void> ubahKamar(SupabaseKamarModel kamar) async {
    final cleanId = kamar.id.trim();
    if (cleanId.isEmpty) {
      throw ArgumentError('ID kamar tidak valid.');
    }

    final payload = <String, dynamic>{
      'nomor_kamar': kamar.nomorKamar,
      'tipe_kamar': kamar.tipeKamar,
      'harga_sewa_bulanan': kamar.hargaSewaBulanan,
      'deskripsi': kamar.deskripsi,
      if (kamar.fotoUrl != null) 'foto_url': kamar.fotoUrl,
    };

    try {
      await _supabase.from('kamar').update(payload).eq('id', cleanId);
    } on PostgrestException catch (e) {
      if (kamar.fotoUrl != null && _isMissingFotoUrlColumn(e)) {
        payload.remove('foto_url');
        await _supabase.from('kamar').update(payload).eq('id', cleanId);
        return;
      }
      if (e.code == '23505') {
        throw Exception(
          'Nomor kamar "${kamar.nomorKamar}" sudah digunakan di kos ini.',
        );
      }
      rethrow;
    }
  }

  // =========================
  // MENGHAPUS KAMAR
  // =========================
  Future<void> hapusKamar(String id) async {
    try {
      await _supabase.from('kamar').delete().eq('id', id);
    } on PostgrestException catch (e) {
      final msg = '${e.code ?? ''} ${e.message} ${e.details ?? ''}'.toLowerCase();
      if (e.code == '23503' ||
          msg.contains('foreign key') ||
          msg.contains('violates') ||
          msg.contains('penyewaan')) {
        throw const KamarMasihDihuniException();
      }
      rethrow;
    }
  }
}

class KamarMasihDihuniException implements Exception {
  const KamarMasihDihuniException();

  @override
  String toString() =>
      'Maaf, kamar tidak dapat dihapus karena masih ada penghuni';
}
