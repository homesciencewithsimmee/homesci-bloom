import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'animations.dart';
import 'auth_and_batch_screens.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';
import 'premium_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep RAM lean (35 MB image cache) for 6-year-old 3 GB RAM phones
  PaintingBinding.instance.imageCache.maximumSize = 60;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 35 << 20;

  // Android 11-17 smooth edge-to-edge display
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

/// Automatically routes: Gmail Login -> Dynamic June/Dec Batch Picker -> Home Studio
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
    } else {
      screen = const MainShell();
      keyName = 'home';
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: KeyedSubtree(key: ValueKey(keyName), child: screen),
    );
  }
}

// ==========================================
// MAIN SHELL: BOTTOM NAV + SIMMEE DRAWER
// ==========================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  void _goTo(int idx) => setState(() => _tab = idx);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final pages = [
      DashboardScreen(onJumpTab: _goTo),
      const UnitsScreen(),
      const PracticeHubScreen(),
      const SavedAndMistakesScreen(),
    ];

    const titles = [
      'Home Science with Simmee',
      '10 Syllabus Units',
      'Mocks & PYQs',
      'My Study Space',
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          titles[_tab],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.amberAccent,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  '${app.streakDays}d',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ],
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
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFFC2185B)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon:
                Icon(Icons.auto_stories_rounded, color: Color(0xFFC2185B)),
            label: '10 Units',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz_rounded, color: Color(0xFFC2185B)),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline_rounded),
            selectedIcon:
                Icon(Icons.favorite_rounded, color: Color(0xFFC2185B)),
            label: 'My Space',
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
                const Text(
                  'Home Science with Simmee',
                  style: TextStyle(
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
                const Icon(Icons.swap_horiz_rounded, color: Color(0xFFC2185B)),
            title: Text('Switch Batch (${session.selectedBatchTitle ?? ""})'),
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
            title: const Text('Special Test Series & PDFs'),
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
            title: const Text('Performance Analytics & JRF Score'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const PerformanceAnalyticsScreen()),
              );
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.emoji_events_rounded, color: Color(0xFF7E57C2)),
            title: const Text('Full Paper 2 Grand Mock'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const GrandPaper2MockScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.spa_rounded, color: Color(0xFF00897B)),
            title: const Text('Focus Study Timer (Pomodoro)'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const PomodoroFocusScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.question_answer_rounded,
              color: Color(0xFF8E24AA),
            ),
            title: const Text('Ask Simmee Ma\'am — Doubt Room'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const AskDoubtScreen()),
              );
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.cloud_sync_rounded, color: Color(0xFF00897B)),
            title: const Text('Sync Latest Notes & PYQs'),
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
            title: const Text('NTA Blueprint & Disclaimer'),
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
            title: const Text('Sign Out Gmail'),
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
// PAGE 1: DASHBOARD
// ==========================================

class DashboardScreen extends StatelessWidget {
  final void Function(int) onJumpTab;

  const DashboardScreen({super.key, required this.onJumpTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final session = SessionScope.of(context);
    final pct = (app.overallProgress * 100).round();
    final lastPair = app.lastSubTopicId != null
        ? app.findSubTopicById(app.lastSubTopicId!)
        : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Hero Banner with Active Batch Pill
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
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                                'WELCOME, ${session.displayName.toUpperCase()}',
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'UGC NET Home Science',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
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
                          width: 52,
                          height: 52,
                          child: CircularProgressIndicator(
                            value: app.overallProgress,
                            strokeWidth: 5,
                            backgroundColor: Colors.white24,
                            color: Colors.amberAccent,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Tappable Active Batch Switch Pill
                InkWell(
                  onTap: () => session.clearBatchForSwitch(),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.school_rounded,
                          color: Colors.amberAccent,
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Active Batch: ${session.selectedBatchTitle ?? ""}  •  Switch',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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

        const SizedBox(height: 14),
        _ExamCountdownCard(app: app),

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
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: lastPair.$1.color.withAlpha(90)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: lastPair.$1.color,
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CONTINUE STUDYING • ${lastPair.$1.romanNumeral.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: lastPair.$1.color,
                          ),
                        ),
                        Text(
                          '${lastPair.$2.code} ${lastPair.$2.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF3A1C33),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: lastPair.$1.color,
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 12),
        BloomScaleTap(
          onTap: () => Navigator.push(
            context,
            FloralPageRoute(page: const DailyQuizScreen()),
          ),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: app.isDailyQuizDoneToday
                    ? [const Color(0xFF2E7D32), const Color(0xFF00897B)]
                    : [const Color(0xFF7E57C2), const Color(0xFFD81B60)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: Colors.white24,
                  child: Icon(
                    app.isDailyQuizDoneToday
                        ? Icons.verified_rounded
                        : Icons.bolt_rounded,
                    color: Colors.amberAccent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.isDailyQuizDoneToday
                            ? 'Daily Sprint Completed ✨'
                            : 'Daily 5-Question Sprint',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                      Text(
                        app.isDailyQuizDoneToday
                            ? 'Tap anytime to practice again!'
                            : 'Fresh mixed MCQs across all 10 units',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),
        const Text(
          'Your Study Studio',
          style: TextStyle(
            fontSize: 16.5,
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
              title: '10 Syllabus Units',
              subtitle: 'Videos & HTML Notes',
              icon: Icons.auto_stories_rounded,
              color: const Color(0xFFC2185B),
              onTap: () => onJumpTab(1),
            ),
            _StudioTile(
              title: 'Special Test Series',
              subtitle: 'HTML Guides & PDFs',
              icon: Icons.workspace_premium_rounded,
              color: const Color(0xFF880E4F),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const SpecialTestSeriesStoreScreen()),
              ),
            ),
            _StudioTile(
              title: 'JRF Analytics',
              subtitle: '${app.attempts.length} Mocks Analyzed',
              icon: Icons.insights_rounded,
              color: const Color(0xFF5E35B1),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const PerformanceAnalyticsScreen()),
              ),
            ),
            _StudioTile(
              title: 'Focus Pomodoro',
              subtitle: '25-Min Study Timer',
              icon: Icons.spa_rounded,
              color: const Color(0xFF00897B),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const PomodoroFocusScreen()),
              ),
            ),
            _StudioTile(
              title: 'Mistake Notebook',
              subtitle: '${app.mistakeQuestionIds.length} Weak Questions',
              icon: Icons.edit_note_rounded,
              color: const Color(0xFF8E24AA),
              onTap: () => onJumpTab(3),
            ),
            _StudioTile(
              title: 'Ask Simmee Ma\'am',
              subtitle: 'Doubt Solving Room',
              icon: Icons.question_answer_rounded,
              color: const Color(0xFFD81B60),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const AskDoubtScreen()),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Explore Units (I – X)',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3A1C33),
              ),
            ),
            TextButton(
              onPressed: () => onJumpTab(1),
              child: const Text('All 10 Units →'),
            ),
          ],
        ),
        ...app.units.take(3).toList().asMap().entries.map((entry) {
          final unit = entry.value;
          return PetalEntrance(
            index: entry.key + 1,
            child: _UnitTileCard(
              unit: unit,
              progress: app.unitProgress(unit),
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: UnitSubtopicsScreen(unit: unit)),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ExamCountdownCard extends StatelessWidget {
  final StudyAppController app;
  const _ExamCountdownCard({required this.app});

  @override
  Widget build(BuildContext context) {
    final d = app.targetExamDate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF48FB1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFC2185B), Color(0xFF8E24AA)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '${app.daysUntilExam}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'DAYS LEFT',
                  style: TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 8.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Target UGC NET Exam Date',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: Color(0xFF3A1C33),
                  ),
                ),
                Text(
                  'Goal: ${d.day}/${d.month}/${d.year} • Tap calendar to adjust',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.edit_calendar_rounded,
              color: Color(0xFFC2185B),
            ),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: app.targetExamDate,
                firstDate: DateTime.now(),
                lastDate: DateTime(2030, 12, 31),
              );
              if (picked != null) await app.setTargetExamDate(picked);
            },
          ),
        ],
      ),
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

// ==========================================
// PAGE 2: 10 SYLLABUS UNITS & SUBTOPICS
// ==========================================

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key});

  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = app.units.where((u) {
      final q = _search.toLowerCase();
      return u.title.toLowerCase().contains(q) ||
          u.romanNumeral.toLowerCase().contains(q) ||
          u.subTopics.any((s) => s.title.toLowerCase().contains(q));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'Search 10 units or topics (e.g., HACCP, Piaget)...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFF3D1E0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFF3D1E0)),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            itemCount: list.length,
            itemBuilder: (_, idx) {
              final unit = list[idx];
              return PetalEntrance(
                index: idx,
                child: _UnitTileCard(
                  unit: unit,
                  progress: app.unitProgress(unit),
                  onTap: () => Navigator.push(
                    context,
                    FloralPageRoute(page: UnitSubtopicsScreen(unit: unit)),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _UnitTileCard extends StatelessWidget {
  final SyllabusUnit unit;
  final double progress;
  final VoidCallback onTap;

  const _UnitTileCard({
    required this.unit,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return BloomScaleTap(
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Hero(
                tag: 'unit_icon_${unit.unitNumber}',
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [unit.color, unit.color.withAlpha(185)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(unit.icon, color: Colors.white, size: 26),
                ),
              ),
              const SizedBox(width: 14),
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
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unit.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: Color(0xFF3A1C33),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${unit.subTopics.length} Subtopics • ${unit.totalVideos} Videos • HTML Notes',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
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

class UnitSubtopicsScreen extends StatelessWidget {
  final SyllabusUnit unit;

  const UnitSubtopicsScreen({super.key, required this.unit});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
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
            label: const Text('Unit Mock', style: TextStyle(color: Colors.white)),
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
                          unit.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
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
                  const SizedBox(height: 6),
                  Text(
                    '${unit.subTopics.length} Subtopics • ${unit.totalVideos} Video Lectures',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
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
                                  sub.title,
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
                            '🎬 ${sub.videos.length} Videos  •  📄 HTML Notes  •  🃏 ${sub.flashcards.length} Cards  •  📝 ${sub.pyqQuestions.length} PYQs',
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
    );
  }
}

// ==========================================
// PAGE 3: PRACTICE HUB & PAGE 4: MY SPACE
// ==========================================

class PracticeHubScreen extends StatelessWidget {
  const PracticeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: Color(0xFFC2185B),
              indicatorColor: Color(0xFFC2185B),
              tabs: [
                Tab(icon: Icon(Icons.quiz_rounded), text: 'Mock Tests'),
                Tab(icon: Icon(Icons.history_edu_rounded), text: 'All PYQs'),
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
                        child: const Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white24,
                              child: Icon(
                                Icons.emoji_events_rounded,
                                color: Colors.amberAccent,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Full Paper 2 Grand Mock',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'Mixed questions across all 10 Units',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.play_arrow_rounded, color: Colors.white),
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
                            '${u.romanNumeral}: ${u.shortTitle}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('$count NTA Practice Questions'),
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
                            child: const Text('Start'),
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
    final savedPairs = <(SyllabusUnit, SubTopic)>[];
    for (final u in app.units) {
      for (final s in u.subTopics) {
        if (app.isBookmarked(s.id)) savedPairs.add((u, s));
      }
    }
    final mistakes = app.allMistakeQuestions;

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
                Tab(text: 'Mistakes (${mistakes.length})'),
                Tab(text: 'Saved (${savedPairs.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                mistakes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 52,
                                color: Colors.pink.shade200,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No mistakes logged yet! 🌸',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Wrong Mock or PYQ answers auto-save here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      )
                    : PyqTab(
                        questions: mistakes,
                        accentColor: const Color(0xFF8E24AA),
                        isMistakeMode: true,
                      ),
                savedPairs.isEmpty
                    ? const Center(
                        child: Text('Bookmark any topic to find it here ✨'),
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
                                pair.$2.title,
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// DAILY SPRINT, GRAND MOCK, ANALYTICS, DOUBTS & POMODORO
// ==========================================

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
          title: 'Today\'s Mixed Home Science Sprint',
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
          title: 'UGC NET Paper 2 Grand Mock (All 10 Units)',
        ),
      ),
    );
  }
}

class PerformanceAnalyticsScreen extends StatelessWidget {
  const PerformanceAnalyticsScreen({super.key});

  String _readiness(double acc, int count) {
    if (count == 0) return 'Complete a mock to unlock your JRF Score!';
    if (acc >= 0.80) return 'JRF Topper Contender 🏆';
    if (acc >= 0.65) return 'NET Qualified Zone ✨';
    if (acc >= 0.45) return 'Rising Scholar 🌸';
    return 'Foundation Building Stage 🌱';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final accPct = (app.overallAccuracy * 100).round();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: const Text('Performance Analytics'),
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
              child: Column(
                children: [
                  const Text(
                    'JRF READINESS REPORT',
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 11.5,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _readiness(app.overallAccuracy, app.attempts.length),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatPill(label: 'Accuracy', value: '$accPct%'),
                      _StatPill(label: 'Mocks', value: '${app.attempts.length}'),
                      _StatPill(
                        label: 'Speed',
                        value: '${app.avgSecondsPerQuestion}s/Q',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Unit-Wise Strength Analysis (I – X)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...app.units.map((u) {
              final acc = app.accuracyForUnit(u.unitNumber);
              final prog = app.unitProgress(u);
              final isWeak = acc != null && acc < 0.6;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${u.romanNumeral}: ${u.shortTitle}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            isWeak
                                ? 'Needs Revision'
                                : (acc != null
                                    ? '${(acc * 100).round()}% Mock'
                                    : '${(prog * 100).round()}% Done'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isWeak ? Colors.red : u.color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SmoothProgressBar(
                        value: acc ?? prog,
                        color: isWeak ? Colors.redAccent : u.color,
                        height: 7,
                      ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }
}

class AskDoubtScreen extends StatefulWidget {
  const AskDoubtScreen({super.key});

  @override
  State<AskDoubtScreen> createState() => _AskDoubtScreenState();
}

class _AskDoubtScreenState extends State<AskDoubtScreen> {
  final _ctrl = TextEditingController();
  String _selectedTopic = 'Unit I: Food Science & FSM';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final topics =
        app.units.map((u) => '${u.romanNumeral}: ${u.shortTitle}').toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: const Text('Ask Simmee Ma\'am'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Stuck on a Concept or PYQ? 🌸',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF880E4F),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedTopic,
                      decoration: InputDecoration(
                        labelText: 'Select Unit',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: topics
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedTopic = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _ctrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Write your doubt clearly here...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFC2185B),
                        ),
                        onPressed: () {
                          final text = _ctrl.text.trim();
                          if (text.isEmpty) return;
                          app.addDoubt(_selectedTopic, text);
                          Clipboard.setData(
                            ClipboardData(text: '[$_selectedTopic] Doubt: $text'),
                          );
                          _ctrl.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Saved & copied! Paste it in Simmee Ma\'am\'s Telegram / YouTube group.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Save & Copy for Simmee Ma\'am'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'My Saved Doubts (${app.doubts.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...app.doubts.asMap().entries.map((e) {
              final d = e.value;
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
                    onPressed: () => app.removeDoubt(e.key),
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: const Text('Focus Study Timer'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isBreak
                    ? 'Take a Deep Breath & Hydrate ☕'
                    : 'Deep Focus Mode • JRF Goal 🌸',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF9C1B56),
                ),
              ),
              const SizedBox(height: 28),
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
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('25 Min Study'),
                    selected: !_isBreak,
                    onSelected: (_) => _reset(false),
                  ),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('5 Min Break'),
                    selected: _isBreak,
                    onSelected: (_) => _reset(true),
                  ),
                ],
              ),
              const SizedBox(height: 22),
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
                label: Text(_running ? 'Pause Session' : 'Start Focus Session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
