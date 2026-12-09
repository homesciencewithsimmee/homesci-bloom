import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ==========================================
// 1. FEMININE SILK-BLOOM APP OPENING SPLASH ANIMATION
// ==========================================

class FeminineSplashScreen extends StatefulWidget {
  final Widget child;
  const FeminineSplashScreen({super.key, required this.child});

  @override
  State<FeminineSplashScreen> createState() => _FeminineSplashScreenState();
}

class _FeminineSplashScreenState extends State<FeminineSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _haloCtrl;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _textSlide;
  bool _showApp = false;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();

    _haloCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    final silk = CurvedAnimation(
      parent: _entryCtrl,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );
    _logoScale = Tween<double>(begin: 0.68, end: 1.0).animate(silk);
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(silk);
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    Future.delayed(const Duration(milliseconds: 2100), () {
      if (mounted) setState(() => _showApp = true);
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _haloCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 480),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: _showApp
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : Scaffold(
              key: const ValueKey('splash'),
              body: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFFFEEF5),
                      Color(0xFFF6EBFA),
                      Color(0xFFFFF7FA),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Blooming Logo with Rotating Rose-Gold Silk Halo
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _haloCtrl,
                            builder: (_, child) => Container(
                              width: 142,
                              height: 142,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(
                                  transform: GradientRotation(
                                    _haloCtrl.value * math.pi * 2,
                                  ),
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
                              child: child,
                            ),
                            child: ClipOval(
                              child: Container(
                                color: const Color(0xFFFFF7FA),
                                child: Image.asset(
                                  'assets/app_logo.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.local_florist_rounded,
                                    size: 70,
                                    color: Color(0xFFC2185B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeTransition(
                      opacity: _logoFade,
                      child: SlideTransition(
                        position: _textSlide,
                        child: Column(
                          children: [
                            const Text(
                              'Home Science with Simmee',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF7B1147),
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFF48FB1),
                                ),
                              ),
                              child: const Text(
                                '🌸 UGC NET • Home Science Studio ✨',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF880E4F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ==========================================
// 2. SILKY FEMININE BLOOM PAGE TRANSITION (60 FPS)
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
                  scale:
                      Tween<double>(begin: 0.978, end: 1.0).animate(silkCurve),
                  child: child,
                ),
              ),
            );
          },
        );
}

// ==========================================
// 3. BUDGET-PHONE SAFE CARD ENTRANCE
// ==========================================

class PetalEntrance extends StatefulWidget {
  final Widget child;
  final int index;

  const PetalEntrance({super.key, required this.child, this.index = 0});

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
        child: SlideTransition(position: _slide!, child: widget.child),
      ),
    );
  }
}

// ==========================================
// 4. CUSHIONED SPRING TAP WITH HAPTIC FEEL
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
// 5. ZERO-ALLOCATION ROSE PETAL CELEBRATION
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
// 6. SILKY ACCORDION, TAB SWITCH, PROGRESS & FLOATING LOTUS
// ==========================================

class SmoothExpand extends StatelessWidget {
  final bool expanded;
  final Widget child;
  const SmoothExpand({super.key, required this.expanded, required this.child});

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
      child: KeyedSubtree(key: ValueKey<int>(activeIndex), child: child),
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
// 7. FIXED COMPLETE 4-SIDED ROSE-GOLD VIDEO FRAME
// (Zero blank video, NO YouTube link shortcut, full 16:9 ad space!)
// ==========================================

class FeminineVideoFrame extends StatefulWidget {
  final Widget player;
  final String unitBadge;
  final Color accentColor;
  final VoidCallback? onRetry;

  const FeminineVideoFrame({
    super.key,
    required this.player,
    required this.unitBadge,
    required this.accentColor,
    this.onRetry,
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

  @override
  Widget build(BuildContext context) {
    final reduceAnim = MediaQuery.disableAnimationsOf(context);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF0F6), Color(0xFFF6EEFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Dainty Floral Ribbon Header (NO YouTube link shortcut!)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF48FB1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🌸', style: TextStyle(fontSize: 11)),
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
                if (widget.onRetry != null)
                  InkWell(
                    onTap: widget.onRetry,
                    borderRadius: BorderRadius.circular(14),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
              ],
            ),
          ),

          // Complete 4-Sided Shimmering Rose-Gold Border (NO ClipRRect over WebView!)
          AnimatedBuilder(
            animation: _shimmerCtrl,
            builder: (_, child) {
              final angle =
                  reduceAnim ? 0.4 : _shimmerCtrl.value * math.pi * 2;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(4.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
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
                  padding: const EdgeInsets.all(2.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: child,
                ),
              );
            },
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: widget.player,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 8. FEMININE "UPCOMING LECTURE" ANIMATION (WHEN NO VIDEO UPLOADED YET!)
// ==========================================

class UpcomingLectureAnimation extends StatefulWidget {
  final bool isHindi;
  final String topicTitle;

  const UpcomingLectureAnimation({
    super.key,
    required this.isHindi,
    required this.topicTitle,
  });

  @override
  State<UpcomingLectureAnimation> createState() =>
      _UpcomingLectureAnimationState();
}

class _UpcomingLectureAnimationState extends State<UpcomingLectureAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFE4F0), Color(0xFFF3E5F5), Color(0xFFFFF3E0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final dy = math.sin(_ctrl.value * math.pi) * -6;
            final sparkleScale = 0.85 + _ctrl.value * 0.3;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, dy),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Transform.scale(
                        scale: sparkleScale,
                        child: const Text('✨', style: TextStyle(fontSize: 18)),
                      ),
                      const SizedBox(width: 10),
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white,
                        child: Text('🌸', style: TextStyle(fontSize: 28)),
                      ),
                      const SizedBox(width: 10),
                      Transform.scale(
                        scale: sparkleScale,
                        child: const Text('🦋', style: TextStyle(fontSize: 18)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC2185B),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.isHindi ? '✨ जल्द आ रहा है (UPCOMING)' : '✨ UPCOMING LECTURE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 11.5,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    widget.isHindi
                        ? 'सिम्मी मैम इस विषय का वीडियो जल्द अपलोड करेंगी 🌸'
                        : 'Simmee Ma\'am is recording this class for you 🌸',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF7B1147),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}


/// Inline feedback, never a blocking overlay. Timed tests use this only on
/// the submitted result screen, so the animation cannot disclose the answer.
class FloralAnswerFeedback extends StatelessWidget {
  final bool correct, isHindi;
  const FloralAnswerFeedback({super.key, required this.correct, required this.isHindi});
  @override
  Widget build(BuildContext context) {
    final color = correct ? const Color(0xFF278A66) : const Color(0xFF9C427D);
    final label = correct ? (isHindi ? 'सही उत्तर! बहुत बढ़िया' : 'Lovely work! Correct answer.')
        : (isHindi ? 'अच्छा प्रयास! सही उत्तर से सीखें' : 'Keep blooming! Learn from the solution.');
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical:6),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
        duration: reduced ? Duration.zero : const Duration(milliseconds:700),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => DecoratedBox(
          decoration: BoxDecoration(
            color: color.withAlpha(15),
            border: Border.all(color:color.withAlpha(65)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(padding:const EdgeInsets.all(10), child: Row(children:[
            SizedBox(width:44,height:42,child:Stack(alignment:Alignment.center,children:[
              if (!reduced && value < 1)
                for(var i=0;i<4;i++)
                  Transform.translate(offset:Offset((i.isEven?-1:1)*value*(9+i*2),
                    (i<2?-1:1)*value*12),child:Opacity(opacity:1-value,
                    child:Icon(Icons.favorite_rounded,size:12,color:color,
                      shadows:[Shadow(color:color,blurRadius:9)]))),
              Transform.scale(scale: .65+.35*value,child:Icon(
                correct ? Icons.local_florist_rounded : Icons.spa_rounded,
                size:28,color:color,shadows:[Shadow(color:color.withAlpha(160),blurRadius:7)])),
            ])),
            const SizedBox(width:7),
            Expanded(child:Text(label,style:TextStyle(fontWeight:FontWeight.w600,color:color))),
          ])),
        ),
      ),
    );
  }
}


/// A small, non-blocking floral loader. No network or authentication logic.
class BloomLoadingIndicator extends StatefulWidget {
  final String label;
  const BloomLoadingIndicator({super.key, this.label = ''});
  @override
  State<BloomLoadingIndicator> createState() => _BloomLoadingIndicatorState();
}
class _BloomLoadingIndicatorState extends State<BloomLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 1800));
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label.isEmpty ? 'Loading' : widget.label,
      liveRegion: true,
      child: ExcludeSemantics(child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(child: AnimatedBuilder(animation: _controller,
          builder: (_, __) => SizedBox(width: 82, height: 82,
            child: CustomPaint(painter: _BloomLoaderPainter(_controller.value))))),
        if (widget.label.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(widget.label, textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF7B1147),
              fontSize: 15, fontWeight: FontWeight.w500)),
        ],
      ])),
    );
  }
}
class _BloomLoaderPainter extends CustomPainter {
  final double phase;
  const _BloomLoaderPainter(this.phase);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()..isAntiAlias = true;
    const colors = [Color(0xFFEC78A8), Color(0xFFE5A0C2), Color(0xFFC4A2E5),
      Color(0xFFF2BD83), Color(0xFF91CFC1), Color(0xFFF49BB7)];
    for (var i=0;i<6;i++) {
      final angle = i*math.pi/3 - math.pi/2 + phase*2*math.pi;
      final wave = (1+math.cos((phase-i/6)*2*math.pi))/2;
      canvas.save();
      canvas.translate(center.dx,center.dy);
      canvas.rotate(angle);
      paint.color = colors[i].withAlpha((150+105*wave).round());
      canvas.drawOval(Rect.fromCenter(center: const Offset(25,0),
        width: 24+4*wave,height: 13+3*wave),paint);
      canvas.restore();
    }
    paint.color = const Color(0xFFB84A80);
    canvas.drawCircle(center,5.5,paint);
    paint.color = const Color(0xFFFFE0A0);
    canvas.drawCircle(center-const Offset(1.5,1.5),2,paint);
  }
  @override
  bool shouldRepaint(covariant _BloomLoaderPainter oldDelegate) => oldDelegate.phase != phase;
}

/// Shared branded startup surface for students and teachers.
class BloomLoadingScreen extends StatelessWidget {
  final bool teacher;
  const BloomLoadingScreen({super.key, this.teacher = false});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      width: double.infinity, height: double.infinity,
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFFFEEF5),Color(0xFFF6EBFA),Color(0xFFFFF7FA)])),
      child: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 120,height: 120,padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(shape: BoxShape.circle,
              gradient: SweepGradient(colors: [Color(0xFFF48FB1),
                Color(0xFFF1CB80),Color(0xFFC9A4E5),Color(0xFFF48FB1)])),
            child: ClipOval(child: Image.asset('assets/app_logo.png',fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFFFF7FA),
                child: Icon(Icons.local_florist_rounded,color: Color(0xFFC2185B),size: 64))))),
          const SizedBox(height: 24),
          Text(teacher ? 'Simmee Teacher' : 'Home Science with Simmee',
            textAlign: TextAlign.center,style: const TextStyle(
              fontSize: 24,fontWeight: FontWeight.bold,color: Color(0xFF7B1147))),
          const SizedBox(height: 28),
          BloomLoadingIndicator(label: teacher ? 'Getting your dashboard ready…' : 'Preparing your study space…'),
        ]),
      ))),
    ),
  );
}
