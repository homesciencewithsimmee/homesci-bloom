import 'package:flutter/material.dart';

/// Responsive breakpoints & spacing for ALL screen sizes:
/// Small phones (320px), Standard phones (390px), Foldables, & Tablets (600px–1400px+)
class AppResponsive {
  static bool isSmallPhone(double w) => w < 360;
  static bool isTablet(double w) => w >= 600;
  static bool isLargeTablet(double w) => w >= 900;

  static int studioColumns(double w) {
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
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.only(left: isFullScreenStudy ? 0 : leftW),
                child: studyPanel,
              ),
            ],
          );
        }

        // Portrait phones, portrait tablets & split-screen multi-window
        final naturalH = ((w - 32) * 9 / 16) + 58;
        final maxAllowedH = (h * 0.42).clamp(155.0, 340.0);
        final finalVideoH = naturalH > maxAllowedH ? maxAllowedH : naturalH;
        final maxVideoW = (((finalVideoH - 58) * 16 / 9) + 32).clamp(220.0, w);

        return Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxVideoW,
                  maxHeight: finalVideoH,
                ),
                child: videoFrame,
              ),
            ),
            AnimatedPadding(
              duration: const Duration(milliseconds: 240),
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

/// Reserve the entire study area for the Mock tab, without changing the
/// user's manual full-screen preference. Uses the shared TabController so
/// both tapping a tab and swiping between tabs update the layout.
class LectureStudyTabLayout extends StatelessWidget {
  final Widget videoFrame;
  final bool isFullScreenStudy;
  final Widget Function(BuildContext, bool) studyPanelBuilder;

  const LectureStudyTabLayout({
    super.key,
    required this.videoFrame,
    required this.isFullScreenStudy,
    required this.studyPanelBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: tabs,
      builder: (context, _) {
        final hideLectureHeader = isFullScreenStudy || tabs.index == 2;
        return ResponsiveVideoStudyLayout(
          isFullScreenStudy: hideLectureHeader,
          videoFrame: videoFrame,
          studyPanel: studyPanelBuilder(context, hideLectureHeader),
        );
      },
    );
  }
}

/// A bounded, independently scrollable pre-test card. Unlike Center + Column,
/// this does not overflow or hide the start button in a short viewport.
class PracticeStartScroll extends StatelessWidget {
  final Widget child;
  const PracticeStartScroll({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('practice-start-scroll'),
      padding: const EdgeInsets.all(12),
      children: [child],
    );
  }
}
