import 'dart:io';
import 'package:flutter/material.dart';
import 'package:kostara/config/app_locale.dart';
import 'package:kostara/ui/core/themes/app_colors.dart';

// ---------- KOMPONEN BERSAMA ----------
class PageHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Color color;
  const PageHeader(this.title,
      {super.key, required this.onBack, this.color = Colors.black});

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.arrow_back_ios_new, size: 20, color: color),
            ),
          ),
          const SizedBox(width: 6),
          Text(title,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final List<Widget> children;
  const SectionCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderCream),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class UploadBox extends StatelessWidget {
  final File? file;
  final bool highlighted;
  final double height;
  final VoidCallback onTap;

  const UploadBox({
    super.key,
    required this.file,
    required this.highlighted,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final uploadTitle = context.tr(
      'Pilih Foto Bukti Pembayaran',
      'Choose Payment Proof Photo',
    );
    final uploadSubtitle = context.tr(
      'atau unggah dari galeri',
      'or upload from gallery',
    );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: uploadGray,
          borderRadius: BorderRadius.circular(10),
          border: highlighted ? Border.all(color: selectedBlue, width: 3) : null,
        ),
        child: file != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(file!, fit: BoxFit.cover),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.camera_alt, size: 36),
                  const SizedBox(height: 8),
                  Text(
                    uploadTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(uploadSubtitle, style: const TextStyle(fontSize: 11)),
                ],
              ),
      ),
    );
  }
}

class ActionButtons extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onSubmit;
  final String? submitLabel;
  const ActionButtons({
    super.key,
    required this.onCancel,
    required this.onSubmit,
    this.submitLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cancelText = context.tr('Batal', 'Cancel');
    final defaultSubmit = context.tr('Kirim', 'Submit');
    final resolvedSubmitLabel = submitLabel ?? defaultSubmit;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: onCancel,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: orange,
                side: const BorderSide(color: borderCream),
                minimumSize: const Size.fromHeight(40),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                cancelText,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: onSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: darkOrange,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(40),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                resolvedSubmitLabel,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LogoutButton extends StatelessWidget {
  final VoidCallback onPressed;

  const LogoutButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 42,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: redLogout,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.white),
        label: Text(
          context.tr('Keluar', 'Sign Out'),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

InputDecoration fieldDecoration({String? hint, Widget? suffix}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 11),
      suffixIcon: suffix,
      filled: true,
      fillColor: fieldCream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borderCream),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borderCream),
      ),
    );

const labelStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);

void showSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}
