import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_profile_sections.dart';

/// Membuka bottom sheet pengaturan notifikasi yang terhubung langsung ke
/// `NotificationService` (`SharedPreferences` + izin OS perangkat).
Future<NotificationPreferences?> showKostaraNotificationSettingsSheet({
  required BuildContext context,
  bool isAdmin = false,
}) {
  return showModalBottomSheet<NotificationPreferences>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => _KostaraNotificationSettingsSheet(isAdmin: isAdmin),
  );
}

class _KostaraNotificationSettingsSheet extends StatefulWidget {
  const _KostaraNotificationSettingsSheet({required this.isAdmin});

  final bool isAdmin;

  @override
  State<_KostaraNotificationSettingsSheet> createState() =>
      _KostaraNotificationSettingsSheetState();
}

class _KostaraNotificationSettingsSheetState
    extends State<_KostaraNotificationSettingsSheet> {
  final NotificationService _service = NotificationService();
  final KostaraLocaleService _locale = KostaraLocaleService.instance;

  NotificationPreferences _prefs = const NotificationPreferences();
  bool _loading = true;
  bool _osPermissionGranted = true;
  int _pendingCount = 0;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await _service.getPreferences(forceReload: true);
    final izin = await _service.cekIzinNotifikasi();
    final pending = await _service.jumlahNotifikasiTerjadwal();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _osPermissionGranted = izin;
      _pendingCount = pending;
      _loading = false;
    });
  }

  Future<void> _savePrefs(NotificationPreferences next) async {
    setState(() {
      _prefs = next;
      _statusMessage = null;
    });

    await _service.updatePreferences(next);
    final izin = await _service.cekIzinNotifikasi();
    final pending = await _service.jumlahNotifikasiTerjadwal();
    if (!mounted) return;
    setState(() {
      _osPermissionGranted = izin;
      _pendingCount = pending;
    });
  }

  Future<void> _mintaIzinOs() async {
    final tr = _locale.tr;
    final granted = await _service.mintaIzinNotifikasi();
    if (!mounted) return;
    setState(() {
      _osPermissionGranted = granted;
      _statusIsError = !granted;
      _statusMessage = granted
          ? tr(
              'Izin notifikasi perangkat berhasil diaktifkan.',
              'Device notification permission enabled.',
            )
          : tr(
              'Izin notifikasi masih ditolak. Aktifkan lewat Pengaturan Android.',
              'Notification permission denied. Enable it in system Settings.',
            );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = _locale.tr;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_prefs);
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          color: KostaraProfileColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8C5A5),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(
                              'Pengaturan Notifikasi',
                              'Notification Settings',
                            ),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: KostaraProfileColors.primaryText,
                              letterSpacing: -0.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.isAdmin
                                ? tr(
                                    'Kelola pemberitahuan kos langsung di perangkat Anda',
                                    'Manage boarding house alerts on your device',
                                  )
                                : tr(
                                    'Kelola pengingat tagihan & info kos Anda',
                                    'Manage billing reminders & house updates',
                                  ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: KostaraProfileColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    KostaraPressable(
                      pressedScale: 0.92,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(_prefs),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: KostaraProfileColors.mutedText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: KostaraProfileColors.brandBrown,
                      ),
                    ),
                  )
                else ...[
                  _buildPermissionBanner(),
                  const SizedBox(height: 14),
                  _buildCardContainer(
                    children: [
                      _buildSwitchTile(
                        icon: Icons.notifications_active_outlined,
                        title: tr(
                          'Aktifkan Notifikasi',
                          'Enable Notifications',
                        ),
                        subtitle: _prefs.aktif
                            ? tr(
                                'Notifikasi real-time & pengingat aktif',
                                'Real-time alerts & reminders active',
                              )
                            : tr(
                                'Semua notifikasi lokal dijeda',
                                'All local notifications paused',
                              ),
                        value: _prefs.aktif,
                        onChanged: (v) => _savePrefs(_prefs.copyWith(aktif: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      tr('Kategori Pemberitahuan', 'Alert Categories'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: KostaraProfileColors.mutedText,
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: _prefs.aktif ? 1.0 : 0.48,
                    duration: KostaraMotion.resolveDuration(
                      context,
                      const Duration(milliseconds: 160),
                    ),
                    child: _buildCardContainer(
                      children: [
                        _buildSwitchTile(
                          icon: Icons.receipt_long_outlined,
                          title: tr(
                            'Pembayaran & Tagihan',
                            'Payments & Billing',
                          ),
                          subtitle: widget.isAdmin
                              ? tr(
                                  'Bukti bayar masuk & verifikasi',
                                  'Incoming receipts & verification',
                                )
                              : tr(
                                  'Pengingat jatuh tempo & status bayar',
                                  'Due date reminders & payment status',
                                ),
                          value: _prefs.pembayaran,
                          enabled: _prefs.aktif,
                          onChanged: (v) =>
                              _savePrefs(_prefs.copyWith(pembayaran: v)),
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
                          subtitle: widget.isAdmin
                              ? tr(
                                  'Laporan keluhan baru penghuni',
                                  'New tenant complaint reports',
                                )
                              : tr(
                                  'Pembaruan status keluhan Anda',
                                  'Updates on your submitted issues',
                                ),
                          value: _prefs.keluhan,
                          enabled: _prefs.aktif,
                          onChanged: (v) =>
                              _savePrefs(_prefs.copyWith(keluhan: v)),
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
                          subtitle: widget.isAdmin
                              ? tr(
                                  'Jadwal perawatan kamar terjadwal',
                                  'Scheduled room maintenance alerts',
                                )
                              : tr(
                                  'Jadwal maintenance & pengumuman kos',
                                  'Maintenance schedule & house news',
                                ),
                          value: _prefs.pemeliharaan,
                          enabled: _prefs.aktif,
                          onChanged: (v) =>
                              _savePrefs(_prefs.copyWith(pemeliharaan: v)),
                        ),
                      ],
                    ),
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (_statusIsError
                                    ? KostaraProfileColors.danger
                                    : const Color(0xFF1F7A45))
                                .withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: _statusIsError
                              ? KostaraProfileColors.danger
                              : const Color(0xFF1F7A45),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionBanner() {
    final tr = _locale.tr;
    final ok = _osPermissionGranted;
    final accent = ok ? const Color(0xFF1F7A45) : KostaraProfileColors.danger;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: KostaraProfileColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: KostaraProfileColors.cardBorder,
          width: 0.9,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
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
                    fontSize: 13,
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
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                tr('Izinkan', 'Allow'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCardContainer({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: KostaraProfileColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: KostaraProfileColors.cardBorder,
          width: 0.9,
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
