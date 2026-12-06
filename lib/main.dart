import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';
import 'premium_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lean 35 MB RAM cache for smooth 60 FPS on budget Android phones
  PaintingBinding.instance.imageCache.maximumSize = 60;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 35 << 20;

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final appController = StudyAppController();
  final sessionController = UserSessionController();
  final billingController = PremiumBillingController();

  await appController.load();
  await sessionController.load();
  await billingController.init();
  appController.syncFromCloud();
  MotivationNotificationService.scheduleDailyQuotes(
    isHindi: sessionController.isHindi,
  );

  runApp(
    BillingScope(
      controller: billingController,
      child: SessionScope(
        controller: sessionController,
        child: AppScope(
          controller: appController,
          child: const HomeScienceWithSimmeeApp(),
        ),
      ),
    ),
  );
}

class HomeScienceWithSimmeeApp extends StatelessWidget {
  const HomeScienceWithSimmeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Home Science with Simmee',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const FluentScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC2185B),
          primary: const Color(0xFFC2185B),
          secondary: const Color(0xFF7E57C2),
          surface: const Color(0xFFFDF7FA),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFDF7FA),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFF3D1E0), width: 1),
          ),
        ),
      ),
      home: const RootFlowGate(),
    );
  }
}

/// Flow: Google Account Picker -> Active Batch Selection -> Language Selection -> Home
class RootFlowGate extends StatelessWidget {
  const RootFlowGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    Widget screen;
    String keyName;

    if (!session.isLoggedIn) {
      screen = const GoogleLoginScreen();
      keyName = 'login';
    } else if (!session.hasSelectedBatch) {
      screen = const BatchSelectionScreen();
      keyName = 'batch';
    } else if (!session.hasChosenLanguage) {
      screen = const LanguageSelectionScreen();
      keyName = 'lang';
    } else {
      screen = const MainShell();
      keyName = 'home';
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: KeyedSubtree(key: ValueKey(keyName), child: screen),
    );
  }
}

// ==========================================
// MAIN SHELL (HOME | CUT-OFF | PRACTICE | MY SPACE)
// ==========================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Refresh motivational quote notifications (every 4 hrs, 6 AM - 12 AM) when user closes app
    if (state == AppLifecycleState.paused) {
      final hi = SessionScope.of(context).isHindi;
      MotivationNotificationService.scheduleDailyQuotes(isHindi: hi);
    }
  }

  void _goTo(int idx) => setState(() => _tab = idx);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    final pages = [
      DashboardScreen(onJumpTab: _goTo),
      CutoffScreen(isHindi: hi),
      const PracticeHubScreen(),
      const SavedAndMistakesScreen(),
    ];

    final titles = [
      AppStrings.t('app_name', hi),
      AppStrings.t('cutoffs_title', hi),
      AppStrings.t('practice', hi),
      AppStrings.t('my_space', hi),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          titles[_tab],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.amberAccent,
                  size: 15,
                ),
                const SizedBox(width: 3),
                Text(
                  '${app.streakDays}d',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.t('settings', hi),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(
              context,
              FloralPageRoute(page: const SettingsScreen()),
            ),
          ),
        ],
      ),
      drawer: _SimmeeDrawer(onSelectTab: _goTo),
      body: FluidTabTransition(activeIndex: _tab, child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFCE4EC),
        selectedIndex: _tab,
        onDestinationSelected: _goTo,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon:
                const Icon(Icons.home_rounded, color: Color(0xFFC2185B)),
            label: AppStrings.t('home', hi),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon:
                const Icon(Icons.bar_chart_rounded, color: Color(0xFFC2185B)),
            label: AppStrings.t('cutoff', hi),
          ),
          NavigationDestination(
            icon: const Icon(Icons.quiz_outlined),
            selectedIcon:
                const Icon(Icons.quiz_rounded, color: Color(0xFFC2185B)),
            label: AppStrings.t('practice', hi),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline_rounded),
            selectedIcon:
                const Icon(Icons.favorite_rounded, color: Color(0xFFC2185B)),
            label: AppStrings.t('my_space', hi),
          ),
        ],
      ),
    );
  }
}

class _SimmeeDrawer extends StatelessWidget {
  final void Function(int) onSelectTab;
  const _SimmeeDrawer({required this.onSelectTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final session = SessionScope.of(context);
    final billing = BillingScope.of(context);
    final hi = session.isHindi;

    return Drawer(
      backgroundColor: const Color(0xFFFDF7FA),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF9C1B56), Color(0xFF7E57C2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const AppBrandLogo(size: 56),
                const SizedBox(height: 8),
                Text(
                  AppStrings.t('app_name', hi),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${session.userGmail ?? ''} • ${session.selectedBatchTitle ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.pink.shade100, fontSize: 11.5),
                ),
              ],
            ),
          ),
          ListTile(
            leading:
                const Icon(Icons.settings_rounded, color: Color(0xFFC2185B)),
            title: Text(
              '${AppStrings.t('settings', hi)} (${hi ? "हिंदी / EN" : "EN / हिंदी"})',
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const SettingsScreen()),
              );
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.swap_horiz_rounded, color: Color(0xFF7E57C2)),
            title: Text(AppStrings.t('switch_batch', hi)),
            onTap: () {
              Navigator.pop(context);
              session.clearBatchForSwitch();
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.workspace_premium_rounded,
              color: Color(0xFF880E4F),
            ),
            title: Text(AppStrings.t('special_series', hi)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const SpecialTestSeriesStoreScreen()),
              );
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.insights_rounded, color: Color(0xFF5E35B1)),
            title: Text(AppStrings.t('analytics', hi)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const PerformanceAnalyticsScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.spa_rounded, color: Color(0xFF00897B)),
            title: Text(AppStrings.t('focus', hi)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const PomodoroFocusScreen()),
              );
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.cloud_sync_rounded, color: Color(0xFF00897B)),
            title: Text(AppStrings.t('sync_now', hi)),
            onTap: () async {
              Navigator.pop(context);
              final msg = await app.syncFromCloud();
              await billing.syncPacksFromCloud();
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(msg)));
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.fact_check_rounded),
            title: Text(AppStrings.t('blueprint', hi)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const ExamBlueprintScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: Text(AppStrings.t('sign_out', hi)),
            onTap: () {
              Navigator.pop(context);
              session.logout();
            },
          ),
        ],
      ),
    );
  }
}

// ==========================================
// PAGE 1: HOME PAGE (EXPLORE ALL 10 UNITS AT TOP -> STUDY STUDIO BELOW!)
// ==========================================

class DashboardScreen extends StatelessWidget {
  final void Function(int) onJumpTab;
  const DashboardScreen({super.key, required this.onJumpTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final session = SessionScope.of(context);
    final hi = session.isHindi;
    final pct = (app.overallProgress * 100).round();
    final lastPair = app.lastSubTopicId != null
        ? app.findSubTopicById(app.lastSubTopicId!)
        : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Welcome Banner (No Exam Countdown!)
        PetalEntrance(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF9C1B56), Color(0xFF7E57C2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const FloatingLotusAccent(size: 16),
                          const SizedBox(width: 6),
                          Text(
                            hi
                                ? 'स्वागत है, ${session.displayName}'
                                : 'WELCOME, ${session.displayName.toUpperCase()}',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        session.selectedBatchTitle ?? 'UGC NET Home Science',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: CircularProgressIndicator(
                        value: app.overallProgress,
                        strokeWidth: 4.5,
                        backgroundColor: Colors.white24,
                        color: Colors.amberAccent,
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Continue Studying Banner (if student already started a topic)
        if (lastPair != null) ...[
          const SizedBox(height: 12),
          BloomScaleTap(
            onTap: () => Navigator.push(
              context,
              FloralPageRoute(
                page: LecturePlayerScreen(
                  unit: lastPair.$1,
                  subTopic: lastPair.$2,
                ),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: lastPair.$1.color.withAlpha(90)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: lastPair.$1.color,
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppStrings.t('continue_study', hi)} • ${lastPair.$1.romanNumeral}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: lastPair.$1.color,
                          ),
                        ),
                        Text(
                          '${lastPair.$2.code} ${lastPair.$2.titleFor(hi)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                            color: Color(0xFF3A1C33),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: lastPair.$1.color,
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 18),

        // 2. EXPLORE UNITS AT THE VERY TOP — ALL 10 UNITS DISPLAYED DIRECTLY!
        Text(
          AppStrings.t('explore_units', hi),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3A1C33),
          ),
        ),
        const SizedBox(height: 10),
        ...app.units.asMap().entries.map((entry) {
          final unit = entry.value;
          return PetalEntrance(
            index: entry.key,
            child: _UnitTileCard(
              unit: unit,
              isHi: hi,
              progress: app.unitProgress(unit),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: UnitSubtopicsScreen(unit: unit)),
              ),
            ),
          );
        }),

        const SizedBox(height: 16),

        // 3. YOUR STUDY STUDIO BELOW EXPLORE UNITS (Syllabus, Focus, Special Test Series, Analytics, Mistakes, Daily Sprint — NO Ask Doubt here!)
        Text(
          AppStrings.t('study_studio', hi),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3A1C33),
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _StudioTile(
              title: AppStrings.t('syllabus', hi),
              subtitle: AppStrings.t('syllabus_sub', hi),
              icon: Icons.auto_stories_rounded,
              color: const Color(0xFFC2185B),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const CompleteSyllabusScreen()),
              ),
            ),
            _StudioTile(
              title: AppStrings.t('focus', hi),
              subtitle: AppStrings.t('focus_sub', hi),
              icon: Icons.spa_rounded,
              color: const Color(0xFF00897B),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const PomodoroFocusScreen()),
              ),
            ),
            _StudioTile(
              title: AppStrings.t('special_series', hi),
              subtitle: AppStrings.t('special_sub', hi),
              icon: Icons.workspace_premium_rounded,
              color: const Color(0xFF880E4F),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const SpecialTestSeriesStoreScreen()),
              ),
            ),
            _StudioTile(
              title: AppStrings.t('analytics', hi),
              subtitle: '${app.attempts.length} Mocks',
              icon: Icons.insights_rounded,
              color: const Color(0xFF5E35B1),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const PerformanceAnalyticsScreen()),
              ),
            ),
            _StudioTile(
              title: AppStrings.t('mistakes', hi),
              subtitle: '${app.mistakeQuestionIds.length} Questions',
              icon: Icons.edit_note_rounded,
              color: const Color(0xFF8E24AA),
              onTap: () => onJumpTab(3),
            ),
            _StudioTile(
              title: AppStrings.t('daily_sprint', hi),
              subtitle: AppStrings.t('daily_sub', hi),
              icon: Icons.bolt_rounded,
              color: const Color(0xFFD81B60),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const DailyQuizScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _StudioTile extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StudioTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BloomScaleTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withAlpha(45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withAlpha(28),
              child: Icon(icon, color: color, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF3A1C33),
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UnitTileCard extends StatelessWidget {
  final SyllabusUnit unit;
  final bool isHi;
  final double progress;
  final VoidCallback onTap;

  const _UnitTileCard({
    required this.unit,
    required this.isHi,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return BloomScaleTap(
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Hero(
                tag: 'unit_icon_${unit.unitNumber}',
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [unit.color, unit.color.withAlpha(185)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(unit.icon, color: Colors.white, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          unit.romanNumeral.toUpperCase(),
                          style: TextStyle(
                            color: unit.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      unit.titleFor(isHi),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF3A1C33),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SmoothProgressBar(value: progress, color: unit.color),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// COMPLETE SYLLABUS SCREEN (ALL 10 UNITS, TOPICS & SUBTOPICS!)
// ==========================================

class CompleteSyllabusScreen extends StatelessWidget {
  const CompleteSyllabusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('syllabus', hi)),
      ),
      body: SafeArea(
        top: false,
        child: ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: app.units.length,
          itemBuilder: (_, idx) {
            final unit = app.units[idx];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: unit.color,
                  child: Icon(unit.icon, color: Colors.white, size: 19),
                ),
                title: Text(
                  '${unit.romanNumeral}: ${unit.titleFor(hi)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                children: unit.subTopics.map((sub) {
                  final done = app.isCompleted(sub.id);
                  return ListTile(
                    dense: true,
                    leading: Text(
                      sub.code,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: unit.color,
                      ),
                    ),
                    title: Text(sub.titleFor(hi)),
                    trailing: Icon(
                      done
                          ? Icons.check_circle_rounded
                          : Icons.play_circle_outline_rounded,
                      color: done ? Colors.green : unit.color,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      FloralPageRoute(
                        page: LecturePlayerScreen(unit: unit, subTopic: sub),
                      ),
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ==========================================
// UNIT SUBTOPICS SCREEN (WITH UNIQUE INTERACTIVE UNIT ANIMATION!)
// ==========================================

class UnitSubtopicsScreen extends StatelessWidget {
  final SyllabusUnit unit;
  const UnitSubtopicsScreen({super.key, required this.unit});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: unit.color,
            foregroundColor: Colors.white,
            title: Text(unit.romanNumeral),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  FloralPageRoute(page: StandaloneUnitMockScreen(unit: unit)),
                ),
                icon: const Icon(Icons.quiz, color: Colors.white, size: 17),
                label: Text(
                  AppStrings.t('mock', hi),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [unit.color, const Color(0xFF6A1B9A)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Hero(
                            tag: 'unit_icon_${unit.unitNumber}',
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.white24,
                              child: Icon(unit.icon, color: Colors.white, size: 24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              unit.titleFor(hi),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SmoothProgressBar(
                        value: app.unitProgress(unit),
                        color: Colors.amberAccent,
                        backgroundColor: Colors.white24,
                        height: 7,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...unit.subTopics.asMap().entries.map((entry) {
                  final sub = entry.value;
                  final done = app.isCompleted(sub.id);
                  return PetalEntrance(
                    index: entry.key,
                    child: BloomScaleTap(
                      onTap: () => Navigator.push(
                        context,
                        FloralPageRoute(
                          page: LecturePlayerScreen(unit: unit, subTopic: sub),
                        ),
                      ),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: unit.color.withAlpha(28),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      sub.code,
                                      style: TextStyle(
                                        color: unit.color,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      sub.titleFor(hi),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    done
                                        ? Icons.check_circle_rounded
                                        : Icons.play_circle_fill_rounded,
                                    color: done ? Colors.green : unit.color,
                                    size: 27,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                sub.description,
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '🎬 ${sub.videos.length} Videos  •  📄 Notes  •  📝 ${sub.pyqQuestions.length} PYQs  •  ✅ Mock',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: unit.color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        // Plays a unique themed interactive animation for Unit 1 through Unit 10!
        Positioned.fill(
          child: UnitThemeBurstOverlay(
            unitNumber: unit.unitNumber,
            color: unit.color,
          ),
        ),
      ],
    );
  }
}

// ==========================================
// PRACTICE HUB, MY SPACE, ANALYTICS, POMODORO & GRAND MOCK
// ==========================================

class PracticeHubScreen extends StatelessWidget {
  const PracticeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              labelColor: const Color(0xFFC2185B),
              indicatorColor: const Color(0xFFC2185B),
              tabs: [
                Tab(text: AppStrings.t('mock', hi)),
                Tab(text: AppStrings.t('pyqs', hi)),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    BloomScaleTap(
                      onTap: () => Navigator.push(
                        context,
                        FloralPageRoute(page: const GrandPaper2MockScreen()),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF880E4F), Color(0xFF5E35B1)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Colors.white24,
                              child: Icon(
                                Icons.emoji_events_rounded,
                                color: Colors.amberAccent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                AppStrings.t('grand_mock', hi),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                    ...app.units.map((u) {
                      final count = u.subTopics
                          .expand((s) => s.mockQuestions)
                          .length;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: u.color,
                            child: Icon(u.icon, color: Colors.white, size: 20),
                          ),
                          title: Text(
                            '${u.romanNumeral}: ${u.titleFor(hi)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('$count Questions'),
                          trailing: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: u.color,
                            ),
                            onPressed: () => Navigator.push(
                              context,
                              FloralPageRoute(
                                page: StandaloneUnitMockScreen(unit: u),
                              ),
                            ),
                            child: Text(hi ? 'शुरू' : 'Start'),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
                PyqTab(
                  questions: app.units
                      .expand((u) => u.subTopics)
                      .expand((s) => s.pyqQuestions)
                      .toList(),
                  accentColor: const Color(0xFFC2185B),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SavedAndMistakesScreen extends StatelessWidget {
  const SavedAndMistakesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final savedPairs = <(SyllabusUnit, SubTopic)>[];
    for (final u in app.units) {
      for (final s in u.subTopics) {
        if (app.isBookmarked(s.id)) savedPairs.add((u, s));
      }
    }
    final mistakes = app.allMistakeQuestions;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              labelColor: const Color(0xFFC2185B),
              indicatorColor: const Color(0xFFC2185B),
              tabs: [
                Tab(text: '${hi ? "गलतियाँ" : "Mistakes"} (${mistakes.length})'),
                Tab(text: '${hi ? "सेव" : "Saved"} (${savedPairs.length})'),
                Tab(text: '${hi ? "संदेह" : "Doubts"} (${app.doubts.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                mistakes.isEmpty
                    ? Center(
                        child: Text(
                          hi ? 'कोई गलती सेव नहीं है 🌸' : 'No mistakes logged yet 🌸',
                        ),
                      )
                    : PyqTab(
                        questions: mistakes,
                        accentColor: const Color(0xFF8E24AA),
                        isMistakeMode: true,
                      ),
                savedPairs.isEmpty
                    ? Center(
                        child: Text(
                          hi ? 'कोई सेव टॉपिक नहीं है ✨' : 'No bookmarked topics yet ✨',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: savedPairs.length,
                        itemBuilder: (_, i) {
                          final pair = savedPairs[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: pair.$1.color,
                                child: Text(
                                  pair.$2.code,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(
                                pair.$2.titleFor(hi),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(pair.$1.romanNumeral),
                              trailing: const Icon(Icons.play_arrow_rounded),
                              onTap: () => Navigator.push(
                                context,
                                FloralPageRoute(
                                  page: LecturePlayerScreen(
                                    unit: pair.$1,
                                    subTopic: pair.$2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                app.doubts.isEmpty
                    ? Center(
                        child: Text(
                          hi
                              ? 'वीडियो के नीचे से संदेह पूछें 🌸'
                              : 'Ask doubts from below any lecture video 🌸',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: app.doubts.length,
                        itemBuilder: (_, idx) {
                          final d = app.doubts[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(
                                d.topicTag,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Color(0xFF9C1B56),
                                ),
                              ),
                              subtitle: Text('${d.questionText}\n(${d.date})'),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  color: Colors.green,
                                ),
                                onPressed: () => app.removeDoubt(idx),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DailyQuizScreen extends StatelessWidget {
  const DailyQuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final allQs = app.units
        .expand((u) => u.subTopics)
        .expand((s) => [...s.mockQuestions, ...s.pyqQuestions])
        .toList();
    final seed = int.parse(
      DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', ''),
    );
    allQs.shuffle(math.Random(seed));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF7E57C2),
        foregroundColor: Colors.white,
        title: const Text('Daily 5-Question Sprint'),
      ),
      body: SafeArea(
        top: false,
        child: PracticeMockTab(
          questions: allQs.take(5).toList(),
          accentColor: const Color(0xFF7E57C2),
          title: 'Daily Mixed Home Science Sprint',
          onHighScore: () => app.markDailyQuizDone(),
        ),
      ),
    );
  }
}

class GrandPaper2MockScreen extends StatelessWidget {
  const GrandPaper2MockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final allQs = app.units
        .expand((u) => u.subTopics)
        .expand((s) => [...s.mockQuestions, ...s.pyqQuestions])
        .toList();
    allQs.shuffle();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: const Text('Full Paper 2 Grand Mock'),
      ),
      body: SafeArea(
        top: false,
        child: PracticeMockTab(
          questions: allQs.take(100).toList(),
          accentColor: const Color(0xFF9C1B56),
          title: 'UGC NET Paper 2 Grand Mock',
        ),
      ),
    );
  }
}

class PerformanceAnalyticsScreen extends StatelessWidget {
  const PerformanceAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final accPct = (app.overallAccuracy * 100).round();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('analytics', hi)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF9C1B56), Color(0xFF5E35B1)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatPill(label: hi ? 'सटीकता' : 'Accuracy', value: '$accPct%'),
                  _StatPill(label: hi ? 'मॉक' : 'Mocks', value: '${app.attempts.length}'),
                  _StatPill(label: hi ? 'गति' : 'Speed', value: '${app.avgSecondsPerQuestion}s/Q'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...app.units.map((u) {
              final acc = app.accuracyForUnit(u.unitNumber);
              final prog = app.unitProgress(u);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${u.romanNumeral}: ${u.titleFor(hi)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      SmoothProgressBar(value: acc ?? prog, color: u.color, height: 7),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label, value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}

class PomodoroFocusScreen extends StatefulWidget {
  const PomodoroFocusScreen({super.key});

  @override
  State<PomodoroFocusScreen> createState() => _PomodoroFocusScreenState();
}

class _PomodoroFocusScreenState extends State<PomodoroFocusScreen>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(25 * 60);
  bool _running = false;
  bool _isBreak = false;
  Timer? _timer;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: 0.96,
      upperBound: 1.03,
    )..repeat(reverse: true);
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_secondsLeft.value <= 1) {
          _timer?.cancel();
          setState(() {
            _running = false;
            _isBreak = !_isBreak;
            _secondsLeft.value = _isBreak ? 5 * 60 : 25 * 60;
          });
        } else {
          _secondsLeft.value = _secondsLeft.value - 1;
        }
      });
    }
  }

  void _reset(bool breakMode) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _isBreak = breakMode;
      _secondsLeft.value = breakMode ? 5 * 60 : 25 * 60;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _secondsLeft.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hi = SessionScope.of(context).isHindi;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('focus', hi)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RepaintBoundary(
              child: ScaleTransition(
                scale: _running
                    ? _pulseCtrl
                    : const AlwaysStoppedAnimation(1.0),
                child: Container(
                  width: 215,
                  height: 215,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFCE4EC), Color(0xFFF3E5F5)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFC2185B),
                      width: 4,
                    ),
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _secondsLeft,
                    builder: (_, sec, __) {
                      final m = (sec ~/ 60).toString().padLeft(2, '0');
                      final s = (sec % 60).toString().padLeft(2, '0');
                      return Text(
                        '$m:$s',
                        style: const TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4A148C),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: Text(hi ? '25 मिनट पढ़ाई' : '25 Min Study'),
                  selected: !_isBreak,
                  onSelected: (_) => _reset(false),
                ),
                const SizedBox(width: 12),
                ChoiceChip(
                  label: Text(hi ? '5 मिनट ब्रेक' : '5 Min Break'),
                  selected: _isBreak,
                  onSelected: (_) => _reset(true),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFC2185B),
                padding: const EdgeInsets.symmetric(
                  horizontal: 34,
                  vertical: 14,
                ),
              ),
              onPressed: _toggle,
              icon: Icon(
                _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(
                _running
                    ? (hi ? 'रोकें' : 'Pause')
                    : (hi ? 'शुरू करें' : 'Start Focus'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
