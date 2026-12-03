import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';

// ---------- BERANDA (kosong, hanya tulisan) ----------
class BerandaScreen extends StatelessWidget {
  const BerandaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        context.tr('Beranda', 'Home'),
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }
}
