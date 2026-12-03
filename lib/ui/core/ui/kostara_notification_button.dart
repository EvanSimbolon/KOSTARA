import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

/// Tombol lonceng notifikasi bundar bersih (tanpa outline) dengan badge angka
/// merah mengilap untuk Dashboard Penghuni dan Pemilik (Admin).
class KostaraNotificationButton extends StatelessWidget {
  const KostaraNotificationButton({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = count > 9 ? '9+' : '$count';

    return KostaraPressable(
      pressedScale: 0.94,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                splashColor: const Color(0xFFDF871F).withValues(alpha: 0.14),
                highlightColor: const Color(0xFFFFF0D4).withValues(alpha: 0.5),
                child: Center(
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: const Color(0xFF3F3836),
                    size: 24,
                    semanticLabel: context.tr('Notifikasi', 'Notifications'),
                  ),
                ),
              ),
            ),
          ),
          if (count > 0)
            Positioned(
              right: -3,
              top: -3,
              child: IgnorePointer(
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 21,
                    minHeight: 21,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF5271), Color(0xFFE5193B)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE5193B).withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
