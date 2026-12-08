import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'animations.dart';
import 'auth_and_batch_screens.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';
import 'remote_app_config.dart';

// Current Student App Version (increase when releasing a major new APK/Play Store build)
const String kCurrentStudentAppVersion = '6.2';

// ==========================================
// 1. GLOBAL SEARCH ACROSS ALL 13 UNITS & 59 TOPICS (EN + HINDI)
// ==========================================

class GlobalSyllabusSearchScreen extends StatefulWidget {
  const GlobalSyllabusSearchScreen({super.key});

  @override
  State<GlobalSyllabusSearchScreen> createState() =>
      _GlobalSyllabusSearchScreenState();
}

class _GlobalSyllabusSearchScreenState
    extends State<GlobalSyllabusSearchScreen> {
  final _ctrl = TextEditingController();
  String _query = '';

  static const _quickTags = [
    'HACCP',
    'Nutrition',
    'Textiles',
    'Fashion',
    'Research',
    'Communication',
    'Consumer',
    'Child',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;
    final q = _query.trim().toLowerCase();

    final matches = <(SyllabusUnit, SubTopic)>[];
    if (q.isNotEmpty) {
      for (final u in app.units) {
        for (final s in u.subTopics) {
          final hay =
              '${u.romanNumeral} ${u.title} ${u.titleHi} ${s.code} ${s.title} ${s.titleHi ?? ""} ${s.description}'
                  .toLowerCase();
          if (hay.contains(q)) matches.add((u, s));
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          cursorColor: Colors.amberAccent,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: hi
                ? 'यूनिट या टॉपिक खोजें (जैसे HACCP, शोध)...'
                : 'Search any topic (e.g., HACCP, Textiles)...',
            hintStyle: const TextStyle(color: Colors.white70, fontSize: 14.5),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _ctrl.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: q.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hi ? 'लोकप्रिय खोजें 🔍' : 'Quick Topic Searches 🔍',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickTags
                          .map(
                            (tag) => ActionChip(
                              label: Text(tag),
                              onPressed: () {
                                _ctrl.text = tag;
                                setState(() => _query = tag);
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              )
            : matches.isEmpty
                ? Center(
                    child: Text(
                      hi
                          ? '"$_query" के लिए कोई टॉपिक नहीं मिला 🌸'
                          : 'No topics found for "$_query" 🌸',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: matches.length,
                    itemBuilder: (_, i) {
                      final (unit, sub) = matches[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: unit.color,
                            child: Text(
                              sub.code,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            sub.titleFor(hi),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${unit.romanNumeral} • ${sub.description}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.play_circle_fill_rounded,
                            color: unit.color,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            FloralPageRoute(
                              page: LecturePlayerScreen(
                                unit: unit,
                                subTopic: sub,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

// ==========================================
// 2. GENTLE OFFLINE MODE BANNER (PURE DART — ZERO EXTRA PACKAGES!)
// ==========================================

class OfflineModeBanner extends StatefulWidget {
  const OfflineModeBanner({super.key});

  @override
  State<OfflineModeBanner> createState() => _OfflineModeBannerState();
}

class _OfflineModeBannerState extends State<OfflineModeBanner> {
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _checkInternet();
  }

  Future<void> _checkInternet() async {
    try {
      final res = await InternetAddress.lookup('dns.google')
          .timeout(const Duration(seconds: 4));
      final online = res.isNotEmpty && res.first.rawAddress.isNotEmpty;
      if (mounted && _isOffline == online) {
        setState(() => _isOffline = !online);
      }
    } catch (_) {
      if (mounted && !_isOffline) setState(() => _isOffline = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOffline) return const SizedBox.shrink();
    final hi = SessionScope.of(context).isHindi;
    return Container(
      width: double.infinity,
      color: const Color(0xFFFFF3E0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 16, color: Color(0xFFE65100)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hi
                  ? 'ऑफ़लाइन मोड — सेव नोट्स व मॉक काम करेंगे! वीडियो के लिए इंटरनेट ऑन करें।'
                  : 'Offline Mode — Saved Notes & Mocks work! Turn on internet for Videos.',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFBF360C),
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: _checkInternet,
            child: Text(hi ? 'पुनः जांचें' : 'Retry'),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. REMOTE IN-APP UPDATE POPUP CHECKER
// ==========================================

class AppUpdateHelper {
  static bool _checkedThisSession = false;

  static bool _isNewerVersion(String remote, String current) {
    final r = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final c = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = r.length > c.length ? r.length : c.length;
    for (int i = 0; i < len; i++) {
      final rv = i < r.length ? r[i] : 0;
      final cv = i < c.length ? c[i] : 0;
      if (rv > cv) return true;
      if (rv < cv) return false;
    }
    return false;
  }

  static void checkAndShow(
    BuildContext context, {
    required String remoteLatestVersion,
    required String updateUrl,
    required bool isHindi,
  }) {
    if (_checkedThisSession || remoteLatestVersion.trim().isEmpty) return;
    if (!_isNewerVersion(remoteLatestVersion.trim(), kCurrentStudentAppVersion)) {
      return;
    }
    _checkedThisSession = true;
    final link = updateUrl.trim().isNotEmpty
        ? updateUrl.trim()
        : 'https://github.com/homesciencewithsimmee/homesci-bloom/releases';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isHindi ? '✨ नया अपडेट उपलब्ध है!' : '✨ New App Update Available!',
        ),
        content: Text(
          isHindi
              ? 'Home Science with Simmee का नया वर्ज़न (v$remoteLatestVersion) आ गया है। बेहतर अनुभव के लिए अभी अपडेट करें 🌸'
              : 'Version v$remoteLatestVersion of Home Science with Simmee is ready with new features & improvements 🌸',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHindi ? 'बाद में' : 'Later'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.system_update_rounded, size: 17),
            label: Text(isHindi ? 'अभी अपडेट करें' : 'Update Now'),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 4. SMART 5-STAR RATE-US PROMPT (ONLY ON HIGH MOCK SCORES >= 70%!)
// ==========================================

class SmartRatePrompt {
  static const _key = 'simmee_rate_prompt_done_v1';

  static Future<void> maybeShowAfterGoodScore(
    BuildContext context, {
    required int accuracyPercent,
    required String storeUrl,
    required bool isHindi,
  }) async {
    if (accuracyPercent < 70) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_key) == true) return;
    await prefs.setBool(_key, true);
    if (!context.mounted) return;

    final link = storeUrl.trim().isNotEmpty
        ? storeUrl.trim()
        : 'https://play.google.com/store/apps/details?id=com.homescibloom.homesci_bloom_net';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isHindi ? '🎉 शानदार स्कोर ($accuracyPercent%)!' : '🎉 Amazing Score ($accuracyPercent%)!',
        ),
        content: Text(
          isHindi
              ? 'क्या आपको Home Science with Simmee पसंद आ रहा है? सिम्मी मैम को 5★ रेटिंग देकर हमारा उत्साह बढ़ाएं! 🌸'
              : 'Loving Home Science with Simmee? Support Simmee Ma\'am by leaving a quick 5★ rating! 🌸',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHindi ? 'बाद में' : 'Maybe Later'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC2185B),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.star_rounded, color: Colors.amberAccent, size: 18),
            label: Text(isHindi ? '5★ रेट करें' : 'Rate 5★ 🌸'),
          ),
        ],
      ),
    );
  }
}
