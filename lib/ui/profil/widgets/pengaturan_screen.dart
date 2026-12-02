import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_profile_sections.dart';

// ---------- HALAMAN: PENGATURAN PENGHUNI (FOKUS NOTIFIKASI) ----------
class PengaturanScreen extends StatefulWidget {
  final VoidCallback onBack;
  const PengaturanScreen({super.key, required this.onBack});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  final NotificationService _notificationService = NotificationService();
  final KostaraLocaleService _locale = KostaraLocaleService.instance;

  NotificationPreferences _notifPrefs = const NotificationPreferences();
  bool _loading = true;
  bool _osPermissionGranted = true;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _locale.addListener(_onLocaleChanged);
    _muatNotifikasi();
  }

  void _onLocaleChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _locale.removeListener(_onLocaleChanged);
    super.dispose();
  }

  Future<void> _muatNotifikasi() async {
    try {
      final prefs = await _notificationService.getPreferences(
        forceReload: true,
      );
      final izin = await _notificationService.cekIzinNotifikasi();
      final pending = await _notificationService.jumlahNotifikasiTerjadwal();
      if (!mounted) return;
      setState(() {
        _notifPrefs = prefs;
        _osPermissionGranted = izin;
        _pendingCount = pending;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _simpanNotifPrefs(NotificationPreferences next) async {
    setState(() => _notifPrefs = next);
    await _notificationService.updatePreferences(next);
    final izin = await _notificationService.cekIzinNotifikasi();
    final pending = await _notificationService.jumlahNotifikasiTerjadwal();
    if (!mounted) return;
    setState(() {
      _osPermissionGranted = izin;
      _pendingCount = pending;
    });
  }

  Future<void> _mintaIzinOs() async {
    final granted = await _notificationService.mintaIzinNotifikasi();
    if (!mounted) return;
    setState(() => _osPermissionGranted = granted);
  }

  @override
  Widget build(BuildContext context) {
    final tr = _locale.tr;

    return Column(
      children: [
        KostaraProfileHeader(
          title: tr('Pengaturan', 'Settings'),
          onBack: widget.onBack,
        ),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: KostaraProfileColors.brandBrown,
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPermissionBanner(tr),
                      const SizedBox(height: 16),
                      _buildCard(
                        children: [
                          _buildSwitchTile(
                            icon: Icons.notifications_active_outlined,
                            title: tr(
                              'Aktifkan Notifikasi',
                              'Enable Notifications',
                            ),
                            subtitle: _notifPrefs.aktif
                                ? tr(
                                    'Pemberitahuan real-time & pengingat aktif',
                                    'Real-time alerts & reminders active',
                                  )
                                : tr(
                                    'Semua notifikasi lokal dijeda',
                                    'All local notifications paused',
                                  ),
                            value: _notifPrefs.aktif,
                            onChanged: (v) => _simpanNotifPrefs(
                              _notifPrefs.copyWith(aktif: v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          tr('Kategori Pemberitahuan', 'Alert Categories'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: KostaraProfileColors.mutedText,
                          ),
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: _notifPrefs.aktif ? 1.0 : 0.48,
                        duration: KostaraMotion.resolveDuration(
                          context,
                          const Duration(milliseconds: 160),
                        ),
                        child: _buildCard(
                          children: [
                            _buildSwitchTile(
                              icon: Icons.receipt_long_outlined,
                              title: tr(
                                'Pembayaran & Tagihan',
                                'Payments & Billing',
                              ),
                              subtitle: tr(
                                'Pengingat jatuh tempo & status bayar',
                                'Due date reminders & payment status',
                              ),
                              value: _notifPrefs.pembayaran,
                              enabled: _notifPrefs.aktif,
                              onChanged: (v) => _simpanNotifPrefs(
                                _notifPrefs.copyWith(pembayaran: v),
                              ),
                            ),
                            const Divider(
                              height: 1,
                              thickness: 0.8,
                              indent: 16,
                              endIndent: 16,
                              color: KostaraProfileColors.divider,
                            ),
                            _buildSwitchTile(
                              icon: Icons.chat_bubble_outline_rounded,
                              title: tr(
                                'Keluhan & Kerusakan',
                                'Complaints & Issues',
                              ),
                              subtitle: tr(
                                'Pembaruan status keluhan Anda',
                                'Updates on your submitted issues',
                              ),
                              value: _notifPrefs.keluhan,
                              enabled: _notifPrefs.aktif,
                              onChanged: (v) => _simpanNotifPrefs(
                                _notifPrefs.copyWith(keluhan: v),
                              ),
                            ),
                            const Divider(
                              height: 1,
                              thickness: 0.8,
                              indent: 16,
                              endIndent: 16,
                              color: KostaraProfileColors.divider,
                            ),
                            _buildSwitchTile(
                              icon: Icons.handyman_outlined,
                              title: tr(
                                'Maintenance & Info',
                                'Maintenance & Updates',
                              ),
                              subtitle: tr(
                                'Jadwal perawatan & pengumuman kos',
                                'Maintenance schedule & house news',
                              ),
                              value: _notifPrefs.pemeliharaan,
                              enabled: _notifPrefs.aktif,
                              onChanged: (v) => _simpanNotifPrefs(
                                _notifPrefs.copyWith(pemeliharaan: v),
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
    );
  }

  Widget _buildPermissionBanner(String Function(String, String) tr) {
    final ok = _osPermissionGranted;
    final accent = ok ? const Color(0xFF1F7A45) : KostaraProfileColors.danger;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: KostaraProfileColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: KostaraProfileColors.cardBorder,
          width: 0.9,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              ok
                  ? Icons.verified_user_outlined
                  : Icons.notifications_off_outlined,
              size: 18,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ok
                      ? tr('Izin Perangkat: Aktif', 'Device Permission: Active')
                      : tr(
                          'Izin Perangkat: Belum Aktif',
                          'Device Permission: Inactive',
                        ),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  tr(
                    '$_pendingCount pengingat terjadwal di perangkat',
                    '$_pendingCount scheduled reminders on device',
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: KostaraProfileColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          if (!ok)
            TextButton(
              onPressed: _mintaIzinOs,
              style: TextButton.styleFrom(
                foregroundColor: KostaraProfileColors.brandBrown,
              ),
              child: Text(
                tr('Izinkan', 'Allow'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: KostaraProfileColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: KostaraProfileColors.cardBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: KostaraProfileColors.primaryText,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: KostaraProfileColors.primaryText,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: KostaraProfileColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            onChanged: enabled ? onChanged : null,
            activeTrackColor: KostaraProfileColors.brandBrown,
            activeThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}
