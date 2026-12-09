import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'pilot_backend.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';
import 'premium_store.dart';
import 'remote_app_config.dart';
import 'student_extra_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  final configController = RemoteConfigController();
  final appController = StudyAppController();
  final sessionController = UserSessionController();
  final billingController = PremiumBillingController();
  sessionController.onAccountChanged = (email) async {
    await appController.loadForAccount(email);
    // Start content refresh as soon as the stored account is verified. Let it
    // continue if the floral startup screen reaches its short waiting budget.
    final refresh=email==null?null:appController.syncFromCloud();
    await billingController.init();
    if(refresh!=null)await refresh.timeout(const Duration(seconds:10),onTimeout:()=> 'Refreshing study content');
  };

  await configController.load();
  await appController.load();
  PilotBackend.onSessionInvalidated = () { sessionController.sessionInvalidated(); };
  await billingController.init();

  // Auto-sync latest Design, Tabs, Videos, Notes, PYQs & Mocks on every launch!
  configController.syncFromCloud();
  // Authenticated study sync begins in onAccountChanged, not before restore.
  MotivationNotificationService.scheduleDailyQuotes(
    isHindi: sessionController.isHindi,
  );

  runApp(
    ConfigScope(
      controller: configController,
      child: BillingScope(
        controller: billingController,
        child: SessionScope(
          controller: sessionController,
          child: AppScope(
            controller: appController,
            child: const HomeScienceWithSimmeeApp(),
          ),
        ),
      ),
    ),
  );
}

class HomeScienceWithSimmeeApp extends StatelessWidget {
  const HomeScienceWithSimmeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final session = SessionScope.of(context);
    return MaterialApp(
      key: ValueKey(session.userGmail ?? 'signed-out'),
      title: cfg.appNameEn,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const FluentScrollBehavior(),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(cfg.fontScale)),
          child: child!,
        );
      },
      theme: ThemeData(
        fontFamily: cfg.fontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cfg.primaryColor,
          primary: cfg.primaryColor,
          secondary: cfg.secondaryColor,
          surface: cfg.bgColor,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: cfg.bgColor,
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cfg.primaryColor.withAlpha(50), width: 1),
          ),
        ),
      ),
      home: const RootFlowGate(),
    );
  }
}

class RootFlowGate extends StatefulWidget {
  const RootFlowGate({super.key});
  @override
  State<RootFlowGate> createState() => _RootFlowGateState();
}
class _RootFlowGateState extends State<RootFlowGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final session = SessionScope.of(context);
      session.startOnce();
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    Widget screen;
    String keyName;

    if (session.initializing) {
      screen = const BloomLoadingScreen();
      keyName = 'restoring';
    } else if (session.restoreFailed) {
      screen = Scaffold(body: Center(child: Padding(padding:const EdgeInsets.all(24),child:
        Column(mainAxisSize:MainAxisSize.min,children:[
          const Text('We couldn’t open your study space. Check your internet connection and try again.'),
          const SizedBox(height:12),
          FilledButton(onPressed:session.load,child:const Text('Try again')),
          TextButton(onPressed:session.logout,child:const Text('Sign out')),
        ]))));
      keyName = 'restore-error';
    } else if (!session.isLoggedIn) {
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
// DYNAMIC MAIN SHELL (OBEYS TEACHER'S COLORS, TAB NAMES & CUSTOM TABS!)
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
    if (state == AppLifecycleState.paused) {
      final hi = SessionScope.of(context).isHindi;
      MotivationNotificationService.scheduleDailyQuotes(isHindi: hi);
    }
    if (state == AppLifecycleState.resumed) {
      ConfigScope.controllerOf(context).syncFromCloud();
      AppScope.of(context).syncFromCloud();
      final billing = BillingScope.of(context);
      billing.syncPacksFromCloud();
      final ses = SessionScope.of(context);
      if (ses.isLoggedIn && ses.userGmail != null) {
        billing.refreshEntitlements(email:ses.userGmail!,name:ses.displayName,batch:ses.selectedBatchTitle??'');
      }
    }
  }

  void _goTo(int idx) => setState(() => _tab = idx);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    // Build dynamic tab list from Teacher's remote config
    final pages = <Widget>[];
    final titles = <String>[];
    final navItems = <NavigationDestination>[];

    pages.add(DashboardScreen(onJumpTab: _goTo));
    titles.add(cfg.appName(hi));
    navItems.add(
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded, color: cfg.primaryColor),
        label: hi ? cfg.tabHomeHi : cfg.tabHomeEn,
      ),
    );

    if (cfg.showCutoffTab) {
      pages.add(CutoffScreen(isHindi: hi));
      titles.add(AppStrings.t('cutoffs_title', hi));
      navItems.add(
        NavigationDestination(
          icon: const Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart_rounded, color: cfg.primaryColor),
          label: hi ? cfg.tabCutoffHi : cfg.tabCutoffEn,
        ),
      );
    }

    pages.add(const PracticeHubScreen());
    titles.add(hi ? cfg.tabPracticeHi : cfg.tabPracticeEn);
    navItems.add(
      NavigationDestination(
        icon: const Icon(Icons.quiz_outlined),
        selectedIcon: Icon(Icons.quiz_rounded, color: cfg.primaryColor),
        label: hi ? cfg.tabPracticeHi : cfg.tabPracticeEn,
      ),
    );

    pages.add(const SpecialTestSeriesStoreScreen(embedded: true));
    titles.add(AppStrings.t('premium_series', hi));
    navItems.add(
      NavigationDestination(
        icon: const Icon(Icons.workspace_premium_outlined),
        selectedIcon:
            Icon(Icons.workspace_premium_rounded, color: cfg.primaryColor),
        label: hi ? cfg.tabSeriesHi : cfg.tabSeriesEn,
      ),
    );

    // Add Teacher's Custom Tabs directly into Bottom Bar (up to 5 total tabs; extras appear in Drawer!)
    for (final ct in cfg.customTabs) {
      if (navItems.length < 5) {
        pages.add(CustomRemoteTabPage(tab: ct));
        titles.add(ct.titleFor(hi));
        navItems.add(
          NavigationDestination(
            icon: Icon(ct.iconData),
            selectedIcon: Icon(ct.iconData, color: cfg.primaryColor),
            label: ct.titleFor(hi),
          ),
        );
      }
    }

    final safeTab = _tab.clamp(0, pages.length - 1);

    return PopScope(
      canPop: safeTab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && safeTab != 0) _goTo(0);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: cfg.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            titles[safeTab],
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
        drawer: _SimmeeDrawer(onSelectTab: _goTo, seriesTabIdx: cfg.showCutoffTab ? 3 : 2),
        body: FluidTabTransition(activeIndex: safeTab, child: pages[safeTab]),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Colors.white,
          indicatorColor: cfg.primaryColor.withAlpha(35),
          selectedIndex: safeTab,
          onDestinationSelected: _goTo,
          destinations: navItems,
        ),
      ),
    );
  }
}

class _SimmeeDrawer extends StatelessWidget {
  final void Function(int) onSelectTab;
  final int seriesTabIdx;

  const _SimmeeDrawer({
    required this.onSelectTab,
    required this.seriesTabIdx,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final session = SessionScope.of(context);
    final billing = BillingScope.of(context);
    final hi = session.isHindi;

    return Drawer(
      backgroundColor: cfg.bgColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cfg.primaryColor, cfg.secondaryColor],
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
                  cfg.appName(hi),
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
          ...cfg.customTabs.map(
            (ct) => ListTile(
              leading: Icon(ct.iconData, color: cfg.primaryColor),
              title: Text(ct.titleFor(hi)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  FloralPageRoute(
                    page: CustomRemoteTabPage(tab: ct, standalone: true),
                  ),
                );
              },
            ),
          ),
          ListTile(
            leading: Icon(Icons.settings_rounded, color: cfg.primaryColor),
            title: Text(AppStrings.t('settings', hi)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const SettingsScreen()),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.swap_horiz_rounded, color: cfg.secondaryColor),
            title: Text(AppStrings.t('switch_batch', hi)),
            onTap: () {
              Navigator.pop(context);
              session.clearBatchForSwitch();
            },
          ),
          ListTile(
            leading: Icon(Icons.workspace_premium_rounded, color: cfg.primaryColor),
            title: Text(AppStrings.t('premium_series', hi)),
            onTap: () {
              Navigator.pop(context);
              onSelectTab(seriesTabIdx);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note_rounded, color: Color(0xFF8E24AA)),
            title: Text(AppStrings.t('mistakes', hi)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                FloralPageRoute(page: const SavedAndMistakesScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud_sync_rounded, color: Color(0xFF00897B)),
            title: Text(AppStrings.t('sync_now', hi)),
            onTap: () async {
              Navigator.pop(context);
              await ConfigScope.controllerOf(context).syncFromCloud();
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
// HOME PAGE (LIVE ANNOUNCEMENT + EXPLORE ALL 13 UNITS + STUDY STUDIO)
// ==========================================

class DashboardScreen extends StatelessWidget {
  final void Function(int) onJumpTab;
  const DashboardScreen({super.key, required this.onJumpTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final session = SessionScope.of(context);
    final hi = session.isHindi;
    final pct = (app.overallProgress * 100).round();
    final ann = cfg.announcement(hi).trim();
    final lastPair = app.lastSubTopicId != null
        ? app.findSubTopicById(app.lastSubTopicId!)
        : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Live Teacher Announcement Banner (shows whenever you type one in Simmee Teacher!)
        if (ann.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.shade400),
            ),
            child: Row(
              children: [
                const Icon(Icons.campaign_rounded, color: Color(0xFFC2185B)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ann,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF4E342E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        PetalEntrance(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cfg.primaryColor, cfg.secondaryColor],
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
                color: cfg.primaryColor.withAlpha(18),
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
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, size: 14, color: lastPair.$1.color),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 18),
        Text(
          AppStrings.t('explore_units', hi),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
        Text(
          AppStrings.t('study_studio', hi),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
              color: cfg.primaryColor,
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
              title: AppStrings.t('premium_series', hi),
              subtitle: AppStrings.t('premium_sub', hi),
              icon: Icons.workspace_premium_rounded,
              color: cfg.secondaryColor,
              onTap: () => onJumpTab(cfg.showCutoffTab ? 3 : 2),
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
              onTap: () => Navigator.push(
                context,
                FloralPageRoute(page: const SavedAndMistakesScreen()),
              ),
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
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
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

class PracticeHubScreen extends StatelessWidget {
  const PracticeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              labelColor: cfg.primaryColor,
              indicatorColor: cfg.primaryColor,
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
                          gradient: LinearGradient(
                            colors: [cfg.primaryColor, cfg.secondaryColor],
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
                            const Icon(Icons.play_arrow_rounded, color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                    ...app.units.map((u) {
                      final count =
                          uniquePracticeQuestions(u.subTopics.expand((s) => s.mockQuestions)).length;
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
                          subtitle: Text(hi ? '$count प्रश्न' : '$count Questions'),
                          trailing: FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: u.color),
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
                  questions: uniquePracticeQuestions(app.units
                      .expand((u) => u.subTopics)
                      .expand((s) => s.pyqQuestions)),
                  accentColor: cfg.primaryColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
