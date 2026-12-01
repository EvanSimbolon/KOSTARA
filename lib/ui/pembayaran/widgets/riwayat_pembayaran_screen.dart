import 'package:flutter/material.dart';
import 'package:belajar_dart/domain/models/riwayat_pembayaran.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/core/themes/app_colors.dart';
import 'package:belajar_dart/ui/core/ui/common_widgets.dart';
import 'package:belajar_dart/ui/pembayaran/view_models/riwayat_pembayaran_view_model.dart';

// ---------- HALAMAN: RIWAYAT PEMBAYARAN ----------
class RiwayatPembayaranScreen extends StatefulWidget {
  final VoidCallback onBack;
  const RiwayatPembayaranScreen({super.key, required this.onBack});

  @override
  State<RiwayatPembayaranScreen> createState() =>
      _RiwayatPembayaranScreenState();
}

class _RiwayatPembayaranScreenState extends State<RiwayatPembayaranScreen> {
  final RiwayatPembayaranViewModel _viewModel = RiwayatPembayaranViewModel();

  final filters = const ['Semua', 'Menunggu', 'Berhasil'];

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
    _viewModel.load();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _viewModel.hasil;
    return Column(
      children: [
        PageHeader('Riwayat Pembayaran', onBack: widget.onBack),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDEC9A4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              onChanged: _viewModel.cari,
              style: const TextStyle(fontSize: 13, color: Color(0xFF2B1810)),
              decoration: const InputDecoration(
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: Color(0xFF6B5A4E),
                  size: 20,
                ),
                hintText: 'Cari Bulan Pembayaran',
                hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF8A7C6B)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: filters.map((f) {
              final active = f == _viewModel.filter;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: f == filters.last ? 0 : 10),
                  child: KostaraPressable(
                    pressedScale: 0.96,
                    child: GestureDetector(
                      onTap: () => _viewModel.setFilter(f),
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
                          color: active ? profileBrown : const Color(0xFFFFF0D4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          f,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? Colors.white
                                : const Color(0xFF4A3427),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _viewModel.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: profileBrown),
                )
              : _viewModel.errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _viewModel.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB3261E),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: _viewModel.load,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: profileBrown,
                  backgroundColor: const Color(0xFFFFFBF3),
                  onRefresh: _viewModel.load,
                  child: data.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 100),
                            Center(
                              child: Text(
                                'Belum ada riwayat pembayaran',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF8A7C6B),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBF3),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFDEC9A4),
                                  width: 1.1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(17),
                                child: Column(
                                  children: [
                                    for (int i = 0; i < data.length; i++) ...[
                                      if (i > 0)
                                        const Divider(
                                          height: 1,
                                          indent: 16,
                                          endIndent: 16,
                                          color: Color(0xFFF0E2C8),
                                        ),
                                      RiwayatCard(data[i]),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
        ),
      ],
    );
  }
}

class RiwayatCard extends StatelessWidget {
  final RiwayatPembayaran p;
  const RiwayatCard(this.p, {super.key});

  Color _nominalColor() {
    if (p.berhasil) return const Color(0xFF1F8A4C);
    final lower = p.status.trim().toLowerCase();
    if (lower.contains('tolak') ||
        lower.contains('gagal') ||
        lower.contains('terlambat')) {
      return const Color(0xFFC63D2F);
    }
    return const Color(0xFFC06A00);
  }

  String _formatNominalDisplay() {
    if (p.berhasil) return '+${p.nominal}';
    return p.nominal;
  }

  @override
  Widget build(BuildContext context) {
    final nominalColor = _nominalColor();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.bulan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2B1810),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  p.status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF8A7C6B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatNominalDisplay(),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: nominalColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                p.tanggal,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF8A7C6B),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
