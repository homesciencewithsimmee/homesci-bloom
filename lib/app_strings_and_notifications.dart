import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

// ==========================================
// FULL APP BILINGUAL ENGINE (ENGLISH & HINDI)
// ==========================================

class AppStrings {
  static String t(String key, bool isHi) {
    final map = isHi ? _hi : _en;
    return map[key] ?? _en[key] ?? key;
  }

  static const Map<String, String> _en = {
    'app_name': 'Home Science with Simmee',
    'home': 'Home',
    'cutoff': 'Cut-Off',
    'practice': 'Practice',
    'test_series_tab': 'Test Series',
    'explore_units': 'Explore Units (01 – 13)',
    'study_studio': 'Your Study Studio',
    'syllabus': 'Syllabus',
    'syllabus_sub': 'All 13 Units & 59 Topics',
    'focus': 'Focus',
    'focus_sub': '25-Min Study Timer',
    'premium_series': 'Premium Test Series',
    'premium_sub': 'Exclusive Tests & PDFs',
    'analytics': 'JRF Analytics',
    'mistakes': 'Mistake Notebook',
    'daily_sprint': 'Daily 5-Question Sprint',
    'daily_done': 'Daily Sprint Completed ✨',
    'daily_sub': 'Fresh mixed MCQs across all 13 units',
    'continue_study': 'CONTINUE STUDYING',
    'choose_batch': 'Choose Your UGC NET Batch',
    'choose_batch_sub': 'Only the currently active teaching batch is open.',
    'choose_lang': 'Choose Your Language',
    'choose_lang_sub':
        'You can switch between English and Hindi anytime in Settings.',
    'continue_google': 'Continue with Google',
    'notes': 'Notes',
    'pyqs': 'PYQs',
    'mock': 'Mock',
    'ask_doubt': 'Ask a Doubt',
    'full_screen': 'Full Screen',
    'exit_full': 'Exit Full Screen',
    'settings': 'Settings',
    'app_language': 'App Language',
    'buy': 'Buy',
    'cutoffs_title': 'UGC NET Home Science Cut-Offs',
    'cutoffs_sub': 'Last 5 Years Official Category-Wise Marks (JRF & AP)',
    'sign_out': 'Sign Out',
    'switch_batch': 'Switch Batch',
    'sync_now': 'Sync Latest Content',
    'blueprint': 'NTA Blueprint & Disclaimer',
    'grand_mock': 'Full Paper 2 Grand Mock',
  };

  static const Map<String, String> _hi = {
    'app_name': 'होम साइंस विद सिम्मी',
    'home': 'होम',
    'cutoff': 'कट-ऑफ',
    'practice': 'अभ्यास',
    'test_series_tab': 'टेस्ट सीरीज़',
    'explore_units': 'यूनिट्स एक्सप्लोर करें (01 – 13)',
    'study_studio': 'आपका स्टडी स्टूडियो',
    'syllabus': 'पाठ्यक्रम',
    'syllabus_sub': 'सभी 13 यूनिट्स और 59 टॉपिक्स',
    'focus': 'फोकस',
    'focus_sub': '25 मिनट स्टडी टाइमर',
    'premium_series': 'प्रीमियम टेस्ट सीरीज़',
    'premium_sub': 'विशेष टेस्ट और PDFs',
    'analytics': 'JRF एनालिटिक्स',
    'mistakes': 'गलतियों की नोटबुक',
    'daily_sprint': 'दैनिक 5-प्रश्न स्प्रिंट',
    'daily_done': 'आज का स्प्रिंट पूरा हुआ ✨',
    'daily_sub': 'सभी 13 यूनिट्स से मिश्रित प्रश्न',
    'continue_study': 'पढ़ाई जारी रखें',
    'choose_batch': 'अपना UGC NET बैच चुनें',
    'choose_batch_sub': 'केवल वर्तमान में सक्रिय शिक्षण बैच ही खुला है।',
    'choose_lang': 'अपनी भाषा चुनें',
    'choose_lang_sub': 'आप सेटिंग्स में कभी भी अंग्रेज़ी और हिंदी बदल सकते हैं।',
    'continue_google': 'Google से जारी रखें',
    'notes': 'नोट्स',
    'pyqs': 'पिछले प्रश्न',
    'mock': 'मॉक टेस्ट',
    'ask_doubt': 'संदेह पूछें (Ask a Doubt)',
    'full_screen': 'फुल स्क्रीन',
    'exit_full': 'फुल स्क्रीन बंद करें',
    'settings': 'सेटिंग्स',
    'app_language': 'ऐप की भाषा',
    'buy': 'खरीदें',
    'cutoffs_title': 'UGC NET होम साइंस कट-ऑफ',
    'cutoffs_sub': 'पिछले 5 वर्षों के श्रेणी-वार अंक (JRF व असिस्टेंट प्रोफेसर)',
    'sign_out': 'साइन आउट',
    'switch_batch': 'बैच बदलें',
    'sync_now': 'नया कंटेंट सिंक करें',
    'blueprint': 'NTA परीक्षा पैटर्न और अस्वीकरण',
    'grand_mock': 'पूर्ण पेपर 2 ग्रैंड मॉक',
  };
}

// ==========================================
// MOTIVATIONAL PUSH NOTIFICATIONS (EVERY 4 HOURS: 6 AM – 12 MIDNIGHT)
// ==========================================

class MotivationNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static const _enabledKey = 'simmee_reminders_opt_in_v2';
  static Future<void> _queue = Future<void>.value();
  static final ValueNotifier<String?> error = ValueNotifier(null);

  static Future<T> _serialized<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then<void>((_) {}, onError: (Object e, StackTrace s) {});
    return result;
  }

  static const List<String> _quotesEn = [
    'Good morning Scholar! 🌅 30 focused minutes right now brings your JRF dream closer!',
    'Stay consistent! 🌸 Revise 1 Home Science topic and 5 PYQs before noon.',
    'Mid-day boost! ✨ Every top JRF ranker revised their weak units daily.',
    'Evening study check! 📚 Open your Notes & test yourself with a quick Mock.',
    'Night revision magic! 🌙 Review your Mistake Notebook for 10 minutes before sleep.',
    'Midnight promise! 💫 Tomorrow is another step toward UGC NET JRF success. Rest well!',
  ];

  static const List<String> _quotesHi = [
    'सुप्रभात स्कॉलर! 🌅 अभी 30 मिनट की पढ़ाई आपके JRF सपने को करीब लाती है!',
    'निरंतरता ही सफलता है! 🌸 आज 1 होम साइंस टॉपिक और 5 PYQs ज़रूर दोहराएं।',
    'दोपहर की प्रेरणा! ✨ हर JRF टॉपर रोज़ अपने कमज़ोर यूनिट्स का अभ्यास करता है।',
    'शाम का अभ्यास समय! 📚 अपने नोट्स खोलें और एक छोटा मॉक टेस्ट दें।',
    'रात का रिवीज़न! 🌙 सोने से पहले 10 मिनट अपनी गलतियों की नोटबुक देखें।',
    'शुभ रात्रि! 💫 कल फिर UGC NET JRF की ओर एक नया कदम बढ़ाएंगे!',
  ];

  static Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    // Explicit India study schedule. Device timezone selection is not yet supported.
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    const settings = InitializationSettings(android: AndroidInitializationSettings('ic_launcher'));
    if (await _plugin.initialize(settings) != true) {
      throw StateError('Notification initialization failed.');
    }
    _initialized = true;
  }

  static Future<void> _cancelOwn() async {
    for (var id = 100; id <= 105; id++) { await _plugin.cancel(id); }
  }

  static Future<bool> isEnabled() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_enabledKey) != true) return false;
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (await android?.areNotificationsEnabled() != true) return false;
    final pending = await _plugin.pendingNotificationRequests();
    final ids = pending.map((r) => r.id).toSet();
    return [100,101,102,103].every(ids.contains);
  }

  // Migration removes only this feature's legacy notification IDs. No startup permission request.
  static Future<void> cleanLegacyReminders() => _serialized(() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_enabledKey) != true) {
        await init();
        await _cancelOwn();
      }
    } catch (_) { error.value = 'Could not check old reminders. Open notification settings.'; }
  });

  static Future<bool> setEnabled(bool enabled, {required bool isHindi}) =>
    _serialized(() async {
      try {
        error.value = null;
        final p = await SharedPreferences.getInstance();
        await init();
        if (!enabled) {
          if (!await p.setBool(_enabledKey, false)) throw StateError('Preference write failed.');
          await _cancelOwn();
          return true;
        }
        final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        if (android == null || await android.requestNotificationsPermission() != true ||
            await android.areNotificationsEnabled() != true) {
          throw StateError('Notifications not permitted.');
        }
        await _schedule(isHindi);
        if (!await p.setBool(_enabledKey, true)) throw StateError('Preference write failed.');
        return true;
      } catch (_) {
        error.value = enabled ? 'Reminders could not be enabled. Check Android permissions.' :
          'Reminders could not be fully disabled. Check Android settings.';
        if (enabled) {
          try { await _cancelOwn(); final p = await SharedPreferences.getInstance(); await p.setBool(_enabledKey, false); } catch (_) {}
        }
        return false;
      }
    });

  static Future<void> scheduleDailyQuotes({required bool isHindi}) => _serialized(() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_enabledKey) != true) return;
      await init();
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (await android?.areNotificationsEnabled() != true) throw StateError('Permission unavailable.');
      await _schedule(isHindi);
      error.value = null;
    } catch (_) { error.value = 'Could not refresh study reminders.'; }
  });

  static Future<void> _schedule(bool isHindi) async {
    await _cancelOwn();
    const hours = [6, 10, 14, 18];
    final quotes = isHindi ? _quotesHi : _quotesEn;
    final now = tz.TZDateTime.now(tz.local);
    const details = NotificationDetails(android: AndroidNotificationDetails(
      'simmee_daily_motivation', 'Daily Study Motivation',
      channelDescription: 'Optional study reminders at 6 AM, 10 AM, 2 PM and 6 PM India time',
      importance: Importance.defaultImportance, priority: Priority.defaultPriority));
    for (var i = 0; i < hours.length; i++) {
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hours[i]);
      if (!scheduled.isAfter(now)) {
        scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day + 1, hours[i]);
      }
      await _plugin.zonedSchedule(100 + i, isHindi ? 'होम साइंस विद सिम्मी 🌸' : 'Home Science with Simmee 🌸',
        quotes[i], scheduled, details, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time);
    }
    final pending = await _plugin.pendingNotificationRequests();
    if (![100,101,102,103].every((id) => pending.any((r) => r.id == id))) {
      throw StateError('Schedule incomplete.');
    }
  }
}

class MotivationReminderSetting extends StatefulWidget {
  final bool isHindi;
  const MotivationReminderSetting({super.key, required this.isHindi});
  @override
  State<MotivationReminderSetting> createState() => _MotivationReminderSettingState();
}

class _MotivationReminderSettingState extends State<MotivationReminderSetting> with WidgetsBindingObserver {
  bool _enabled = false, _busy = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) _refresh();
  }
  Future<void> _refresh() async {
    try { final enabled = await MotivationNotificationService.isEnabled();
      if (mounted) setState(() => _enabled = enabled);
    } catch (_) { if (mounted) setState(() => _enabled = false); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _change(bool value) async {
    setState(() => _busy = true);
    final ok = await MotivationNotificationService.setEnabled(value, isHindi: widget.isHindi);
    await _refresh();
    if (mounted && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        MotivationNotificationService.error.value ?? 'Reminder settings could not be saved.')));
    }
  }
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: MotivationNotificationService.error,
    builder: (_, error, __) => SwitchListTile(
      secondary: const Icon(Icons.notifications_active_outlined),
      title: Text(widget.isHindi ? 'अध्ययन अनुस्मारक' : 'Study reminders'),
      subtitle: Text(error ?? (widget.isHindi ? 'सुबह 6, 10, दोपहर 2 और शाम 6 बजे (IST)' : '6 AM, 10 AM, 2 PM, 6 PM (India time)')),
      value: _enabled, onChanged: _busy ? null : _change));
}

// ==========================================
// EXACT 5-YEAR UGC NET HOME SCIENCE CUT-OFF TABLE (FROM YOUR IMAGE!)
// ==========================================

class CutoffRow {
  final String category;
  final String jrf;
  final String ap;

  const CutoffRow(this.category, this.jrf, this.ap);
}

class CutoffSession {
  final String label;
  final List<CutoffRow> rows;
  const CutoffSession(this.label, this.rows);
}

const List<CutoffSession> homeScienceCutoffs = [
  CutoffSession('2026', [
    CutoffRow('UR', '220', '190'),
    CutoffRow('EWS', '208', '172'),
    CutoffRow('OBC-NCL', '206', '174'),
    CutoffRow('SC', '194', '164'),
    CutoffRow('ST', '194', '164'),
  ]),
  CutoffSession('2025', [
    CutoffRow('UR', '202', '174'),
    CutoffRow('EWS', '192', '156'),
    CutoffRow('OBC-NCL', '188', '156'),
    CutoffRow('SC', '182', '148'),
    CutoffRow('ST', '176', '146'),
  ]),
  CutoffSession('2024', [
    CutoffRow('UR', '214', '188'),
    CutoffRow('EWS', '200', '170'),
    CutoffRow('OBC-NCL', '202', '172'),
    CutoffRow('SC', '194', '164'),
    CutoffRow('ST', '186', '162'),
  ]),
  CutoffSession('Dec 2023', [
    CutoffRow('UR', '204', '178'),
    CutoffRow('EWS', '196', '158'),
    CutoffRow('OBC-NCL', '192', '164'),
    CutoffRow('SC', '180', '154'),
    CutoffRow('ST', '186', '156'),
  ]),
  CutoffSession('June 2023', [
    CutoffRow('UR', '204', '184'),
    CutoffRow('EWS', '194', '168'),
    CutoffRow('OBC-NCL', '190', '168'),
    CutoffRow('SC', '184', '160'),
    CutoffRow('ST', '182', '156'),
  ]),
  CutoffSession('Dec 2022', [
    CutoffRow('UR', '208', '180'),
    CutoffRow('EWS', '200', '164'),
    CutoffRow('OBC-NCL', '188', '162'),
    CutoffRow('SC', '186', '152'),
    CutoffRow('ST', '182', '156'),
  ]),
];

class CutoffScreen extends StatefulWidget {
  final bool isHindi;
  const CutoffScreen({super.key, required this.isHindi});

  @override
  State<CutoffScreen> createState() => _CutoffScreenState();
}

class _CutoffScreenState extends State<CutoffScreen> {
  int _selectedIdx = 0;

  @override
  Widget build(BuildContext context) {
    final session = homeScienceCutoffs[_selectedIdx];
    final hi = widget.isHindi;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF9C1B56), Color(0xFF7E57C2)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t('cutoffs_title', hi),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.t('cutoffs_sub', hi),
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: homeScienceCutoffs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final s = homeScienceCutoffs[idx];
              final sel = idx == _selectedIdx;
              return ChoiceChip(
                label: Text(
                  s.label,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: sel ? Colors.white : const Color(0xFF3A1C33),
                  ),
                ),
                selected: sel,
                selectedColor: const Color(0xFFC2185B),
                onSelected: (_) => setState(() => _selectedIdx = idx),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'UGC NET ${session.label} — Home Science (Code 012)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: Color(0xFF880E4F),
                  ),
                ),
                const SizedBox(height: 12),
                Table(
                  border: TableBorder.all(color: const Color(0xFFF3D1E0)),
                  columnWidths: const {
                    0: FlexColumnWidth(1.6),
                    1: FlexColumnWidth(1.2),
                    2: FlexColumnWidth(1.4),
                  },
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(color: Color(0xFFFCE4EC)),
                      children: [
                        _th(hi ? 'श्रेणी' : 'Category'),
                        _th('JRF'),
                        _th(hi ? 'असिस्टेंट प्रो. (AP)' : 'Assistant Prof. (AP)'),
                      ],
                    ),
                    ...session.rows.map(
                      (r) => TableRow(
                        children: [
                          _td(r.category, bold: true),
                          _td(r.jrf, color: const Color(0xFFC2185B), bold: true),
                          _td(r.ap, color: const Color(0xFF5E35B1), bold: true),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hi
                      ? 'नोट: सभी अंक कुल 300 (पेपर I + पेपर II) में से हैं।'
                      : 'Note: Cut-off marks shown are combined Paper I + Paper II (out of 300).',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _th(String text) => Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12.5,
            color: Color(0xFF880E4F),
          ),
        ),
      );

  Widget _td(String text, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: color ?? const Color(0xFF2D1B2A),
          ),
        ),
      );
}

// ==========================================
// 13 DIFFERENT UNIT-CLICK INTERACTIVE ANIMATIONS
// ==========================================

class UnitThemeBurstOverlay extends StatefulWidget {
  final int unitNumber;
  final Color color;

  const UnitThemeBurstOverlay({
    super.key,
    required this.unitNumber,
    required this.color,
  });

  @override
  State<UnitThemeBurstOverlay> createState() => _UnitThemeBurstOverlayState();
}

class _UnitThemeBurstOverlayState extends State<UnitThemeBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _done = false;

  static const List<List<String>> _unitEmojis = [
    ['🍲', '🥗', '🍓', '✨'],
    ['🧬', '🥑', '💚', '✨'],
    ['🍎', '⚖️', '🌸', '✨'],
    ['🏨', '🎓', '🏛️', '✨'],
    ['👗', '✂️', '🎀', '🌸'],
    ['🧵', '🧶', '🪡', '✨'],
    ['🎨', '🧣', '🌺', '✨'],
    ['🏡', '💎', '🛋️', '🌸'],
    ['🧸', '🦋', '💖', '🌟'],
    ['📚', '🌱', '🎓', '✨'],
    ['📢', '📡', '💌', '✨'],
    ['🤝', '💡', '🌸', '🏆'],
    ['🔬', '📊', '📝', '✨'],
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..forward().whenComplete(() {
        if (mounted) setState(() => _done = true);
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    final emojis = _unitEmojis[(widget.unitNumber - 1).clamp(0, 12)];
    final size = MediaQuery.of(context).size;

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = _ctrl.value;
            final opacity = (1.0 - t).clamp(0.0, 1.0);
            return Stack(
              children: List.generate(10, (i) {
                final angle = (i / 10) * math.pi * 2 + widget.unitNumber;
                final dist = 40 + t * (size.width * 0.42);
                final dx = size.width * 0.5 + math.cos(angle) * dist;
                final dy = size.height * 0.34 +
                    math.sin(angle) * dist * 0.7 -
                    t * 50;
                return Positioned(
                  left: dx,
                  top: dy,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: 0.8 + t * 0.5,
                      child: Text(
                        emojis[i % emojis.length],
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

// ==========================================
// BOUNCING COLORFUL FISHES & EMOJIS (NEVER LEAVE SCREEN + BURST INTO PINK HEARTS ON TOUCH!)
// ==========================================

class _BouncingBuddy {
  final int id;
  final String emoji;
  double x, y, vx, vy;
  _BouncingBuddy({
    required this.id,
    required this.emoji,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
  });
}

class _HeartBurst {
  final double cx, cy;
  double age = 0.0;
  _HeartBurst({required this.cx, required this.cy});
}

class CuteStudyBuddyOverlay extends StatefulWidget {
  final bool active;
  const CuteStudyBuddyOverlay({super.key, required this.active});

  @override
  State<CuteStudyBuddyOverlay> createState() => _CuteStudyBuddyOverlayState();
}

class _CuteStudyBuddyOverlayState extends State<CuteStudyBuddyOverlay>
    with SingleTickerProviderStateMixin {
  static const List<String> _pool = [
    '🐠', '🐟', '🐡', '🐬', '🐳', '🐙',
    '🦄', '🦋', '🌸', '🌺', '🎀', '🧸',
    '🍓', '🧁', '🐥', '🦢', '✨', '🌷', '🐝', '🍭',
  ];

  final math.Random _rng = math.Random();
  final List<_BouncingBuddy> _buddies = [];
  final List<_HeartBurst> _bursts = [];
  late final Ticker _ticker;
  Timer? _spawnTimer;
  Timer? _initialSpawnTimer;
  Duration _lastElapsed = Duration.zero;
  double _areaW = 360;
  double _areaH = 520;
  int _nextId = 1;
  bool _motionAllowed = false;
  bool get _enabled => widget.active && _motionAllowed;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final allowed = !MediaQuery.disableAnimationsOf(context) && TickerMode.of(context);
    if (allowed == _motionAllowed) return;
    _motionAllowed = allowed;
    if (_enabled) { _activate(); } else { _deactivate(); }
  }

  @override
  void didUpdateWidget(covariant CuteStudyBuddyOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_enabled && !oldWidget.active) {
      _activate();
    } else if (!widget.active && oldWidget.active) {
      _deactivate();
    }
  }

  void _activate() {
    _deactivate();
    _initialSpawnTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || !_enabled) return;
      _spawnBuddy();
      _spawnBuddy();
    });
    _spawnTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      if (mounted && _enabled && _buddies.length < 4) {
        _spawnBuddy();
      }
    });
    _lastElapsed = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  void _deactivate() {
    _initialSpawnTimer?.cancel();
    _spawnTimer?.cancel();
    if (_ticker.isActive) _ticker.stop();
    _buddies.clear();
    _bursts.clear();
  }

  void _spawnBuddy() {
    final maxW = math.max(120.0, _areaW - 48);
    final maxH = math.max(120.0, _areaH - 48);
    final speed = 42.0 + _rng.nextDouble() * 34.0;
    final angle = (0.35 + _rng.nextDouble() * 0.9) +
        (_rng.nextInt(4) * math.pi / 2);

    _buddies.add(
      _BouncingBuddy(
        id: _nextId++,
        emoji: _pool[_rng.nextInt(_pool.length)],
        x: 16 + _rng.nextDouble() * (maxW - 32),
        y: 16 + _rng.nextDouble() * (maxH - 32),
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
      ),
    );
  }

  void _onTick(Duration elapsed) {
    if (!mounted || !_enabled) return;
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    if (_buddies.isEmpty && _bursts.isEmpty) return;

    final maxX = math.max(40.0, _areaW - 44);
    final maxY = math.max(40.0, _areaH - 44);

    for (final b in _buddies) {
      b.x += b.vx * dt;
      b.y += b.vy * dt;

      if (b.x <= 6) {
        b.x = 6;
        b.vx = b.vx.abs();
      } else if (b.x >= maxX) {
        b.x = maxX;
        b.vx = -b.vx.abs();
      }

      if (b.y <= 6) {
        b.y = 6;
        b.vy = b.vy.abs();
      } else if (b.y >= maxY) {
        b.y = maxY;
        b.vy = -b.vy.abs();
      }
    }

    for (final h in _bursts) {
      h.age += dt;
    }
    _bursts.removeWhere((h) => h.age >= 0.85);

    setState(() {});
  }

  void _popIntoPinkHearts(_BouncingBuddy buddy) {
    if (!mounted || !_enabled) return;
    setState(() {
      if (_buddies.remove(buddy)) {
        _bursts.add(_HeartBurst(cx: buddy.x + 20, cy: buddy.y + 20));
      }
    });
  }

  @override
  void dispose() {
    _deactivate();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        _areaW = constraints.maxWidth.isFinite
            ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
        _areaH = constraints.maxHeight.isFinite
            ? constraints.maxHeight : MediaQuery.sizeOf(context).height;
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            for (final buddy in _buddies)
              Positioned(
                key: ValueKey(buddy.id),
                left: buddy.x.clamp(0.0, math.max(0.0, _areaW - 40)).toDouble(),
                top: buddy.y.clamp(0.0, math.max(0.0, _areaH - 40)).toDouble(),
                width: 40,
                height: 40,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _popIntoPinkHearts(buddy),
                  child: Center(
                    child: Text(buddy.emoji, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              ),
            for (final burst in _bursts)
              for (var i = 0; i < 8; i++)
                Positioned(
                  left: burst.cx + math.cos(i * math.pi / 4) * burst.age * 60 - 10,
                  top: burst.cy + math.sin(i * math.pi / 4) * burst.age * 60 - 10,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: (1.0 - burst.age / 0.85).clamp(0.0, 1.0).toDouble(),
                      child: const Icon(Icons.favorite, color: Colors.pink, size: 20),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
