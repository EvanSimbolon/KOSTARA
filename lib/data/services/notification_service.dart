import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Preferensi notifikasi yang tersimpan secara permanen di perangkat.
class NotificationPreferences {
  const NotificationPreferences({
    this.aktif = true,
    this.pembayaran = true,
    this.keluhan = true,
    this.pemeliharaan = true,
  });

  final bool aktif;
  final bool pembayaran;
  final bool keluhan;
  final bool pemeliharaan;

  NotificationPreferences copyWith({
    bool? aktif,
    bool? pembayaran,
    bool? keluhan,
    bool? pemeliharaan,
  }) {
    return NotificationPreferences(
      aktif: aktif ?? this.aktif,
      pembayaran: pembayaran ?? this.pembayaran,
      keluhan: keluhan ?? this.keluhan,
      pemeliharaan: pemeliharaan ?? this.pemeliharaan,
    );
  }

  /// Menentukan apakah satu baris notifikasi layak ditampilkan sesuai preferensi aktif.
  bool shouldDeliver({
    required String judul,
    required String pesan,
    Object? tagihanId,
    Object? jadwalPemeliharaanId,
  }) {
    if (!aktif) return false;

    final combined = '${judul.toLowerCase()} ${pesan.toLowerCase()}';
    final isPemeliharaan =
        jadwalPemeliharaanId != null ||
        combined.contains('maintenance') ||
        combined.contains('pemeliharaan') ||
        combined.contains('perawatan') ||
        combined.contains('pengumuman') ||
        combined.contains('jadwal');
    if (isPemeliharaan) return pemeliharaan;

    final isKeluhan =
        combined.contains('keluhan') ||
        combined.contains('kerusakan') ||
        combined.contains('laporan');
    if (isKeluhan) return keluhan;

    final isPembayaran =
        tagihanId != null ||
        combined.contains('bayar') ||
        combined.contains('pembayaran') ||
        combined.contains('tagihan') ||
        combined.contains('verifikasi') ||
        combined.contains('lunas') ||
        combined.contains('jatuh tempo');
    if (isPembayaran) return pembayaran;

    return true;
  }
}

/// Hasil pengiriman notifikasi uji langsung ke sistem perangkat.
enum TestNotificationResult {
  terkirim,
  nonaktifDiAplikasi,
  izinPerangkatDitolak,
  gagal,
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const String _keyAktif = 'kostara_notif_aktif';
  static const String _keyPembayaran = 'kostara_notif_pembayaran';
  static const String _keyKeluhan = 'kostara_notif_keluhan';
  static const String _keyPemeliharaan = 'kostara_notif_pemeliharaan';

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  NotificationPreferences _prefs = const NotificationPreferences();
  final ValueNotifier<NotificationPreferences> preferencesListenable =
      ValueNotifier<NotificationPreferences>(const NotificationPreferences());
  bool _initialized = false;
  bool _prefsLoaded = false;
  String? _lastUserId;

  NotificationPreferences get currentPreferences => _prefs;

  Future<void> init() async {
    await getPreferences();
    if (_initialized) return;

    // 1. Inisialisasi timezone lokal (WIB)
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_kostara',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(settings: initSettings);
    _initialized = true;

    // 2. Minta izin notifikasi & exact alarm (wajib untuk Android 13+)
    if (_prefs.aktif) {
      await mintaIzinNotifikasi();
    }
  }

  /// Memuat preferensi notifikasi dari penyimpanan lokal (`SharedPreferences`).
  Future<NotificationPreferences> getPreferences({bool forceReload = false}) async {
    if (_prefsLoaded && !forceReload) return _prefs;
    try {
      final sp = await SharedPreferences.getInstance();
      _prefs = NotificationPreferences(
        aktif: sp.getBool(_keyAktif) ?? true,
        pembayaran: sp.getBool(_keyPembayaran) ?? true,
        keluhan: sp.getBool(_keyKeluhan) ?? true,
        pemeliharaan: sp.getBool(_keyPemeliharaan) ?? true,
      );
      _prefsLoaded = true;
      preferencesListenable.value = _prefs;
    } catch (e) {
      debugPrint('NotificationService.getPreferences error: $e');
    }
    return _prefs;
  }

  /// Menyimpan preferensi baru dan langsung menerapkannya ke engine notifikasi.
  Future<NotificationPreferences> updatePreferences(
    NotificationPreferences next,
  ) async {
    _prefs = next;
    _prefsLoaded = true;
    preferencesListenable.value = next;

    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool(_keyAktif, next.aktif);
      await sp.setBool(_keyPembayaran, next.pembayaran);
      await sp.setBool(_keyKeluhan, next.keluhan);
      await sp.setBool(_keyPemeliharaan, next.pemeliharaan);
    } catch (e) {
      debugPrint('NotificationService.updatePreferences save error: $e');
    }

    if (!next.aktif) {
      stopListening();
      try {
        if (_initialized) {
          await _notificationsPlugin.cancelAll();
        }
      } catch (e) {
        debugPrint('NotificationService.cancelAll error: $e');
      }
    } else {
      if (_initialized) {
        await mintaIzinNotifikasi();
      }
      final activeUserId = _resolveActiveUserId();
      if (activeUserId != null) {
        listenToNotifikasi(activeUserId);
      }
    }

    return _prefs;
  }

  String? _resolveActiveUserId() {
    if (_lastUserId != null && _lastUserId!.isNotEmpty) return _lastUserId;
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  /// Memeriksa status izin notifikasi pada sistem operasi perangkat.
  Future<bool> cekIzinNotifikasi() async {
    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin == null) return true;
      return await androidPlugin.areNotificationsEnabled() ?? true;
    } catch (e) {
      debugPrint('NotificationService.cekIzinNotifikasi error: $e');
      return true;
    }
  }

  /// Meminta izin notifikasi & exact alarm pada Android 13+.
  Future<bool> mintaIzinNotifikasi() async {
    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin == null) return true;
      final granted = await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
      if (granted != null) return granted;
      return await cekIzinNotifikasi();
    } catch (e) {
      debugPrint('NotificationService.mintaIzinNotifikasi error: $e');
      return false;
    }
  }

  /// Mengembalikan jumlah notifikasi lokal yang saat ini terjadwal di perangkat.
  Future<int> jumlahNotifikasiTerjadwal() async {
    try {
      if (!_initialized) return 0;
      final pending = await _notificationsPlugin.pendingNotificationRequests();
      return pending.length;
    } catch (e) {
      debugPrint('NotificationService.jumlahNotifikasiTerjadwal error: $e');
      return 0;
    }
  }

  /// Mengirim notifikasi uji langsung ke bilah notifikasi perangkat untuk verifikasi empiris.
  Future<TestNotificationResult> kirimNotifikasiUji({
    bool isAdmin = false,
  }) async {
    await getPreferences();
    if (!_prefs.aktif) {
      return TestNotificationResult.nonaktifDiAplikasi;
    }

    try {
      if (!_initialized) {
        await init();
      }

      var izinAktif = await cekIzinNotifikasi();
      if (!izinAktif) {
        izinAktif = await mintaIzinNotifikasi();
      }
      if (!izinAktif) {
        return TestNotificationResult.izinPerangkatDitolak;
      }

      final id = DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF;
      await _showLocalNotification(
        id: id,
        title: isAdmin
            ? 'Notifikasi KOSTARA Admin Aktif'
            : 'Notifikasi KOSTARA Aktif',
        body: isAdmin
            ? 'Pemberitahuan pembayaran, keluhan, dan jadwal perawatan siap diterima.'
            : 'Pengingat tagihan, keluhan, dan jadwal maintenance siap diterima.',
      );
      return TestNotificationResult.terkirim;
    } catch (e) {
      debugPrint('NotificationService.kirimNotifikasiUji error: $e');
      return TestNotificationResult.gagal;
    }
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  // Mendengarkan data notifikasi dari Supabase
  void listenToNotifikasi(String userId) {
    _lastUserId = userId;
    unawaited(_startListening(userId));
  }

  Future<void> _startListening(String userId) async {
    final prefs = await getPreferences();
    _subscription?.cancel();
    if (!prefs.aktif) return;

    _subscription = Supabase.instance.client
        .from('notifikasi')
        .stream(primaryKey: ['id'])
        .eq('penerima_id', userId)
        .listen(
          (data) async {
            final current = await getPreferences();
            if (!current.aktif) {
              if (_initialized) {
                await _notificationsPlugin.cancelAll();
              }
              return;
            }

            // Simpan daftar ID notifikasi yang masih aktif ('menunggu') dan sesuai preferensi
            final activeNotifIds = <int>{};

            for (final item in data) {
              final int notifId = item['id'].hashCode & 0x7FFFFFFF;
              final judul =
                  item['judul']?.toString() ?? 'Pengingat KOSTARA';
              final pesan = item['pesan']?.toString() ?? '';

              if (item['status'] == 'menunggu') {
                final allowed = current.shouldDeliver(
                  judul: judul,
                  pesan: pesan,
                  tagihanId: item['tagihan_id'],
                  jadwalPemeliharaanId: item['jadwal_pemeliharaan_id'],
                );

                if (!allowed) {
                  if (_initialized) {
                    await _notificationsPlugin.cancel(id: notifId);
                  }
                  continue;
                }

                activeNotifIds.add(notifId);

                final String? jadwalStr =
                    item['dijadwalkan_pada']?.toString();
                final DateTime waktuJadwal =
                    (jadwalStr != null
                        ? DateTime.tryParse(jadwalStr)?.toLocal()
                        : null) ??
                    DateTime.now();

                if (waktuJadwal.isAfter(DateTime.now())) {
                  // Belum waktunya -> Jadwalkan alarm lokal H-1
                  await _scheduleLocalNotification(
                    id: notifId,
                    title: judul,
                    body: pesan,
                    scheduledDate: waktuJadwal,
                  );
                } else {
                  // Sudah masuk waktu H-1 -> Tampilkan langsung & ubah status ke 'terkirim'
                  await _showLocalNotification(
                    id: notifId,
                    title: judul,
                    body: pesan,
                  );

                  try {
                    await Supabase.instance.client
                        .from('notifikasi')
                        .update({
                          'status': 'terkirim',
                          'dikirim_pada': DateTime.now()
                              .toUtc()
                              .toIso8601String(),
                        })
                        .eq('id', item['id']);
                  } catch (e) {
                    debugPrint('NotificationService update status error: $e');
                  }
                }
              } else if (item['status'] == 'gagal') {
                if (_initialized) {
                  await _notificationsPlugin.cancel(id: notifId);
                }
              }
            }

            // Batalkan alarm lokal di HP jika baris 'menunggu' sudah dihapus karena tagihan lunas
            if (_initialized) {
              final pendingRequests = await _notificationsPlugin
                  .pendingNotificationRequests();
              for (final req in pendingRequests) {
                if (!activeNotifIds.contains(req.id)) {
                  await _notificationsPlugin.cancel(id: req.id);
                }
              }
            }
          },
          onError: (error) {
            debugPrint('NotificationService.listenToNotifikasi: $error');
          },
        );
  }

  // Menjadwalkan notifikasi untuk muncul tepat di waktu H-1
  Future<void> _scheduleLocalNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'kostara_reminder_channel',
      'Notifikasi KOSTARA',
      channelDescription: 'Notifikasi pengingat jatuh tempo dan info KOSTARA',
      icon: '@drawable/ic_stat_kostara',
      color: Color(0xFF854836),
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: androidDetails);
    final tzScheduled = tz.TZDateTime.from(scheduledDate, tz.local);

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzScheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Menampilkan notifikasi langsung saat itu juga
  Future<void> _showLocalNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'kostara_reminder_channel',
      'Notifikasi KOSTARA',
      channelDescription: 'Notifikasi pengingat jatuh tempo dan info KOSTARA',
      icon: '@drawable/ic_stat_kostara',
      color: Color(0xFF854836),
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: androidDetails);
    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
