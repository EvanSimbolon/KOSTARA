import 'package:flutter/material.dart';
import 'package:kostara/config/app_locale.dart';
import 'package:kostara/routing/app_routes.dart';

import 'package:kostara/data/services/kamar_service.dart';
import 'package:kostara/domain/models/supabase_kamar_model.dart';
import 'package:kostara/ui/core/ui/kostara_confirm_dialog.dart';
import 'package:kostara/ui/kamar/edit_kamar_page.dart';
import 'package:kostara/ui/kamar/tambah_kamar_page.dart';
import 'package:kostara/ui/kamar/view_models/kamar_view_model.dart';

class DataKamarPage extends StatefulWidget {
  const DataKamarPage({super.key});

  @override
  State<DataKamarPage> createState() => _DataKamarPageState();
}

class _DataKamarPageState extends State<DataKamarPage> {
  final TextEditingController searchController =
  TextEditingController();

  final KamarViewModel _viewModel = KamarViewModel();

  @override
  void initState() {
    super.initState();

    _viewModel.addListener(_onViewModelChanged);
    _viewModel.loadKamar();
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    searchController.dispose();
    super.dispose();
  }

  // =========================
  // TAMBAH KAMAR
  // =========================

  Future<void> bukaTambahKamar() async {
    final berhasil = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const TambahKamarPage(),
      ),
    );

    if (!mounted) return;
    if (berhasil == true) {
      await _viewModel.loadKamar();
    }
  }

  // =========================
  // EDIT KAMAR
  // =========================

  Future<void> bukaEditKamar(
      SupabaseKamarModel kamar,
      ) async {
    final berhasil = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditKamarPage(
          kamar: kamar,
        ),
      ),
    );

    if (!mounted) return;
    if (berhasil == true) {
      await _viewModel.loadKamar();
    }
  }

  // =========================
  // HAPUS KAMAR
  // =========================

  Future<void> hapusKamar(
      SupabaseKamarModel kamar,
      ) async {
    if (kamar.isTerisi) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Maaf, kamar tidak dapat dihapus karena masih ada penghuni',
              'Sorry, this room cannot be deleted because it is still occupied.',
            ),
          ),
        ),
      );
      return;
    }

    final konfirmasi = await showKostaraConfirmDialog(
      context: context,
      title: kostaraTr(
        'Hapus Kamar ${kamar.nomorKamar}?',
        'Delete Room ${kamar.nomorKamar}?',
      ),
      message: kostaraTr(
        'Data kamar dan fasilitas terkait akan dihapus secara permanen dan tidak dapat dipulihkan.',
        'Room data and its associated facilities will be permanently deleted and cannot be restored.',
      ),
      confirmLabel: kostaraTr('Hapus', 'Delete'),
      cancelLabel: kostaraTr('Batal', 'Cancel'),
      tone: KostaraDialogTone.destructive,
    );

    if (konfirmasi != true) {
      return;
    }

    try {
      await _viewModel.hapusKamar(kamar.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Kamar ${kamar.nomorKamar} berhasil dihapus.',
              'Room ${kamar.nomorKamar} was deleted successfully.',
            ),
          ),
        ),
      );

      await _viewModel.loadKamar();
    } on KamarMasihDihuniException {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Maaf, kamar tidak dapat dihapus karena masih ada penghuni',
              'Sorry, this room cannot be deleted because it is still occupied.',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kostaraTr(
              'Gagal menghapus kamar: $e',
              'Failed to delete room: $e',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kamarDitampilkan = _viewModel.daftarKamar;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8D8),
      body: SafeArea(
        top: false,
        child: Column(
          children: [

            // =========================
            // HEADER
            // =========================

            SizedBox(
              height: 140,
              child: Stack(
                children: [

                  Container(
                    height: 115,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFF753924),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(40),
                        bottomRight: Radius.circular(40),
                      ),
                    ),
                  ),

                  Positioned(
                    top: -30,
                    right: -20,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF7A61E),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),

                  Positioned(
                    top: 45,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              Navigator.of(context).maybePop(),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            context.tr('Data Kamar', 'Room Data'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.dataFasilitasKamar),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.chair_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  context.tr('Fasilitas', 'Facilities'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // SEARCH + TAMBAH
                  Positioned(
                    bottom: 0,
                    left: 16,
                    right: 16,
                    child: Row(
                      children: [

                        Expanded(
                          child: Container(
                            height: 46,
                            padding:
                            const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                              BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.08,
                                  ),
                                  blurRadius: 4,
                                  offset:
                                  const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [

                                const Icon(
                                  Icons.search,
                                  color: Color(0xFF333333),
                                  size: 22,
                                ),

                                const SizedBox(width: 8),

                                Expanded(
                                  child: TextField(
                                    controller:
                                    searchController,
                                    onChanged:
                                    _viewModel.cari,
                                    decoration: InputDecoration(
                                      hintText: context.tr(
                                        'Cari Nomor Kamar',
                                        'Search Room Number',
                                      ),
                                      hintStyle: const TextStyle(
                                        color: Color(0xFF888888),
                                        fontSize: 13,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        GestureDetector(
                          onTap: bukaTambahKamar,
                          child: Container(
                            height: 44,
                            padding:
                            const EdgeInsets.symmetric(
                              horizontal: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB22C),
                              borderRadius:
                              BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              context.tr('+ Tambah', '+ Add'),
                              style: const TextStyle(
                                color: Color(0xFF5A2A06),
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // =========================
            // LOADING
            // =========================

            if (_viewModel.isLoading)

              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )

            // =========================
            // ERROR
            // =========================

            else if (_viewModel.errorMessage != null)

              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _localizeErrorMessage(context, _viewModel.errorMessage!),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF753924),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              )

            // =========================
            // DATA KOSONG
            // =========================

            else if (kamarDitampilkan.isEmpty)

                Expanded(
                  child: Center(
                    child: Text(
                      context.tr('Kamar tidak ditemukan', 'No rooms found'),
                      style: const TextStyle(
                        color: Color(0xFF753924),
                      ),
                    ),
                  ),
                )

              // =========================
              // LIST KAMAR
              // =========================

              else

                Expanded(
                  child: ListView.separated(
                    padding:
                    const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    itemCount:
                    kamarDitampilkan.length,
                    separatorBuilder:
                        (context, index) =>
                    const SizedBox(height: 9),
                    itemBuilder:
                        (context, index) {

                      final item =
                      kamarDitampilkan[index];

                      return Container(
                        constraints: const BoxConstraints(minHeight: 68),
                        padding:
                        const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color:
                          const Color(0xFFFFFDF8),
                          borderRadius:
                          BorderRadius.circular(15),
                          border: Border.all(
                            color:
                            const Color(0xFFE5DECD),
                          ),
                        ),
                        child: Row(
                          children: [

                            // =========================
                            // AREA EDIT
                            // =========================

                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    bukaEditKamar(item),
                                child: Row(
                                  children: [

                                    Container(
                                      width: 66,
                                      height: 54,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3E7CF),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: item.fotoUrl != null &&
                                              item.fotoUrl!.isNotEmpty
                                          ? Image.network(
                                              item.fotoUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  const Icon(
                                                Icons.bed,
                                                color: Color(0xFFB57514),
                                                size: 27,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.bed,
                                              color: Color(0xFFB57514),
                                              size: 27,
                                            ),
                                    ),

                                    const SizedBox(
                                      width: 7,
                                    ),

                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                        mainAxisAlignment:
                                        MainAxisAlignment
                                            .center,
                                        children: [

                                          Text(
                                            item.nomorKamar,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                            const TextStyle(
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight
                                                  .bold,
                                              color:
                                              Color(
                                                0xFF261914,
                                              ),
                                            ),
                                          ),

                                          const SizedBox(
                                            height: 2,
                                          ),

                                          Text(
                                            '${context.tr('Tipe', 'Type')} : ${_displayTipeKamar(context, item.tipeKamar)} - ${formatHarga(item.hargaSewaBulanan)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                            const TextStyle(
                                              fontSize: 10,
                                              fontWeight:
                                              FontWeight
                                                  .w600,
                                              color:
                                              Color(
                                                0xFFB57514,
                                              ),
                                            ),
                                          ),

                                          const SizedBox(
                                            height: 3,
                                          ),

                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: item.isTerisi
                                                  ? const Color(0xFFFFD6D1)
                                                  : const Color(0xFFA5E8BE),
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                            ),
                                            child: Text(
                                              item.isTerisi
                                                  ? context.tr(
                                                      'Terisi',
                                                      'Occupied',
                                                    )
                                                  : context.tr(
                                                      'Tersedia',
                                                      'Available',
                                                    ),
                                              style: TextStyle(
                                                fontSize: 5.5,
                                                fontWeight: FontWeight.bold,
                                                color: item.isTerisi
                                                    ? const Color(0xFFB3261E)
                                                    : const Color(0xFF1B6533),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const Icon(
                                      Icons
                                          .edit_outlined,
                                      color:
                                      Color(0xFF753924),
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // =========================
                            // TOMBOL HAPUS
                            // =========================

                            const SizedBox(width: 5),

                            GestureDetector(
                              onTap: () =>
                                  hapusKamar(item),
                              child: Container(
                                width: 40,
                                height: 54,
                                decoration:
                                BoxDecoration(
                                  color:
                                  const Color(
                                    0xFFFFE4E1,
                                  ),
                                  borderRadius:
                                  BorderRadius.circular(
                                    9,
                                  ),
                                ),
                                child: const Icon(
                                  Icons
                                      .delete_outline,
                                  color:
                                  Color(0xFFB3261E),
                                  size: 21,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
          ],
        ),
      ),
    );
  }

  String _displayTipeKamar(BuildContext context, String? tipe) {
    final trimmed = (tipe ?? '').trim();
    if (trimmed.isEmpty) return '-';
    if (trimmed.toLowerCase() == 'standar') {
      return context.tr('Standar', 'Standard');
    }
    return trimmed;
  }

  String _localizeErrorMessage(BuildContext context, String raw) {
    const prefix = 'Gagal mengambil data kamar:';
    if (raw.startsWith(prefix)) {
      final detail = raw.substring(prefix.length).trim();
      return context.tr(raw, 'Failed to load room data: $detail');
    }
    return raw;
  }

  // =========================
  // FORMAT HARGA
  // =========================

  String formatHarga(double harga) {
    final nilai = harga.toStringAsFixed(0);

    final buffer = StringBuffer();

    for (int i = 0; i < nilai.length; i++) {
      if (i > 0 &&
          (nilai.length - i) % 3 == 0) {
        buffer.write('.');
      }

      buffer.write(nilai[i]);
    }

    return 'Rp$buffer';
  }
}
