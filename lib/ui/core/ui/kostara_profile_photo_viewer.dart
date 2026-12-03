import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

/// Membuka penampil foto profil layar penuh yang mendukung cubit (pinch-to-zoom),
/// geser (pan), dan ketuk 2x (double-tap zoom) untuk akun penghuni maupun admin.
Future<void> showKostaraProfilePhotoZoom({
  required BuildContext context,
  String? imageUrl,
  ImageProvider? imageProvider,
  String? displayName,
  Object? heroTag,
}) {
  final duration = KostaraMotion.resolveDuration(
    context,
    KostaraMotion.pageEnter,
  );
  final cleanUrl = imageUrl?.trim();
  final resolvedProvider =
      imageProvider ??
      (cleanUrl != null && cleanUrl.isNotEmpty ? NetworkImage(cleanUrl) : null);

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: kostaraTr(
      'Tutup pratinjau foto profil',
      'Close profile photo preview',
    ),
    barrierColor: Colors.black.withValues(alpha: 0.90),
    transitionDuration: duration,
    pageBuilder: (_, _, _) => _KostaraProfilePhotoZoomDialog(
      imageProvider: resolvedProvider,
      displayName: displayName,
      heroTag: heroTag,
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

class _KostaraProfilePhotoZoomDialog extends StatefulWidget {
  const _KostaraProfilePhotoZoomDialog({
    required this.imageProvider,
    this.displayName,
    this.heroTag,
  });

  final ImageProvider? imageProvider;
  final String? displayName;
  final Object? heroTag;

  @override
  State<_KostaraProfilePhotoZoomDialog> createState() =>
      _KostaraProfilePhotoZoomDialogState();
}

class _KostaraProfilePhotoZoomDialogState
    extends State<_KostaraProfilePhotoZoomDialog>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformationController =
      TransformationController();
  late final AnimationController _zoomAnimController;
  Animation<Matrix4>? _zoomAnimation;
  Offset? _doubleTapPosition;

  @override
  void initState() {
    super.initState();
    _zoomAnimController = AnimationController(
      vsync: this,
      duration: KostaraMotion.navDuration,
    )..addListener(() {
        final anim = _zoomAnimation;
        if (anim != null) {
          _transformationController.value = anim.value;
        }
      });
  }

  @override
  void dispose() {
    _zoomAnimController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  bool get _isZoomed =>
      _transformationController.value.getMaxScaleOnAxis() > 1.05;

  void _handleDoubleTap() {
    if (widget.imageProvider == null) return;

    final Matrix4 targetMatrix;
    if (_isZoomed) {
      targetMatrix = Matrix4.identity();
    } else {
      const double scale = 2.5;
      final tap = _doubleTapPosition;
      if (tap != null) {
        targetMatrix = Matrix4.identity()
          ..translateByDouble(
            -tap.dx * (scale - 1),
            -tap.dy * (scale - 1),
            0,
            1,
          )
          ..scaleByDouble(scale, scale, 1, 1);
      } else {
        targetMatrix = Matrix4.identity()..scaleByDouble(scale, scale, 1, 1);
      }
    }

    if (KostaraMotion.shouldReduceMotion(context)) {
      _transformationController.value = targetMatrix;
      return;
    }

    _zoomAnimation = Matrix4Tween(
      begin: _transformationController.value,
      end: targetMatrix,
    ).animate(
      CurvedAnimation(
        parent: _zoomAnimController,
        curve: KostaraMotion.standard,
      ),
    );
    _zoomAnimController.forward(from: 0);
  }

  Widget _buildFallbackAvatar({String? message}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            color: const Color(0xFFF3E4D2),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFC07F00),
              width: 3,
            ),
          ),
          child: const Icon(
            Icons.person_rounded,
            size: 92,
            color: Color(0xFFC07F00),
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final fallbackTitle = context.tr('Foto Profil', 'Profile Photo');
    final title =
        (widget.displayName != null && widget.displayName!.trim().isNotEmpty)
        ? widget.displayName!.trim()
        : fallbackTitle;

    Widget content;
    if (widget.imageProvider == null) {
      content = _buildFallbackAvatar(
        message: context.tr('Belum ada foto profil', 'No profile photo yet'),
      );
    } else {
      Widget imageWidget = Image(
        image: widget.imageProvider!,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFFFFB22C),
              strokeWidth: 2.5,
            ),
          );
        },
        errorBuilder: (context, _, _) => _buildFallbackAvatar(
          message: context.tr(
            'Gagal memuat foto profil',
            'Failed to load profile photo',
          ),
        ),
      );

      if (widget.heroTag != null) {
        imageWidget = Hero(
          tag: widget.heroTag!,
          child: imageWidget,
        );
      }

      content = GestureDetector(
        onDoubleTapDown: (details) =>
            _doubleTapPosition = details.localPosition,
        onDoubleTap: _handleDoubleTap,
        child: InteractiveViewer(
          transformationController: _transformationController,
          minScale: 1.0,
          maxScale: 4.0,
          clipBehavior: Clip.none,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: imageWidget,
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ketuk latar gelap untuk menutup pratinjau
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(),
            child: const SizedBox.expand(),
          ),
          // Konten foto utama (tengah)
          Center(child: content),
          // Bar atas: Nama & tombol tutup
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    KostaraPressable(
                      pressedScale: 0.92,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Petunjuk zoom ringan di bagian bawah bila foto tersedia
          if (widget.imageProvider != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.tr(
                          'Cubit atau ketuk 2x untuk memperbesar',
                          'Pinch or double-tap to zoom',
                        ),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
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
