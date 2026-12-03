import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

/// Nada semantik dialog konfirmasi KOSTARA.
enum KostaraDialogTone {
  destructive,
  warning,
  primary,
}

/// Dialog konfirmasi terpusat KOSTARA:
/// - Kontras teks memenuhi WCAG AA (tombol Batal `#2B1810` di atas `#FFF0D4`,
///   tombol destruktif putih di atas `#C63D2F`, tombol utama putih di atas `#854836`).
/// - Area sentuh thumb-friendly minimal 48dp penuh dengan jarak aman 10dp.
/// - Otomatis bertumpuk vertikal (*stacked*) saat font sistem diperbesar atau label panjang.
Future<bool?> showKostaraConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  KostaraDialogTone tone = KostaraDialogTone.destructive,
  IconData? icon,
  bool barrierDismissible = true,
}) {
  final duration = KostaraMotion.resolveDuration(
    context,
    KostaraMotion.navDuration,
  );
  final barrierLabelText = cancelLabel ?? kostaraTr('Batal', 'Cancel');

  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabelText,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: duration,
    pageBuilder: (dialogContext, _, _) => _KostaraConfirmDialogView(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      tone: tone,
      icon: icon,
    ),
    transitionBuilder: (dialogContext, animation, _, child) {
      if (KostaraMotion.shouldReduceMotion(dialogContext)) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: KostaraMotion.standard,
        reverseCurve: KostaraMotion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _KostaraConfirmDialogView extends StatelessWidget {
  const _KostaraConfirmDialogView({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.tone,
    this.icon,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String? cancelLabel;
  final KostaraDialogTone tone;
  final IconData? icon;

  Color get _accentColor {
    return switch (tone) {
      KostaraDialogTone.destructive => const Color(0xFFC63D2F),
      KostaraDialogTone.warning => const Color(0xFFDF871F),
      KostaraDialogTone.primary => const Color(0xFF854836),
    };
  }

  Color get _confirmButtonColor {
    return switch (tone) {
      KostaraDialogTone.destructive => const Color(0xFFC63D2F),
      KostaraDialogTone.warning => const Color(0xFF854836),
      KostaraDialogTone.primary => const Color(0xFF854836),
    };
  }

  IconData get _resolvedIcon {
    if (icon != null) return icon!;
    return switch (tone) {
      KostaraDialogTone.destructive => Icons.delete_outline_rounded,
      KostaraDialogTone.warning => Icons.warning_amber_rounded,
      KostaraDialogTone.primary => Icons.help_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final defaultCancelLabel = context.tr('Batal', 'Cancel');
    final resolvedCancelLabel = cancelLabel ?? defaultCancelLabel;
    final scaledFontSize = MediaQuery.textScalerOf(context).scale(14);
    final shouldStack =
        scaledFontSize > 17.5 ||
        confirmLabel.length > 14 ||
        resolvedCancelLabel.length > 14;

    final cancelButton = KostaraPressable(
      pressedScale: 0.97,
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            backgroundColor: const Color(0xFFFFF0D4),
            foregroundColor: const Color(0xFF2B1810),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            resolvedCancelLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2B1810),
            ),
          ),
        ),
      ),
    );

    final confirmButton = KostaraPressable(
      pressedScale: 0.97,
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: _confirmButtonColor,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            confirmLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Material(
            color: const Color(0xFFFFFDF9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(
                color: Color(0xFFEDE1CC),
                width: 1,
              ),
            ),
            elevation: 14,
            shadowColor: Colors.black.withValues(alpha: 0.16),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _accentColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _resolvedIcon,
                      size: 24,
                      color: _accentColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2B1810),
                      letterSpacing: -0.2,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF5D4D42),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (shouldStack)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        confirmButton,
                        const SizedBox(height: 10),
                        cancelButton,
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(child: cancelButton),
                        const SizedBox(width: 10),
                        Expanded(child: confirmButton),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
