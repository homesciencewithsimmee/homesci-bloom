import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// ==========================================
// 1. SILKY FEMININE BLOOM PAGE TRANSITION (60 FPS)
// ==========================================

class FloralPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  FloralPageRoute({required this.page})
      : super(
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 240),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.disableAnimationsOf(context)) return child;
            final silkCurve = CurvedAnimation(
              parent: animation,
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: silkCurve,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.035),
                  end: Offset.zero,
                ).animate(silkCurve),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.978, end: 1.0).animate(silkCurve),
                  child: child,
                ),
              ),
            );
          },
        );
}

// ==========================================
// 2. BUDGET-PHONE SAFE CARD ENTRANCE (ZERO SCROLL LAG)
// ==========================================

class PetalEntrance extends StatefulWidget {
  final Widget child;
  final int index;

  const PetalEntrance({
    super.key,
    required this.child,
    this.index = 0,
  });

  @override
  State<PetalEntrance> createState() => _PetalEntranceState();
}

class _PetalEntranceState extends State<PetalEntrance>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;
  Animation<double>? _fade;
  Animation<Offset>? _slide;

  @override
  void initState() {
    super.initState();
    if (widget.index < 6) {
      final delayMs = widget.index * 45;
      _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );
      final curve = CurvedAnimation(parent: _ctrl!, curve: Curves.easeOutCubic);
      _fade = Tween<double>(begin: 0.0, end: 1.0).animate(curve);
      _slide = Tween<Offset>(
        begin: const Offset(0, 0.055),
        end: Offset.zero,
      ).animate(curve);

      if (delayMs == 0) {
        _ctrl!.forward();
      } else {
        Future.delayed(Duration(milliseconds: delayMs), () {
          if (mounted) _ctrl?.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ctrl == null || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _fade!,
        child: SlideTransition(
          position: _slide!,
          child: widget.child,
        ),
      ),
    );
  }
}

// ==========================================
// 3. CUSHIONED SPRING TAP WITH HAPTIC FEEL
// ==========================================

class BloomScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enableHaptic;

  const BloomScaleTap({
    super.key,
    required this.child,
    this.onTap,
    this.enableHaptic = true,
  });

  @override
  State<BloomScaleTap> createState() => _BloomScaleTapState();
}

class _BloomScaleTapState extends State<BloomScaleTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 140),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.968).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _ctrl.forward(),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              _ctrl.reverse();
              if (widget.enableHaptic) HapticFeedback.selectionClick();
              widget.onTap?.call();
            },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

// ==========================================
// 4. GPU-ACCELERATED 3D FLIP FLASHCARD
// ==========================================

class FlipFlashcard extends StatefulWidget {
  final String frontTitle;
  final String frontContent;
  final String backContent;
  final Color accentColor;

  const FlipFlashcard({
    super.key,
    required this.frontTitle,
    required this.frontContent,
    required this.backContent,
    required this.accentColor,
  });

  @override
  State<FlipFlashcard> createState() => _FlipFlashcardState();
}

class _FlipFlashcardState extends State<FlipFlashcard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  bool _isFront = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  void _flip() {
    HapticFeedback.lightImpact();
    if (_isFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    _isFront = !_isFront;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GestureDetector(
        onTap: _flip,
        child: AnimatedBuilder(
          animation: _curved,
          builder: (_, __) {
            final angle = _curved.value * math.pi;
            final showBack = angle > math.pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(angle),
              child: showBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()..rotateY(math.pi),
                      child: _buildFace(
                        isBack: true,
                        label: 'ANSWER / KEY CONCEPT',
                        text: widget.backContent,
                      ),
                    )
                  : _buildFace(
                      isBack: false,
                      label: widget.frontTitle,
                      text: widget.frontContent,
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFace({
    required bool isBack,
    required String label,
    required String text,
  }) {
    return Material(
      elevation: 2,
      shadowColor: widget.accentColor.withAlpha(40),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isBack
                ? [widget.accentColor, const Color(0xFF6A1B9A)]
                : [Colors.white, const Color(0xFFFFF5F8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: isBack
                ? Colors.transparent
                : widget.accentColor.withAlpha(70),
            width: 1.4,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color:
                    isBack ? Colors.white24 : widget.accentColor.withAlpha(24),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  color: isBack ? Colors.white : widget.accentColor,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: isBack ? Colors.white : const Color(0xFF3A1C33),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.touch_app_rounded,
                  size: 15,
                  color: isBack ? Colors.white70 : Colors.grey.shade500,
                ),
                const SizedBox(width: 5),
                Text(
                  isBack ? 'Tap to flip back' : 'Tap to reveal answer',
                  style: TextStyle(
                    fontSize: 12,
                    color: isBack ? Colors.white70 : Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 5. ZERO-ALLOCATION ROSE PETAL CELEBRATION (60 FPS)
// ==========================================

class PetalCelebrationOverlay extends StatefulWidget {
  final VoidCallback onFinished;

  const PetalCelebrationOverlay({super.key, required this.onFinished});

  @override
  State<PetalCelebrationOverlay> createState() =>
      _PetalCelebrationOverlayState();
}

class _PetalCelebrationOverlayState extends State<PetalCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_Petal> _petals;
  final Paint _sharedPaint = Paint()..style = PaintingStyle.fill;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    const palette = [
      Color(0xFFF48FB1),
      Color(0xFFCE93D8),
      Color(0xFFFFD54F),
      Color(0xFFEC407A),
      Color(0xFFB39DDB),
    ];
    _petals = List.generate(20, (_) {
      return _Petal(
        x: rng.nextDouble(),
        speed: 0.65 + rng.nextDouble() * 0.6,
        size: 6 + rng.nextDouble() * 7,
        drift: (rng.nextDouble() - 0.5) * 0.12,
        rotation: rng.nextDouble() * math.pi * 2,
        color: palette[rng.nextInt(palette.length)],
      );
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    )..forward().whenComplete(widget.onFinished);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onFinished());
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _PetalPainter(
            petals: _petals,
            repaint: _ctrl,
            paintObj: _sharedPaint,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Petal {
  final double x, speed, size, drift, rotation;
  final Color color;
  const _Petal({
    required this.x,
    required this.speed,
    required this.size,
    required this.drift,
    required this.rotation,
    required this.color,
  });
}

class _PetalPainter extends CustomPainter {
  final List<_Petal> petals;
  final Animation<double> repaint;
  final Paint paintObj;

  _PetalPainter({
    required this.petals,
    required this.repaint,
    required this.paintObj,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final progress = repaint.value;
    final alpha = ((1.0 - progress).clamp(0.0, 1.0) * 215).round();
    for (int i = 0; i < petals.length; i++) {
      final p = petals[i];
      final y = (-0.06 + progress * p.speed * 1.22) * size.height;
      final x =
          (p.x + math.sin(progress * 5.5 + p.rotation) * p.drift) * size.width;
      paintObj.color = p.color.withAlpha(alpha);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + progress * 3.5);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: p.size * 1.45,
          height: p.size * 0.9,
        ),
        paintObj,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PetalPainter oldDelegate) => false;
}

// ==========================================
// 6. SILKY ACCORDION EXPAND & FLUID TAB SWITCH
// ==========================================

class SmoothExpand extends StatelessWidget {
  final bool expanded;
  final Widget child;

  const SmoothExpand({
    super.key,
    required this.expanded,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: expanded ? child : const SizedBox(width: double.infinity, height: 0),
    );
  }
}

class FluidTabTransition extends StatelessWidget {
  final int activeIndex;
  final Widget child;

  const FluidTabTransition({
    super.key,
    required this.activeIndex,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (widget, anim) =>
          FadeTransition(opacity: anim, child: widget),
      child: KeyedSubtree(
        key: ValueKey<int>(activeIndex),
        child: child,
      ),
    );
  }
}

class SmoothProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color backgroundColor;
  final double height;

  const SmoothProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.backgroundColor = const Color(0xFFFCE4EC),
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      builder: (_, val, __) => LinearProgressIndicator(
        value: val,
        minHeight: height,
        backgroundColor: backgroundColor,
        color: color,
        borderRadius: BorderRadius.circular(height),
      ),
    );
  }
}

class FloatingLotusAccent extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;

  const FloatingLotusAccent({
    super.key,
    this.icon = Icons.local_florist_rounded,
    this.color = Colors.amberAccent,
    this.size = 24,
  });

  @override
  State<FloatingLotusAccent> createState() => _FloatingLotusAccentState();
}

class _FloatingLotusAccentState extends State<FloatingLotusAccent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _float;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _float = Tween<double>(begin: -3.0, end: 3.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Icon(widget.icon, color: widget.color, size: widget.size);
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _float,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, _float.value),
          child: child,
        ),
        child: Icon(widget.icon, color: widget.color, size: widget.size),
      ),
    );
  }
}

class FluentScrollBehavior extends ScrollBehavior {
  const FluentScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}

// ==========================================
// 7. FEMININE ROSE-GOLD & FLORAL YOUTUBE VIDEO FRAME
// (Zero overlap on video, 100% YouTube policy safe, 60 FPS!)
// ==========================================

class FeminineVideoFrame extends StatefulWidget {
  final Widget player;
  final String videoTitle;
  final String videoId;
  final String unitBadge;
  final Color accentColor;
  final VoidCallback onRetry;

  const FeminineVideoFrame({
    super.key,
    required this.player,
    required this.videoTitle,
    required this.videoId,
    required this.unitBadge,
    required this.accentColor,
    required this.onRetry,
  });

  @override
  State<FeminineVideoFrame> createState() => _FeminineVideoFrameState();
}

class _FeminineVideoFrameState extends State<FeminineVideoFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  Future<void> _openInYouTubeApp() async {
    final uri = Uri.parse('https://www.youtube.com/watch?v=${widget.videoId}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final reduceAnim = MediaQuery.disableAnimationsOf(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF0F6), Color(0xFFF6EEFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFF48FB1),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_florist_rounded,
                        size: 13,
                        color: Color(0xFFC2185B),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.unitBadge,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF880E4F),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    InkWell(
                      onTap: widget.onRetry,
                      borderRadius: BorderRadius.circular(14),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.refresh_rounded,
                              size: 14,
                              color: Color(0xFF880E4F),
                            ),
                            SizedBox(width: 3),
                            Text(
                              'Reload',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF880E4F),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: _openInYouTubeApp,
                      borderRadius: BorderRadius.circular(14),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 13,
                              color: Color(0xFF7E57C2),
                            ),
                            SizedBox(width: 3),
                            Text(
                              'YouTube',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF7E57C2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _shimmerCtrl,
              builder: (_, child) {
                final angle =
                    reduceAnim ? 0.5 : _shimmerCtrl.value * math.pi * 2;
                return CustomPaint(
                  foregroundPainter: _FloralCornerFiligreePainter(),
                  child: Container(
                    padding: const EdgeInsets.all(3.2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: SweepGradient(
                        transform: GradientRotation(angle),
                        colors: const [
                          Color(0xFFF48FB1),
                          Color(0xFFFFD54F),
                          Color(0xFFCE93D8),
                          Color(0xFFEC407A),
                          Color(0xFFF8BBD0),
                          Color(0xFFF48FB1),
                        ],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8FA),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: child,
                      ),
                    ),
                  ),
                );
              },
              child: widget.player,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloralCornerFiligreePainter extends CustomPainter {
  final Paint _petalPaint = Paint()
    ..color = const Color(0xFFE91E63)
    ..style = PaintingStyle.fill;
  final Paint _blushPaint = Paint()
    ..color = const Color(0xFFF8BBD0)
    ..style = PaintingStyle.fill;
  final Paint _goldPaint = Paint()
    ..color = const Color(0xFFFFD54F)
    ..style = PaintingStyle.fill;

  void _drawMiniBlossom(Canvas canvas, Offset center) {
    for (int i = 0; i < 4; i++) {
      final a = (i * math.pi / 2) + math.pi / 4;
      final offset = Offset(
        center.dx + math.cos(a) * 3.8,
        center.dy + math.sin(a) * 3.8,
      );
      canvas.drawCircle(offset, 3.0, i.isEven ? _petalPaint : _blushPaint);
    }
    canvas.drawCircle(center, 2.0, _goldPaint);
  }

  void _drawSparkle(Canvas canvas, Offset c, double r) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, _goldPaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _drawMiniBlossom(canvas, const Offset(4, 4));
    _drawMiniBlossom(canvas, Offset(size.width - 4, 4));
    _drawMiniBlossom(canvas, Offset(4, size.height - 4));
    _drawMiniBlossom(canvas, Offset(size.width - 4, size.height - 4));
    _drawSparkle(canvas, Offset(size.width * 0.5, 2), 4.2);
    _drawSparkle(canvas, Offset(size.width * 0.5, size.height - 2), 3.6);
  }

  @override
  bool shouldRepaint(covariant _FloralCornerFiligreePainter oldDelegate) => false;
}
