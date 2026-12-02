import 'dart:async';

import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/data/repositories/auth_repository.dart';
import 'package:belajar_dart/data/services/notification_service.dart';
import 'package:belajar_dart/data/services/supabase_service.dart';
import 'package:belajar_dart/routing/app_routes.dart';
import 'package:belajar_dart/ui/core/themes/app_theme.dart';

import 'login_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  @override
  void initState() {
    super.initState();
    _cekSesi();
  }

  Future<void> _cekSesi() async {
    if (!SupabaseService.isAvailable || !SupabaseService.isAuthenticated) {
      return;
    }

    try {
      final role = await const AuthRepository().currentRole();
      if (!mounted || role == null) return;

      final userId = SupabaseService.currentUser?.id;
      if (userId != null) {
        unawaited(_mulaiNotifikasi(userId));
      }

      Navigator.of(context).pushNamedAndRemoveUntil(
        role == 'pemilik' ? AppRoutes.adminDashboard : AppRoutes.dashboard,
        (route) => false,
      );
    } catch (_) {
      // Biarkan pengguna tetap di halaman masuk jika sesi tidak valid.
    }
  }

  Future<void> _mulaiNotifikasi(String userId) async {
    try {
      await NotificationService().init();
      NotificationService().listenToNotifikasi(userId);
    } catch (_) {
      // Notifikasi opsional; jangan ganggu alur masuk.
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: KostaraLocaleService.instance,
      builder: (context, _) {
        final tr = KostaraLocaleService.instance.tr;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40.0,
                  vertical: 24.0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    Image.asset(
                      'assets/logo_kostara.png',
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr(
                        'Selamat datang di KOSTARA',
                        'Welcome to KOSTARA',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr('Masuk Sebagai', 'Sign in as'),
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const LoginScreen(isAdmin: false),
                            ),
                          );
                        },
                        child: Text(
                          tr('Penghuni Kos', 'Tenant'),
                          style: const TextStyle(
                            color: AppTheme.primaryDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const LoginScreen(isAdmin: true),
                            ),
                          );
                        },
                        child: const Text(
                          'Admin',
                          style: TextStyle(
                            color: AppTheme.primaryDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
