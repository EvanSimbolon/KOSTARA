import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:belajar_dart/ui/core/themes/app_colors.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ---------- HALAMAN: DAFTAR & RIWAYAT KELUHAN PENGHUNI ----------
class AjukanKeluhanScreen extends StatefulWidget {
  final VoidCallback onBack;
  const AjukanKeluhanScreen({super.key, required this.onBack});

  @override
  State<AjukanKeluhanScreen> createState() => _AjukanKeluhanScreenState();
}

class _AjukanKeluhanScreenState extends State<AjukanKeluhanScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const List<String> _filters = ['Semua', 'Diproses', 'Selesai'];

  String _selectedFilter = 'Semua';
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _muatRiwayatKeluhan();
  }

  Future<void> _muatRiwayatKeluhan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final user = _supabase.auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() {
        _items = [];
        _isLoading = false;
        _errorMessage = 'Kamu belum login';
      });
      return;
    }

    try {
      List<dynamic> rows;
      try {
        rows = await _supabase
            .from('laporan_kerusakan')
            .select(
              'id, judul, deskripsi, status, dilaporkan_pada, diselesaikan_pada, '
              'fasilitas_nama, foto_url, foto_selesai_url, '
              'fasilitas_kamar ( jenis_fasilitas ( nama_fasilitas ) )',
            )
            .eq('pelapor_id', user.id)
            .order('dilaporkan_pada', ascending: false);
      } catch (_) {
        try {
          // Fallback jika kolom foto_selesai_url belum tersedia di DB.
          rows = await _supabase
              .from('laporan_kerusakan')
              .select(
                'id, judul, deskripsi, status, dilaporkan_pada, diselesaikan_pada, '
                'fasilitas_nama, foto_url, '
                'fasilitas_kamar ( jenis_fasilitas ( nama_fasilitas ) )',
              )
              .eq('pelapor_id', user.id)
              .order('dilaporkan_pada', ascending: false);
        } catch (_) {
          // Fallback jika kolom foto_url / fasilitas_nama belum tersedia di DB.
          rows = await _supabase
              .from('laporan_kerusakan')
              .select(
                'id, judul, deskripsi, status, dilaporkan_pada, diselesaikan_pada, '
                'fasilitas_kamar ( jenis_fasilitas ( nama_fasilitas ) )',
              )
              .eq('pelapor_id', user.id)
              .order('dilaporkan_pada', ascending: false);
        }
      }

      final parsed = <Map<String, dynamic>>[];
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw as Map);
        final fk = row['fasilitas_kamar'] as Map<String, dynamic>?;
        final fkJenis = fk?['jenis_fasilitas'] as Map<String, dynamic>?;
        final fasilitasNama =
            fkJenis?['nama_fasilitas']?.toString() ??
            row['fasilitas_nama']?.toString() ??
            '-';

        parsed.add({
          'id': row['id']?.toString() ?? '',
          'judul': row['judul']?.toString() ?? 'Keluhan',
          'deskripsi': row['deskripsi']?.toString() ?? '-',
          'status': (row['status']?.toString() ?? 'dilaporkan').toLowerCase(),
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
        _errorMessage = 'Gagal memuat riwayat keluhan: $e';
      });
    }
  }

  Future<void> _bukaFormAjukanKeluhan() async {
    final berhasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormAjukanKeluhanPage()),
    );
    if (berhasil == true && mounted) {
      await _muatRiwayatKeluhan();
    }
  }

  bool _isAktif(String status) {
    final s = status.toLowerCase();
    return s == 'dilaporkan' || s == 'diproses';
  }

  bool _isRiwayatSelesai(String status) {
    final s = status.toLowerCase();
    return s == 'selesai' || s == 'ditolak';
  }

  String _labelStatus(String status) {
    return switch (status.toLowerCase()) {
      'dilaporkan' => 'Dilaporkan',
      'diproses' => 'Diproses',
      'selesai' => 'Selesai',
      'ditolak' => 'Ditolak',
      _ => status,
    };
  }

  Color _warnaStatus(String status) {
    return switch (status.toLowerCase()) {
      'dilaporkan' => const Color(0xFFD9534F),
      'diproses' => const Color(0xFFE69500),
      'selesai' => const Color(0xFF2E8B57),
      'ditolak' => const Color(0xFFC62828),
      _ => Colors.grey,
    };
  }

  Color _bgStatus(String status) {
    return switch (status.toLowerCase()) {
      'dilaporkan' => const Color(0xFFFFE3E1),
      'diproses' => const Color(0xFFFFF0C2),
      'selesai' => const Color(0xFFD9F3DF),
      'ditolak' => const Color(0xFFFFDAD6),
      _ => const Color(0xFFEDEDED),
    };
  }

  String _formatTanggal(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '-';
    const bulan = [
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

  void _tampilkanFotoZoom(String imageUrl, {String? title}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                color: Colors.black,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null && title.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(14, 12, 44, 10),
                        color: Colors.black87,
                        child: Text(
                          title,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Flexible(
                      child: InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 4.0,
                        child: Image.network(imageUrl, fit: BoxFit.contain),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(ctx).pop(),
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aktifList = _items
        .where((e) => _isAktif(e['status'] as String))
        .toList();
    final selesaiList = _items
        .where((e) => _isRiwayatSelesai(e['status'] as String))
        .toList();

    final showAktif =
        _selectedFilter == 'Semua' || _selectedFilter == 'Diproses';
    final showSelesai =
        _selectedFilter == 'Semua' || _selectedFilter == 'Selesai';

    final hasVisibleItems =
        (showAktif && aktifList.isNotEmpty) ||
        (showSelesai && selesaiList.isNotEmpty);

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: PageHeader('Keluhan', onBack: widget.onBack)),
            IconButton(
              onPressed: _muatRiwayatKeluhan,
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF4A3427)),
            ),
            const SizedBox(width: 8),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _bukaFormAjukanKeluhan,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: Text(
                'Ajukan Keluhan',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF854836),
                foregroundColor: Colors.white,
                elevation: 2,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = _filters[index];
              final selected = _selectedFilter == filter;
              final count = switch (filter) {
                'Semua' => _items.length,
                'Diproses' => aktifList.length,
                'Selesai' => selesaiList.length,
                _ => 0,
              };
              return GestureDetector(
                onTap: () => setState(() => _selectedFilter = filter),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF854836)
                        : const Color(0xFFFFF0D4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF854836).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '$filter ($count)',
                    style: GoogleFonts.inter(
                      color: selected ? Colors.white : const Color(0xFF4A3427),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF854836)),
                )
              : _errorMessage != null
              ? RefreshIndicator(
                  onRefresh: _muatRiwayatKeluhan,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 48),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(color: Colors.red),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _muatRiwayatKeluhan,
                  child: !hasVisibleItems
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 40),
                            const Icon(
                              Icons.assignment_outlined,
                              size: 52,
                              color: Color(0xFFC9A87C),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _items.isEmpty
                                  ? 'Belum ada riwayat keluhan'
                                  : 'Tidak ada keluhan pada kategori ini',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF4A3427),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tekan tombol "Ajukan Keluhan" di atas untuk melaporkan kerusakan atau kendala kamar.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          children: [
                            if (showAktif && aktifList.isNotEmpty) ...[
                              _buildSectionTitle(
                                title: 'Keluhan Aktif',
                                count: aktifList.length,
                                icon: Icons.pending_actions_rounded,
                                color: const Color(0xFFE69500),
                              ),
                              const SizedBox(height: 8),
                              for (final item in aktifList) ...[
                                _buildHistoryCard(item),
                                const SizedBox(height: 12),
                              ],
                            ],
                            if (showSelesai && selesaiList.isNotEmpty) ...[
                              if (showAktif && aktifList.isNotEmpty)
                                const SizedBox(height: 6),
                              _buildSectionTitle(
                                title: 'Riwayat Keluhan Selesai',
                                count: selesaiList.length,
                                icon: Icons.task_alt_rounded,
                                color: const Color(0xFF2E8B57),
                              ),
                              const SizedBox(height: 8),
                              for (final item in selesaiList) ...[
                                _buildHistoryCard(item),
                                const SizedBox(height: 12),
                              ],
                            ],
                          ],
                        ),
                ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF4A3427),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    final status = item['status'] as String;
    final fotoUrl = (item['foto_url'] as String?)?.trim() ?? '';
    final fotoSelesaiUrl = (item['foto_selesai_url'] as String?)?.trim() ?? '';
    final dilaporkanPada = item['dilaporkan_pada'] as String? ?? '';
    final diselesaikanPada = item['diselesaikan_pada'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderCream, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item['judul'] as String,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2B1810),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _bgStatus(status),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _labelStatus(status),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _warnaStatus(status),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.build_outlined,
                size: 14,
                color: Color(0xFFC07F00),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Fasilitas: ${item['fasilitas']}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFC07F00),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item['deskripsi'] as String,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: const Color(0xFF3A2D28),
            ),
          ),
          if (fotoUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Foto Keluhan Anda',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF854836),
              ),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () =>
                  _tampilkanFotoZoom(fotoUrl, title: 'Foto Keluhan Anda'),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Image.network(
                      fotoUrl,
                      height: 115,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 70,
                        color: const Color(0xFFF3E7CF),
                        alignment: Alignment.center,
                        child: const Text(
                          'Foto keluhan gagal dimuat',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.all(6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.zoom_in, color: Colors.white, size: 13),
                          SizedBox(width: 4),
                          Text(
                            'Perbesar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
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
          ],
          if (status == 'selesai' && fotoSelesaiUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF7EE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF2E8B57).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: Color(0xFF2E8B57),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Bukti Penyelesaian dari Admin',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2E8B57),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _tampilkanFotoZoom(
                      fotoSelesaiUrl,
                      title: 'Bukti Penyelesaian dari Admin',
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Image.network(
                            fotoSelesaiUrl,
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 80,
                              color: const Color(0xFFD9F3DF),
                              alignment: Alignment.center,
                              child: const Text(
                                'Foto bukti penyelesaian gagal dimuat',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.all(8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF2E8B57,
                              ).withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_in,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Lihat Foto',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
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
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: Colors.black45,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dilaporkan: ${_formatTanggal(dilaporkanPada)}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
              if (status == 'selesai' && diselesaikanPada.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 13,
                      color: Color(0xFF2E8B57),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Selesai: ${_formatTanggal(diselesaikanPada)}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2E8B57),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- HALAMAN: FORM AJUKAN KELUHAN ----------
class FormAjukanKeluhanPage extends StatefulWidget {
  const FormAjukanKeluhanPage({super.key});

  @override
  State<FormAjukanKeluhanPage> createState() => _FormAjukanKeluhanPageState();
}

class _FormAjukanKeluhanPageState extends State<FormAjukanKeluhanPage> {
  final kategoriList = [
    'Fasilitas Kamar',
    'Kebersihan',
    'Listrik & Air',
    'Keamanan',
    'Lainnya',
  ];
  String? kategori;
  List<Map<String, dynamic>> fasilitasList = [];
  final fasilitasCtrl = TextEditingController();
  final deskripsiCtrl = TextEditingController();
  Uint8List? _fotoBytes;
  String _fotoNama = 'keluhan.jpg';
  bool memuatFasilitas = true;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _muatFasilitas();
  }

  @override
  void dispose() {
    fasilitasCtrl.dispose();
    deskripsiCtrl.dispose();
    super.dispose();
  }

  Future<void> _muatFasilitas() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => memuatFasilitas = false);
      return;
    }

    try {
      final penyewaan = await client
          .from('penyewaan')
          .select('kamar_id')
          .eq('penghuni_id', user.id)
          .inFilter('status', ['aktif', 'menunggu_mulai'])
          .order('tanggal_mulai', ascending: false)
          .limit(1)
          .maybeSingle();

      final kamarId = penyewaan?['kamar_id'] as String?;
      if (kamarId == null) return;

      final fasilitas = await client
          .from('fasilitas_kamar')
          .select('id, jenis_fasilitas (nama_fasilitas)')
          .eq('kamar_id', kamarId)
          .order('id');

      if (!mounted) return;
      setState(() {
        fasilitasList = fasilitas
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      });
    } catch (error) {
      debugPrint('Gagal memuat fasilitas keluhan: $error');
    } finally {
      if (mounted) setState(() => memuatFasilitas = false);
    }
  }

  String _namaFasilitas(Map<String, dynamic> item) {
    final jenis = item['jenis_fasilitas'];
    if (jenis is Map && jenis['nama_fasilitas'] != null) {
      return jenis['nama_fasilitas'].toString();
    }
    return 'Fasilitas kamar';
  }

  String? _fasilitasIdUntukNama(String nama) {
    final dicari = nama.trim().toLowerCase();
    for (final item in fasilitasList) {
      if (_namaFasilitas(item).trim().toLowerCase() == dicari) {
        return item['id'] as String?;
      }
    }
    return null;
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

  Future<void> _pilihFotoDari(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fotoBytes = bytes;
        _fotoNama = picked.name.isNotEmpty ? picked.name : picked.path;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memilih foto: $e')));
    }
  }

  void _tampilkanPilihanSumberFoto() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFBF3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Sumber Foto',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF4A3427),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: Color(0xFF854836),
                ),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pilihFotoDari(ImageSource.camera);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF854836),
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pilihFotoDari(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> kirimKeluhan() async {
    final fasilitasNama = fasilitasCtrl.text.trim();
    if (kategori == null ||
        fasilitasNama.isEmpty ||
        deskripsiCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kategori, fasilitas, dan deskripsi wajib diisi'),
        ),
      );
      return;
    }

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Kamu belum login')));
      return;
    }

    final fasilitasId = _fasilitasIdUntukNama(fasilitasNama);

    setState(() => loading = true);
    try {
      String? fotoUrl;
      if (_fotoBytes != null) {
        final ext = _ekstensiDariNama(_fotoNama);
        final mimeType = _mimeTypeDariEkstensi(ext);
        final path = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await client.storage
            .from('foto-keluhan')
            .uploadBinary(
              path,
              _fotoBytes!,
              fileOptions: FileOptions(contentType: mimeType, upsert: true),
            );
        fotoUrl = client.storage.from('foto-keluhan').getPublicUrl(path);
      }

      final payload = <String, dynamic>{
        'pelapor_id': user.id,
        'fasilitas_kamar_id': fasilitasId,
        if (fasilitasId == null) 'fasilitas_nama': fasilitasNama,
        'judul': kategori,
        'deskripsi': deskripsiCtrl.text.trim(),
        'status': 'dilaporkan',
        'foto_url': ?fotoUrl,
      };

      try {
        await client.from('laporan_kerusakan').insert(payload);
      } on PostgrestException catch (e) {
        if (fotoUrl != null && e.message.toLowerCase().contains('foto_url')) {
          payload.remove('foto_url');
          await client.from('laporan_kerusakan').insert(payload);
        } else {
          rethrow;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Keluhan berhasil dikirim')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final pesan = e is PostgrestException ? e.message : e.toString();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengirim: $pesan')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7D4),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              PageHeader(
                'Ajukan Keluhan',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              SectionCard(
                children: [
                  const Text('Kategori Keluhan', style: labelStyle),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4DF),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: DropdownButtonFormField<String>(
                      initialValue: kategori,
                      isExpanded: true,
                      dropdownColor: const Color(0xFFFFF4DF),
                      borderRadius: BorderRadius.circular(10),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.keyboard_arrow_down),
                      items: kategoriList
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => kategori = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Fasilitas Terkait', style: labelStyle),
                  const SizedBox(height: 6),
                  TextField(
                    controller: fasilitasCtrl,
                    style: const TextStyle(fontSize: 12),
                    decoration: fieldDecoration(
                      hint: 'Contoh: AC kamar, kran bocor, lampu mati',
                    ).copyWith(fillColor: const Color(0xFFFFF4DF)),
                  ),
                  if (memuatFasilitas)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(),
                    )
                  else if (fasilitasList.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Belum ada fasilitas terdaftar. Tuliskan fasilitas secara manual.',
                        style: TextStyle(fontSize: 10),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Fasilitas terdaftar: '
                        '${fasilitasList.map(_namaFasilitas).join(', ')}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text('Deskripsi', style: labelStyle),
                  const SizedBox(height: 6),
                  TextField(
                    controller: deskripsiCtrl,
                    maxLines: 5,
                    decoration: fieldDecoration().copyWith(
                      fillColor: const Color(0xFFFFF4DF),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Foto (Opsional)', style: labelStyle),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: loading ? null : _tampilkanPilihanSumberFoto,
                    child: Container(
                      width: double.infinity,
                      height: 140,
                      decoration: BoxDecoration(
                        color: uploadGray,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderCream),
                      ),
                      child: _fotoBytes != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Image.memory(
                                    _fotoBytes!,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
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
                                      onPressed: loading
                                          ? null
                                          : () => setState(
                                              () => _fotoBytes = null,
                                            ),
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
                                  'Pilih Foto Keluhan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'ambil dari kamera atau unggah dari galeri',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              ActionButtons(
                onCancel: () => Navigator.of(context).maybePop(),
                onSubmit: loading ? () {} : kirimKeluhan,
                submitLabel: loading ? 'Mengirim...' : 'Kirim',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
