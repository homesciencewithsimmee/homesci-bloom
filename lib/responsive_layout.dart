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

        // Keep the same mounted video and study elements through tab changes,
        // full-screen toggles and orientation changes.
        final leftW = isSideBySide ? (w * 0.44).clamp(0.0, 520.0).toDouble() : 0.0;
        final naturalH = ((w - 32).clamp(0.0,w) * 9 / 16) + 58;
        final maxAllowedH = (h * 0.36).clamp(0.0, 340.0).toDouble();
        final videoH = naturalH.clamp(0.0,maxAllowedH).toDouble();
        final videoW = (((videoH - 58).clamp(0.0,videoH) * 16 / 9) + 20).clamp(0.0,w).toDouble();
        return Stack(children: [
          Positioned(
            left: isSideBySide ? 0 : (w-videoW)/2,
            top: 0,
            width: isSideBySide ? leftW : videoW,
            height: isSideBySide ? h : videoH,
            child: IgnorePointer(ignoring:isFullScreenStudy,
              child: ExcludeSemantics(excluding:isFullScreenStudy,
                child: SingleChildScrollView(physics:const NeverScrollableScrollPhysics(),child:videoFrame))),
          ),
          Padding(
            padding: EdgeInsets.only(
              left: !isFullScreenStudy && isSideBySide ? leftW : 0,
              top: !isFullScreenStudy && !isSideBySide ? videoH : 0),
            child: studyPanel,
          ),
        ]);
      },
    );
  }
}

/// All study tabs share the video layout. Only the explicit full-screen control expands it.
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
    return ResponsiveVideoStudyLayout(
      isFullScreenStudy: isFullScreenStudy,
      videoFrame: videoFrame,
      studyPanel: studyPanelBuilder(context,isFullScreenStudy),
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
