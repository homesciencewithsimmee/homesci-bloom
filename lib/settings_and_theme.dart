import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'remote_app_config.dart';

// ==========================================
// NIGHT STUDY DARK PLUM THEME CONTROLLER
// ==========================================

class ThemeModeController extends ChangeNotifier {
  static const _darkKey = 'simmee_night_dark_mode';
  bool _isDark = false;

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _isDark = p.getBool(_darkKey) ?? false;
    notifyListeners();
  }

  Future<void> toggleDark(bool val) async {
    _isDark = val;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_darkKey, val);
  }

  static ThemeData buildLightTheme(RemoteAppConfig cfg) => ThemeData(
        fontFamily: cfg.fontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cfg.primaryColor,
          primary: cfg.primaryColor,
          secondary: cfg.secondaryColor,
          surface: cfg.bgColor,
          brightness: Brightness.light,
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
      );

  /// Soothing Midnight Plum Night-Study Theme (Zero eye glare at 11 PM!)
  static ThemeData buildDarkTheme(RemoteAppConfig cfg) => ThemeData(
        fontFamily: cfg.fontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cfg.primaryColor,
          primary: const Color(0xFFF48FB1),
          secondary: const Color(0xFFCE93D8),
          surface: const Color(0xFF170F1A),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF170F1A),
        cardTheme: CardThemeData(
          color: const Color(0xFF241729),
          surfaceTintColor: const Color(0xFF241729),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF42284C), width: 1),
          ),
        ),
      );
}

class ThemeModeScope extends InheritedNotifier<ThemeModeController> {
  const ThemeModeScope({
    super.key,
    required ThemeModeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeModeController of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(s != null, 'No ThemeModeScope found');
    return s!.notifier!;
  }
}

// ==========================================
// ENHANCED PLAY-STORE COMPLIANT SETTINGS SCREEN
// ==========================================

class EnhancedSettingsScreen extends StatelessWidget {
  static const _privacyUrl =
      'https://homesciencewithsimmee.github.io/homesci-bloom/privacy.html';

  const EnhancedSettingsScreen({super.key});

  Future<void> _confirmDeleteAccount(BuildContext context, bool hi) async {
    final session = SessionScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(hi ? 'इस खाते का स्थानीय डेटा हटाएं?' : 'Clear study data on this phone?'),
        content: Text(
          hi
              ? 'यह आपके फ़ोन से आपकी सभी पढ़ाई की प्रगति, मॉक स्कोर, सेव टॉपिक्स और लॉगिन डेटा को स्थायी रूप से हटा देगा।'
              : 'Removes this account’s study records from this phone and signs you out. Other accounts and online records are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(hi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(hi ? 'स्थायी रूप से हटाएं' : 'Delete Permanently'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final email = session.userGmail;
    if (email == null) return;
    final encoded = Uri.encodeComponent(email);
    for (final key in prefs.getKeys().where((k) => k.startsWith('study_v3:$encoded:') || k.startsWith('session_v3:$encoded:') || k == 'simmee_order_history_v1_$encoded' || k == 'premium_v3:$encoded').toList()) { await prefs.remove(key); }
    await session.logout();
    if (context.mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hi ? 'स्थानीय डेटा हटाया गया। सर्वर रिकॉर्ड सुरक्षित हैं।' : 'Study data cleared on this phone. Online records are kept.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final themeCtrl = ThemeModeScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = session.isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('settings', hi)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Language Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t('app_language', hi),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('English')),
                            selected: !hi,
                            onSelected: (_) => session.setLanguage(false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('हिंदी (Hindi)')),
                            selected: hi,
                            onSelected: (_) => session.setLanguage(true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Night Study Dark Mode Card
            Card(
              child: SwitchListTile(
                secondary: const Icon(
                  Icons.dark_mode_rounded,
                  color: Color(0xFF9C27B0),
                ),
                title: Text(
                  hi ? 'नाइट स्टडी डार्क मोड 🌙' : 'Night Study Dark Mode 🌙',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  hi
                      ? 'रात की पढ़ाई के लिए आँखों को आरामदायक थीम'
                      : 'Soothing midnight-plum theme for late-night study',
                ),
                value: themeCtrl.isDark,
                onChanged: (v) => themeCtrl.toggleDark(v),
              ),
            ),
            const SizedBox(height: 10),

            // Study & Share Tools
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.share_rounded,
                      color: Color(0xFFC2185B),
                    ),
                    title: Text(
                      hi ? 'दोस्तों के साथ ऐप शेयर करें 🌸' : 'Share App with Friends 🌸',
                    ),
                    subtitle: Text(
                      hi ? 'UGC NET होम साइंस की तैयारी साथ करें' : 'Copy invite message for WhatsApp / Telegram',
                    ),
                    onTap: () {
                      final invite =
                          '🌸 Prepare for UGC NET Home Science (Paper II) with Simmee Ma\'am!\n'
                          '13 Units, Bilingual English & Hindi Notes, Mock Tests, PYQs & 24/7 Doubt Solver!\n'
                          'Download Home Science with Simmee: https://github.com/homesciencewithsimmee/homesci-bloom/releases';
                      Clipboard.setData(ClipboardData(text: invite));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            hi
                                ? 'शेयर संदेश कॉपी हो गया! WhatsApp पर पेस्ट करें ✨'
                                : 'Invite link copied! Paste in WhatsApp or Telegram ✨',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.notifications_active_rounded,
                      color: Color(0xFF7E57C2),
                    ),
                    title: Text(
                      hi
                          ? 'प्रेरणादायक नोटिफिकेशन (हर 4 घंटे)'
                          : 'Motivational Quotes (Every 4 Hours)',
                    ),
                    subtitle: Text(
                      hi ? 'सुबह 6:00 से रात 12:00 बजे तक' : '6:00 AM to 12:00 Midnight',
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await MotivationNotificationService.scheduleDailyQuotes(
                          isHindi: hi,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Motivational quotes active ✨'),
                            ),
                          );
                        }
                      },
                      child: Text(hi ? 'सक्रिय' : 'Enable'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Legal, Play Store Compliance & Account Controls
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_rounded, color: Color(0xFF00897B)),
                    title: Text(hi ? 'गोपनीयता नीति (Privacy Policy)' : 'Privacy Policy'),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => launchUrl(
                      Uri.parse(_privacyUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.fact_check_rounded),
                    title: Text(AppStrings.t('blueprint', hi)),
                    onTap: () => Navigator.push(
                      context,
                      FloralPageRoute(page: const ExamBlueprintScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Colors.orange),
                    title: Text(AppStrings.t('sign_out', hi)),
                    subtitle: Text(session.userGmail ?? ''),
                    onTap: () {
                      Navigator.pop(context);
                      session.logout();
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_rounded, color: Colors.red),
                    title: Text(
                      hi ? 'मेरा स्थानीय डेटा हटाएं' : 'Clear Study Data on This Phone',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => _confirmDeleteAccount(context, hi),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
