import 'package:flutter/material.dart';

/// Token motion dan komponen mikro-interaksi KOSTARA.
///
/// Bobot desain: Primary Jakub Krehel (polish produksi halus tanpa bounce)
/// · Secondary Emil Kowalski (kecepatan < 300ms, tactile press, interruptible).
/// Seluruh animasi menghormati `MediaQuery.disableAnimationsOf(context)`.
class KostaraMotion {
  KostaraMotion._();

  /// Kurva deselerasi halus bergaya native iOS/produksi (tanpa overshoot).
  static const Curve standard = Cubic(0.32, 0.72, 0, 1);

  /// Kurva cepat & responsif untuk umpan balik tekan taktil.
  static const Curve press = Cubic(0.22, 1, 0.36, 1);

  /// Kurva keluar yang lebih ringkas agar tidak bersaing dengan konten baru.
  static const Curve exit = Cubic(0.4, 0, 1, 1);

  /// Durasi kontekstual sesuai ukuran elemen (< 300ms).
  static const Duration pressDuration = Duration(milliseconds: 120);
  static const Duration navDuration = Duration(milliseconds: 220);
  static const Duration pageEnter = Duration(milliseconds: 260);
  static const Duration pageExit = Duration(milliseconds: 180);

  /// Memeriksa preferensi aksesibilitas reduced-motion dari sistem.
  static bool shouldReduceMotion(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  /// Mengembalikan `Duration.zero` saat reduced-motion aktif.
  static Duration resolveDuration(BuildContext context, Duration normal) {
    return shouldReduceMotion(context) ? Duration.zero : normal;
  }
}

/// Transisi halaman global berbasis GPU (`Transform` + `Opacity`) dengan
/// enter dan exit asimetris serta kepatuhan penuh terhadap reduced-motion.
class KostaraPageTransitionsBuilder extends PageTransitionsBuilder {
  const KostaraPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst || KostaraMotion.shouldReduceMotion(context)) {
      return child;
    }

    final isReversing = animation.status == AnimationStatus.reverse;

    final enterOpacity = animation.drive(
      Tween<double>(begin: 0.0, end: 1.0).chain(
        CurveTween(curve: KostaraMotion.standard),
      ),
    );

    final enterSlide = animation.drive(
      Tween<Offset>(
        begin: Offset(isReversing ? 0.015 : 0.03, 0),
        end: Offset.zero,
      ).chain(
        CurveTween(curve: KostaraMotion.standard),
      ),
    );

    final exitSlide = secondaryAnimation.drive(
      Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.015, 0),
      ).chain(
        CurveTween(curve: KostaraMotion.standard),
      ),
    );

    final exitFade = secondaryAnimation.drive(
      Tween<double>(
        begin: 1.0,
        end: 0.94,
      ).chain(
        CurveTween(curve: KostaraMotion.standard),
      ),
    );

    return SlideTransition(
      position: exitSlide,
      child: FadeTransition(
        opacity: exitFade,
        child: SlideTransition(
          position: enterSlide,
          child: FadeTransition(
            opacity: enterOpacity,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Pembungkus umpan balik tekan taktil (`scale(0.97)`) yang interruptible dan
/// tidak mengganggu gesture `InkWell`, `ElevatedButton`, maupun scroll.
class KostaraPressable extends StatefulWidget {
  const KostaraPressable({
    super.key,
    required this.child,
    this.pressedScale = 0.97,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<KostaraPressable> createState() => _KostaraPressableState();
}

class _KostaraPressableState extends State<KostaraPressable> {
  static const double _dragCancelDistance = 10.0;

  bool _isPressed = false;
  Offset? _pointerDownPosition;

  void _handlePointerDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    _pointerDownPosition = event.position;
    if (!_isPressed) {
      setState(() => _isPressed = true);
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (!_isPressed || _pointerDownPosition == null) return;
    if ((event.position - _pointerDownPosition!).distance >
        _dragCancelDistance) {
      _release();
    }
  }

  void _release() {
    _pointerDownPosition = null;
    if (_isPressed && mounted) {
      setState(() => _isPressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = KostaraMotion.shouldReduceMotion(context);
    final duration = KostaraMotion.resolveDuration(
      context,
      KostaraMotion.pressDuration,
    );
    final targetScale =
        (!widget.enabled || reduceMotion || !_isPressed)
            ? 1.0
            : widget.pressedScale;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedScale(
        scale: targetScale,
        duration: duration,
        curve: KostaraMotion.press,
        child: widget.child,
      ),
    );
  }
}
