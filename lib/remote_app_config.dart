import 'dart:convert';
import 'pilot_backend.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _decodeCfgBg(String body) =>
    jsonDecode(body) as Map<String, dynamic>;

Color parseHexColor(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length != 6 && clean.length != 8) return fallback;
  final val = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
  return val != null ? Color(val) : fallback;
}

class CustomTabItem {
  final String id, titleEn, titleHi, iconKey, contentEn, contentHi;

  const CustomTabItem({
    required this.id,
    required this.titleEn,
    required this.titleHi,
    required this.iconKey,
    required this.contentEn,
    required this.contentHi,
  });

  String titleFor(bool hi) =>
      (hi && titleHi.trim().isNotEmpty) ? titleHi : titleEn;

  String contentFor(bool hi) =>
      (hi && contentHi.trim().isNotEmpty) ? contentHi : contentEn;

  IconData get iconData {
    switch (iconKey) {
      case 'book':
        return Icons.menu_book_rounded;
      case 'campaign':
        return Icons.campaign_rounded;
      case 'video':
        return Icons.ondemand_video_rounded;
      case 'quiz':
        return Icons.quiz_rounded;
      case 'calendar':
        return Icons.calendar_month_rounded;
      case 'gift':
        return Icons.card_giftcard_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleEn': titleEn,
        'titleHi': titleHi,
        'iconKey': iconKey,
        'contentEn': contentEn,
        'contentHi': contentHi,
      };

  factory CustomTabItem.fromJson(Map<String, dynamic> j) => CustomTabItem(
        id: j['id']?.toString() ?? UniqueKey().toString(),
        titleEn: j['titleEn'] ?? 'New Tab',
        titleHi: j['titleHi'] ?? j['titleEn'] ?? 'नया टैब',
        iconKey: j['iconKey'] ?? 'star',
        contentEn: j['contentEn'] ?? '<p>Content coming soon.</p>',
        contentHi: j['contentHi'] ?? j['contentEn'] ?? '',
      );
}

class RemoteAppConfig {
  final String primaryHex, secondaryHex, bgHex, fontStyle;
  final double fontScale;
  final String appNameEn, appNameHi, announcementEn, announcementHi;
  final String tabHomeEn, tabHomeHi, tabCutoffEn, tabCutoffHi;
  final String tabPracticeEn, tabPracticeHi, tabSeriesEn, tabSeriesHi;
  final String upiId, doubtApiUrl, latestAppVersion, updateUrl;
  final bool showCutoffTab, showBouncingEmojis;
  final List<CustomTabItem> customTabs;

  const RemoteAppConfig({
    this.primaryHex = '#C2185B',
    this.secondaryHex = '#7E57C2',
    this.bgHex = '#FDF7FA',
    this.fontStyle = 'default',
    this.fontScale = 1.0,
    this.appNameEn = 'Home Science with Simmee',
    this.appNameHi = 'होम साइंस विद सिम्मी',
    this.announcementEn = '',
    this.announcementHi = '',
    this.tabHomeEn = 'Home',
    this.tabHomeHi = 'होम',
    this.tabCutoffEn = 'Cut-Off',
    this.tabCutoffHi = 'कट-ऑफ',
    this.tabPracticeEn = 'Practice',
    this.tabPracticeHi = 'अभ्यास',
    this.tabSeriesEn = 'Test Series',
    this.tabSeriesHi = 'टेस्ट सीरीज़',
    this.upiId = 'simmee@upi',
    this.doubtApiUrl = PilotBackend.endpoint,
    this.latestAppVersion = '6.2',
    this.updateUrl =
        'https://github.com/homesciencewithsimmee/homesci-bloom/releases',
    this.showCutoffTab = true,
    this.showBouncingEmojis = true,
    this.customTabs = const [],
  });

  Color get primaryColor =>
      parseHexColor(primaryHex, const Color(0xFFC2185B));
  Color get secondaryColor =>
      parseHexColor(secondaryHex, const Color(0xFF7E57C2));
  Color get bgColor => parseHexColor(bgHex, const Color(0xFFFDF7FA));

  String? get fontFamily {
    if (fontStyle == 'serif') return 'serif';
    if (fontStyle == 'monospace') return 'monospace';
    return null;
  }

  String appName(bool hi) => hi ? appNameHi : appNameEn;
  String announcement(bool hi) =>
      (hi && announcementHi.trim().isNotEmpty) ? announcementHi : announcementEn;

  Map<String, dynamic> toJson() => {
        'primaryHex': primaryHex,
        'secondaryHex': secondaryHex,
        'bgHex': bgHex,
        'fontStyle': fontStyle,
        'fontScale': fontScale,
        'appNameEn': appNameEn,
        'appNameHi': appNameHi,
        'announcementEn': announcementEn,
        'announcementHi': announcementHi,
        'tabHomeEn': tabHomeEn,
        'tabHomeHi': tabHomeHi,
        'tabCutoffEn': tabCutoffEn,
        'tabCutoffHi': tabCutoffHi,
        'tabPracticeEn': tabPracticeEn,
        'tabPracticeHi': tabPracticeHi,
        'tabSeriesEn': tabSeriesEn,
        'tabSeriesHi': tabSeriesHi,
        'upiId': upiId,
        'doubtApiUrl': doubtApiUrl,
        'latestAppVersion': latestAppVersion,
        'updateUrl': updateUrl,
        'showCutoffTab': showCutoffTab,
        'showBouncingEmojis': showBouncingEmojis,
        'customTabs': customTabs.map((e) => e.toJson()).toList(),
      };

  factory RemoteAppConfig.fromJson(Map<String, dynamic> j) => RemoteAppConfig(
        primaryHex: j['primaryHex'] ?? '#C2185B',
        secondaryHex: j['secondaryHex'] ?? '#7E57C2',
        bgHex: j['bgHex'] ?? '#FDF7FA',
        fontStyle: j['fontStyle'] ?? 'default',
        fontScale:
            ((j['fontScale'] ?? 1.0) as num).toDouble().clamp(0.85, 1.25),
        appNameEn: j['appNameEn'] ?? 'Home Science with Simmee',
        appNameHi: j['appNameHi'] ?? 'होम साइंस विद सिम्मी',
        announcementEn: j['announcementEn'] ?? '',
        announcementHi: j['announcementHi'] ?? '',
        tabHomeEn: j['tabHomeEn'] ?? 'Home',
        tabHomeHi: j['tabHomeHi'] ?? 'होम',
        tabCutoffEn: j['tabCutoffEn'] ?? 'Cut-Off',
        tabCutoffHi: j['tabCutoffHi'] ?? 'कट-ऑफ',
        tabPracticeEn: j['tabPracticeEn'] ?? 'Practice',
        tabPracticeHi: j['tabPracticeHi'] ?? 'अभ्यास',
        tabSeriesEn: j['tabSeriesEn'] ?? 'Test Series',
        tabSeriesHi: j['tabSeriesHi'] ?? 'टेस्ट सीरीज़',
        upiId: j['upiId'] ?? 'simmee@upi',
        doubtApiUrl: PilotBackend.endpoint,
        latestAppVersion: (j['latestAppVersion'] ?? '6.2').toString(),
        updateUrl: (j['updateUrl'] ??
                'https://github.com/homesciencewithsimmee/homesci-bloom/releases')
            .toString(),
        showCutoffTab: j['showCutoffTab'] ?? true,
        showBouncingEmojis: j['showBouncingEmojis'] ?? true,
        customTabs: (j['customTabs'] as List? ?? [])
            .map((e) => CustomTabItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class RemoteConfigController extends ChangeNotifier {
  static const _cacheKey = 'simmee_cached_app_config_v1';
  static const _liveUrl =
      'https://raw.githubusercontent.com/homesciencewithsimmee/homesci-bloom/main/syllabus_content.json';

  RemoteAppConfig _config = const RemoteAppConfig();
  RemoteAppConfig get config => _config;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _config = RemoteAppConfig.fromJson(jsonDecode(raw));
        notifyListeners();
      } catch (_) {}
    }
  }

  Future<void> syncFromCloud() async {
    try {
      final res = await http
          .get(
            Uri.parse('$_liveUrl?v=${DateTime.now().millisecondsSinceEpoch}'),
            headers: const {'Cache-Control': 'no-cache'},
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      final decoded = await compute(_decodeCfgBg, res.body);
      final cfgMap = decoded['appConfig'];
      if (cfgMap is Map<String, dynamic>) {
        _config = RemoteAppConfig.fromJson(cfgMap);
        notifyListeners();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(cfgMap));
      }
    } catch (_) {}
  }
}

class ConfigScope extends InheritedNotifier<RemoteConfigController> {
  const ConfigScope({
    super.key,
    required RemoteConfigController controller,
    required super.child,
  }) : super(notifier: controller);

  static RemoteAppConfig of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ConfigScope>();
    return scope?.notifier?.config ?? const RemoteAppConfig();
  }

  static RemoteConfigController controllerOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ConfigScope>();
    assert(scope != null, 'No ConfigScope found');
    return scope!.notifier!;
  }
}
