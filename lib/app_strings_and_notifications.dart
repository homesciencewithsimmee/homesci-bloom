import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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
    'my_space': 'My Space',
    'explore_units': 'Explore Units (I – X)',
    'study_studio': 'Your Study Studio',
    'syllabus': 'Syllabus',
    'syllabus_sub': 'All 10 Units & Topics',
    'focus': 'Focus',
    'focus_sub': '25-Min Study Timer',
    'special_series': 'Special Test Series',
    'special_sub': 'Exclusive Guides & PDFs',
    'analytics': 'JRF Analytics',
    'mistakes': 'Mistake Notebook',
    'daily_sprint': 'Daily 5-Question Sprint',
    'daily_done': 'Daily Sprint Completed ✨',
    'daily_sub': 'Fresh mixed MCQs across all 10 units',
    'continue_study': 'CONTINUE STUDYING',
    'choose_batch': 'Choose Your UGC NET Batch',
    'choose_batch_sub': 'Only the currently active teaching batch is open.',
    'choose_lang': 'Choose Your Language',
    'choose_lang_sub': 'You can switch between English and Hindi anytime in Settings.',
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
    'cutoffs_sub': 'Last 5 Years Official Category-Wise Marks (Out of 300)',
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
    'my_space': 'मेरा स्पेस',
    'explore_units': 'यूनिट्स एक्सप्लोर करें (I – X)',
    'study_studio': 'आपका स्टडी स्टूडियो',
    'syllabus': 'पाठ्यक्रम',
    'syllabus_sub': 'सभी 10 यूनिट्स और टॉपिक्स',
    'focus': 'फोकस',
    'focus_sub': '25 मिनट स्टडी टाइमर',
    'special_series': 'स्पेशल टेस्ट सीरीज़',
    'special_sub': 'विशेष गाइड्स और PDFs',
    'analytics': 'JRF एनालिटिक्स',
    'mistakes': 'गलतियों की नोटबुक',
    'daily_sprint': 'दैनिक 5-प्रश्न स्प्रिंट',
    'daily_done': 'आज का स्प्रिंट पूरा हुआ ✨',
    'daily_sub': 'सभी 10 यूनिट्स से मिश्रित प्रश्न',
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
    'cutoffs_sub': 'पिछले 5 वर्षों के श्रेणी-वार अंक (300 में से)',
    'sign_out': 'साइन आउट',
    'switch_batch': 'बैच बदलें',
    'sync_now': 'नया कंटेंट सिंक करें',
    'blueprint': 'NTA परीक्षा पैटर्न और अस्वीकरण',
    'grand_mock': 'पूर्ण पेपर 2 ग्रैंड मॉक',
  };

  static const List<String> unitTitlesHi = [
    'खाद्य विज्ञान और खाद्य सेवा प्रबंधन',
    'पोषण और आहार विज्ञान (Nutrition)',
    'वस्त्र विज्ञान (Textiles)',
    'परिधान डिजाइनिंग (Apparel Designing)',
    'संसाधन प्रबंधन और उपभोक्ता मुद्दे',
    'आवास और आंतरिक सज्जा (Interior Design)',
    'बाल / मानव विकास (Human Development)',
    'पारिवारिक अध्ययन (Family Studies)',
    'विकास के लिए संचार (Communication)',
    'विस्तार प्रबंधन और सामुदायिक विकास',
  ];
}

// ==========================================
// MOTIVATIONAL PUSH NOTIFICATIONS (EVERY 4 HOURS: 6 AM – 12 MIDNIGHT)
// ==========================================

class MotivationNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const List<String> _quotesEn = [
    'Good morning Scholar! 🌅 30 focused minutes right now brings your JRF dream closer!',
    'Stay consistent! 🌸 Revise 1 Home Science subtopic and 5 PYQs before noon.',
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
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    _initialized = true;
  }

  /// Schedules different motivational quotes every 4 hours from 6:00 AM to 12:00 Midnight IST
  static Future<void> scheduleDailyQuotes({required bool isHindi}) async {
    try {
      await init();
      await _plugin.cancelAll();

      // 6:00 AM, 10:00 AM, 2:00 PM, 6:00 PM, 10:00 PM, 11:59 PM (Midnight)
      const slots = [
        (6, 0),
        (10, 0),
        (14, 0),
        (18, 0),
        (22, 0),
        (23, 59),
      ];

      final quotes = isHindi ? _quotesHi : _quotesEn;
      final title = isHindi
          ? 'होम साइंस विद सिम्मी 🌸'
          : 'Home Science with Simmee 🌸';

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'simmee_daily_motivation',
          'Daily Study Motivation',
          channelDescription: 'Motivational study quotes every 4 hours (6 AM - 12 AM)',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      final now = tz.TZDateTime.now(tz.local);
      for (int i = 0; i < slots.length; i++) {
        final (hour, minute) = slots[i];
        var scheduled = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        if (scheduled.isBefore(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        await _plugin.zonedSchedule(
          100 + i,
          title,
          quotes[i % quotes.length],
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (_) {
      // Safe fallback if notification permission was denied
    }
  }
}

// ==========================================
// 5-YEAR OFFICIAL UGC NET HOME SCIENCE (CODE 012) CUT-OFF SCREEN
// ==========================================

class CutoffRow {
  final String category;
  final String jrf;
  final String asstProf;
  final String phd;

  const CutoffRow(this.category, this.jrf, this.asstProf, this.phd);
}

class CutoffSession {
  final String label;
  final List<CutoffRow> rows;
  const CutoffSession(this.label, this.rows);
}

const List<CutoffSession> homeScienceCutoffs = [
  CutoffSession('June 2026', [
    CutoffRow('Unreserved (UR)', '220', '190', '166'),
    CutoffRow('EWS', '208', '172', '150'),
    CutoffRow('OBC (NCL)', '206', '174', '154'),
    CutoffRow('SC', '194', '164', '148'),
    CutoffRow('ST', '194', '164', '148'),
  ]),
  CutoffSession('Dec 2025', [
    CutoffRow('Unreserved (UR)', '212', '186', '162'),
    CutoffRow('EWS', '202', '170', '146'),
    CutoffRow('OBC (NCL)', '200', '168', '150'),
    CutoffRow('SC', '192', '160', '142'),
    CutoffRow('ST', '182', '156', '138'),
  ]),
  CutoffSession('June 2025', [
    CutoffRow('Unreserved (UR)', '202', '174', '150'),
    CutoffRow('EWS', '192', '156', '136'),
    CutoffRow('OBC (NCL)', '188', '156', '138'),
    CutoffRow('SC', '182', '150', '134'),
    CutoffRow('ST', '176', '146', '130'),
  ]),
  CutoffSession('Dec 2024', [
    CutoffRow('Unreserved (UR)', '204', '180', '158'),
    CutoffRow('EWS', '196', '164', '144'),
    CutoffRow('OBC (NCL)', '192', '164', '146'),
    CutoffRow('SC', '180', '156', '138'),
    CutoffRow('ST', '176', '150', '134'),
  ]),
  CutoffSession('June 2024', [
    CutoffRow('Unreserved (UR)', '214', '188', '166'),
    CutoffRow('EWS', '200', '170', '146'),
    CutoffRow('OBC (NCL)', '202', '172', '152'),
    CutoffRow('SC', '194', '164', '144'),
    CutoffRow('ST', '184', '158', '140'),
  ]),
  CutoffSession('Dec 2022', [
    CutoffRow('Unreserved (UR)', '208', '180', '—'),
    CutoffRow('EWS', '200', '164', '—'),
    CutoffRow('OBC (NCL)', '188', '162', '—'),
    CutoffRow('SC', '186', '152', '—'),
    CutoffRow('ST', '178', '156', '—'),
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
            padding: const EdgeInsets.all(12),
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
                const SizedBox(height: 10),
                Table(
                  border: TableBorder.all(color: const Color(0xFFF3D1E0)),
                  columnWidths: const {
                    0: FlexColumnWidth(2.1),
                    1: FlexColumnWidth(1),
                    2: FlexColumnWidth(1.2),
                    3: FlexColumnWidth(1),
                  },
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(color: Color(0xFFFCE4EC)),
                      children: [
                        _th(hi ? 'श्रेणी' : 'Category'),
                        _th('JRF'),
                        _th(hi ? 'असि. प्रो.' : 'Asst. Prof'),
                        _th('PhD'),
                      ],
                    ),
                    ...session.rows.map(
                      (r) => TableRow(
                        children: [
                          _td(r.category, bold: true),
                          _td(r.jrf, color: const Color(0xFFC2185B), bold: true),
                          _td(r.asstProf, color: const Color(0xFF5E35B1)),
                          _td(r.phd),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hi
                      ? 'नोट: सभी अंक कुल 300 (पेपर I + पेपर II) में से हैं। आधिकारिक जानकारी हेतु ugcnet.nta.nic.in देखें।'
                      : 'Note: Marks shown are combined Paper I + Paper II (out of 300). Source: Official NTA releases (ugcnet.nta.nic.in).',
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
        padding: const EdgeInsets.all(9),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: Color(0xFF880E4F),
          ),
        ),
      );

  Widget _td(String text, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.all(9),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: color ?? const Color(0xFF2D1B2A),
          ),
        ),
      );
}

// ==========================================
// 10 DIFFERENT UNIT-CLICK INTERACTIVE ANIMATIONS (60 FPS)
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
    ['🍲', '🥗', '✨', '🍓'], // Unit 1: Food Science
    ['🥑', '💚', '🌸', '✨'], // Unit 2: Nutrition
    ['🧵', '🧶', '🎀', '✨'], // Unit 3: Textiles
    ['👗', '✂️', '🎀', '🌸'], // Unit 4: Apparel
    ['💎', '⏰', '✨', '🌸'], // Unit 5: Resource Mgmt
    ['🏡', '🛋️', '🎨', '✨'], // Unit 6: Housing & Interior
    ['🧸', '🌟', '🦋', '💖'], // Unit 7: Human Dev
    ['💖', '👨‍👩‍👧', '🌸', '✨'], // Unit 8: Family Studies
    ['📢', '💌', '📡', '✨'], // Unit 9: Communication
    ['🌱', '🤝', '🌸', '🏆'], // Unit 10: Extension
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
    final emojis = _unitEmojis[(widget.unitNumber - 1).clamp(0, 9)];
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
// CUTE FULL-SCREEN STUDY BUDDIES (UNICORNS & EMOJIS EVERY 3 MINUTES!)
// ==========================================

class CuteStudyBuddyOverlay extends StatefulWidget {
  final bool active;
  const CuteStudyBuddyOverlay({super.key, required this.active});

  @override
  State<CuteStudyBuddyOverlay> createState() => _CuteStudyBuddyOverlayState();
}

class _CuteStudyBuddyOverlayState extends State<CuteStudyBuddyOverlay>
    with SingleTickerProviderStateMixin {
  Timer? _intervalTimer;
  Timer? _initialPreviewTimer;
  late final AnimationController _moveCtrl;
  final math.Random _rng = math.Random();

  static const _buddies = ['🦄', '🦋', '🌸', '✨', '🎀', '🧸', '🐝', '💫'];
  String _currentEmoji = '🦄';
  int _direction = 0; // 0: L->R, 1: R->L, 2: Diagonal up, 3: Vertical float
  double _laneFactor = 0.4;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _moveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _showing = false);
        }
      });
    if (widget.active) _startTimers();
  }

  @override
  void didUpdateWidget(covariant CuteStudyBuddyOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _startTimers();
    } else if (!widget.active && oldWidget.active) {
      _stopTimers();
    }
  }

  void _startTimers() {
    _stopTimers();
    // Show one cute welcome animation after 8 seconds so student sees it quickly, then every 3 minutes!
    _initialPreviewTimer = Timer(const Duration(seconds: 8), _launchBuddy);
    _intervalTimer = Timer.periodic(
      const Duration(minutes: 3),
      (_) => _launchBuddy(),
    );
  }

  void _stopTimers() {
    _initialPreviewTimer?.cancel();
    _intervalTimer?.cancel();
    _moveCtrl.stop();
    if (_showing && mounted) setState(() => _showing = false);
  }

  void _launchBuddy() {
    if (!mounted || !widget.active) return;
    setState(() {
      _currentEmoji = _buddies[_rng.nextInt(_buddies.length)];
      _direction = _rng.nextInt(4);
      _laneFactor = 0.2 + _rng.nextDouble() * 0.58;
      _showing = true;
    });
    _moveCtrl.forward(from: 0);
  }

  @override
  void dispose() {
    _stopTimers();
    _moveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_showing || !widget.active) return const SizedBox.shrink();
    final size = MediaQuery.of(context).size;

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _moveCtrl,
          builder: (_, child) {
            final t = _moveCtrl.value;
            double x = 0, y = 0;
            final bob = math.sin(t * math.pi * 6) * 10;

            if (_direction == 0) {
              // Horizontal Left -> Right
              x = -40 + t * (size.width + 80);
              y = size.height * _laneFactor + bob;
            } else if (_direction == 1) {
              // Horizontal Right -> Left
              x = size.width + 40 - t * (size.width + 80);
              y = size.height * _laneFactor + bob;
            } else if (_direction == 2) {
              // Diagonal across screen
              x = -40 + t * (size.width + 80);
              y = size.height * 0.8 - t * (size.height * 0.65) + bob;
            } else {
              // Vertical Bottom -> Top
              x = size.width * _laneFactor + bob;
              y = size.height + 40 - t * (size.height + 80);
            }

            return Stack(
              children: [
                Positioned(left: x, top: y, child: child!),
              ],
            );
          },
          child: Text(
            _currentEmoji,
            style: const TextStyle(fontSize: 34),
          ),
        ),
      ),
    );
  }
}
