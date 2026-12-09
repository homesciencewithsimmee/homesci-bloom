import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Responsive breakpoints & spacing for ALL screen sizes:
/// Small phones (320px), Standard phones (390px), Foldables, & Tablets (600px–1400px+)
class AppResponsive {
  static bool isSmallPhone(double w) => w < 360;
  static bool isTablet(double w) => w >= 600;
  static bool isLargeTablet(double w) => w >= 900;

  static int studioColumns(double w) {
    if (w < 340) return 1;
    if (w >= 920) return 4;
    if (w >= 600) return 3;
    return 2;
  }

  static EdgeInsets listPadding(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1000) return EdgeInsets.symmetric(horizontal: (w - 860) / 2, vertical: 18);
    if (w >= 650) return const EdgeInsets.symmetric(horizontal: 28, vertical: 16);
    if (w < 360) return const EdgeInsets.all(11);
    return const EdgeInsets.all(16);
  }
}

/// Keeps wide screens (tablets / foldables / landscape) nicely centered and never stretched
class ResponsiveCenterBox extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveCenterBox({
    super.key,
    required this.child,
    this.maxWidth = 860,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Adaptive Video + Study Content Layout:
/// • Portrait Phone / Small Screen / Split-Window => Top 16:9 Framed Video (height-capped) + Bottom Study Panel
/// • Landscape Phone / Tablet => Left 44% Framed Video + Right 56% Study Panel
/// • Full-Screen Study Mode => Smoothly slides Study Panel to 100% while Video stays alive behind!
class ResponsiveVideoStudyLayout extends StatelessWidget {
  final Widget videoFrame;
  final Widget studyPanel;
  final bool isFullScreenStudy;

  const ResponsiveVideoStudyLayout({
    super.key,
    required this.videoFrame,
    required this.studyPanel,
    required this.isFullScreenStudy,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final isSideBySide = w >= 660 && w > h;

        if (isSideBySide) {
          final leftW = (w * 0.44).clamp(270.0, 520.0);
          return Stack(
            children: [
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: leftW,
                child: SingleChildScrollView(
                  child: videoFrame,
                ),
              ),
              AnimatedPadding(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.only(left: isFullScreenStudy ? 0 : leftW),
                child: studyPanel,
              ),
            ],
          );
        }

        // Portrait phones, portrait tablets & split-screen multi-window
        final naturalH = (math.max(0.0, w - 32) * 9 / 16) + 58;
        // On very short windows prioritize study controls; never exceed constraints.
        final finalVideoH = h < 320 || w < 180 ? 0.0 : math.min(naturalH, math.min(h * .38, 340.0));
        final maxVideoW = math.min(w, math.max(0.0, ((finalVideoH - 58) * 16 / 9) + 32));

        return Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Offstage(offstage: finalVideoH == 0, child: SizedBox(width: maxVideoW, height: finalVideoH, child: SingleChildScrollView(child: videoFrame))),
            ),
            AnimatedPadding(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(top: isFullScreenStudy ? 0 : finalVideoH),
              child: studyPanel,
            ),
          ],
        );
      },
    );
  }
}
