import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/auth_service.dart';
import 'package:kostara/routing/app_routes.dart';
import 'package:kostara/ui/core/themes/app_colors.dart';
import 'package:kostara/ui/core/ui/common_widgets.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _sandiBaru = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _memuat = false;
  bool _lihatSandi = false;

  @override
  void dispose() {
    _sandiBaru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_memuat || !_formKey.currentState!.validate()) return;

    setState(() => _memuat = true);
    try {
      await const AuthService().simpanKataSandiBaru(_sandiBaru.text);
      try {
        await const AuthService().logout();
      } catch (_) {}
      if (!mounted) return;
      showSnack(
        context,
        kostaraTr(
          'Kata sandi berhasil diperbarui. Silakan masuk kembali.',
          'Password updated successfully. Please sign in again.',
        ),
      );
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.landing, (route) => false);
    } catch (error) {
      if (!mounted) return;
      showSnack(
        context,
        kostaraTr(
          'Gagal memperbarui kata sandi: $error',
          'Failed to update password: $error',
        ),
      );
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _kembali();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF7D4),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                PageHeader(
                  context.tr('Kata Sandi Baru', 'New Password'),
                  onBack: _kembali,
                ),
                const SizedBox(height: 24),
                SectionCard(
                  children: [
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Buat kata sandi baru untuk akun Anda.',
                              'Create a new password for your account.',
                            ),
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _sandiBaru,
                            obscureText: !_lihatSandi,
                            decoration: fieldDecoration(
                              hint: context.tr(
                                'Kata sandi baru',
                                'New password',
                              ),
                              suffix: IconButton(
                                onPressed: () =>
                                    setState(() => _lihatSandi = !_lihatSandi),
                                icon: Icon(
                                  _lihatSandi
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  size: 18,
                                ),
                              ),
                            ),
                            validator: (value) {
                              if ((value ?? '').length < 6) {
                                return kostaraTr(
                                  'Minimal 6 karakter',
                                  'Minimum 6 characters',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _konfirmasi,
                            obscureText: !_lihatSandi,
                            decoration: fieldDecoration(
                              hint: context.tr(
                                'Konfirmasi kata sandi baru',
                                'Confirm new password',
                              ),
                            ),
                            validator: (value) {
                              if (value != _sandiBaru.text) {
                                return kostaraTr(
                                  'Konfirmasi tidak sama',
                                  'Confirmation does not match',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 42,
                            child: ElevatedButton(
                              onPressed: _memuat ? null : _simpan,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: darkOrange,
                                foregroundColor: Colors.white,
                              ),
                              child: _memuat
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      context.tr(
                                        'Simpan Kata Sandi',
                                        'Save Password',
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _kembali() async {
    try {
      await const AuthService().logout();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.landing, (route) => false);
  }
}
