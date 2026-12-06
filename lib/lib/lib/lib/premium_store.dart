import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';

Map<String, dynamic> _decodePaidJson(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

class InteractiveGuideModule {
  final String title;
  final String subtitle;
  final String contentEn;
  final String? contentHi;

  const InteractiveGuideModule({
    required this.title,
    required this.subtitle,
    required this.contentEn,
    this.contentHi,
  });

  factory InteractiveGuideModule.fromJson(Map<String, dynamic> j) =>
      InteractiveGuideModule(
        title: j['title'] ?? 'Special Study Guide',
        subtitle: j['subtitle'] ?? '',
        contentEn: j['htmlContent'] ?? j['contentEn'] ?? '<p>Coming soon.</p>',
        contentHi: j['htmlContentHi'] ?? j['contentHi'],
      );
}

class PdfResource {
  final String title;
  final String subtitle;
  final String pdfUrl;

  const PdfResource({
    required this.title,
    required this.subtitle,
    required this.pdfUrl,
  });

  factory PdfResource.fromJson(Map<String, dynamic> j) => PdfResource(
        title: j['title'] ?? 'PDF Resource',
        subtitle: j['subtitle'] ?? '',
        pdfUrl: j['pdfUrl'] ?? '',
      );
}

class SpecialTestPack {
  final String productId;
  final String title;
  final String subtitle;
  final int priceAmount; // In INR
  final String? badge;
  final Color accentColor;
  final List<String> highlights;
  final List<InteractiveGuideModule> guides;
  final List<PdfResource> pdfs;
  final List<QuizQuestion> exclusiveMocks;

  const SpecialTestPack({
    required this.productId,
    required this.title,
    required this.subtitle,
    required this.priceAmount,
    this.badge,
    required this.accentColor,
    required this.highlights,
    required this.guides,
    required this.pdfs,
    required this.exclusiveMocks,
  });

  String get priceLabel => '₹$priceAmount';

  SpecialTestPack copyWithCloud({
    List<InteractiveGuideModule>? guides,
    List<PdfResource>? pdfs,
    List<QuizQuestion>? exclusiveMocks,
  }) {
    return SpecialTestPack(
      productId: productId,
      title: title,
      subtitle: subtitle,
      priceAmount: priceAmount,
      badge: badge,
      accentColor: accentColor,
      highlights: highlights,
      guides: (guides != null && guides.isNotEmpty) ? guides : this.guides,
      pdfs: (pdfs != null && pdfs.isNotEmpty) ? pdfs : this.pdfs,
      exclusiveMocks: (exclusiveMocks != null && exclusiveMocks.isNotEmpty)
          ? exclusiveMocks
          : this.exclusiveMocks,
    );
  }
}

const List<SpecialTestPack> defaultSpecialPacks = [
  SpecialTestPack(
    productId: 'homesci_special_pyq_pdf',
    title: '10-Year Solved PYQ Special Pack',
    subtitle: '2015–2025 UGC NET Home Science Official Solved Papers & PDFs',
    priceAmount: 199,
    badge: 'MOST POPULAR',
    accentColor: Color(0xFFC2185B),
    highlights: [
      '20+ Official NTA Home Science Solved Papers',
      'Unit-wise segregated high-frequency repeated questions',
      'Detailed answer keys & memory shortcuts',
      'Lifetime access + Free upcoming session updates',
    ],
    guides: [],
    pdfs: [],
    exclusiveMocks: [],
  ),
  SpecialTestPack(
    productId: 'homesci_special_mock_series',
    title: 'JRF Ranker Special Mock Test Series',
    subtitle: '15 Full-Length Exam-Level Paper 2 Mock Tests & Solution Guides',
    priceAmount: 299,
    badge: 'JRF BOOSTER',
    accentColor: Color(0xFF7E57C2),
    highlights: [
      '15 NTA Pattern Full Mocks (1,500+ Expected MCQs)',
      'Focused on Match List I–II, Chronology & Assertion-Reason',
      'Downloadable Solution Booklets for every Mock Test',
      'Designed specifically to boost your score from NET to JRF',
    ],
    guides: [],
    pdfs: [],
    exclusiveMocks: [],
  ),
  SpecialTestPack(
    productId: 'homesci_complete_jrf_combo',
    title: 'Complete JRF Special Combo Pack',
    subtitle: 'Unlocks ALL 10-Year Solved PYQs + 15 JRF Special Mock Tests',
    priceAmount: 399,
    badge: 'BEST VALUE',
    accentColor: Color(0xFF880E4F),
    highlights: [
      'Unlocks ALL 10-Year Solved PYQ Papers & PDFs',
      'Unlocks ALL 15 JRF Ranker Special Mock Tests',
      'Bonus: Last-Minute Theorists, Acts & Formula Booklet',
      'One-time payment (No monthly subscription)',
    ],
    guides: [],
    pdfs: [],
    exclusiveMocks: [],
  ),
];

// ==========================================
// UPI PAYMENT REDIRECT & PACK CONTROLLER
// ==========================================

class PremiumBillingController extends ChangeNotifier {
  // Replace with your actual UPI ID (e.g., simmee.homesci@okaxis or 9876543210@ybl)
  static const String educatorUpiId = 'simmee@upi';
  static const String educatorPayeeName = 'Home Science with Simmee';

  static const _unlockedKey = 'bloom_unlocked_packs';

  List<SpecialTestPack> _packs = List.of(defaultSpecialPacks);
  final Set<String> _unlockedProductIds = {};

  List<SpecialTestPack> get packs => _packs;

  bool isPackUnlocked(String productId) {
    if (_unlockedProductIds.contains('homesci_complete_jrf_combo')) return true;
    return _unlockedProductIds.contains(productId);
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _unlockedProductIds
      ..clear()
      ..addAll(prefs.getStringList(_unlockedKey) ?? []);
    notifyListeners();
    syncPacksFromCloud();
  }

  Future<void> syncPacksFromCloud() async {
    final url = StudyAppController.remoteContentUrl;
    if (url.isEmpty) return;
    try {
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      final decoded = await compute(_decodePaidJson, res.body);
      final rawPacks = decoded['specialPacks'] as List?;
      if (rawPacks == null) return;

      final cloudMap = <String, Map<String, dynamic>>{};
      for (final item in rawPacks) {
        if (item is Map<String, dynamic> && item['productId'] != null) {
          cloudMap[item['productId']] = item;
        }
      }

      _packs = _packs.map((p) {
        final cloud = cloudMap[p.productId];
        if (cloud == null) return p;
        return p.copyWithCloud(
          guides: (cloud['htmlModules'] as List? ?? [])
              .map((h) => InteractiveGuideModule.fromJson(h))
              .toList(),
          pdfs: (cloud['pdfs'] as List? ?? [])
              .map((d) => PdfResource.fromJson(d))
              .toList(),
          exclusiveMocks: (cloud['exclusiveMocks'] as List? ?? [])
              .map((q) => QuizQuestion.fromJson(q))
              .toList(),
        );
      }).toList();
      notifyListeners();
    } catch (_) {}
  }

  /// Directly redirects the student to an installed UPI payment app (GPay, PhonePe, Paytm, BHIM)
  Future<bool> launchUpiPayment(SpecialTestPack pack) async {
    final upiUri = Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': educatorUpiId,
        'pn': educatorPayeeName,
        'tn': pack.title,
        'am': pack.priceAmount.toString(),
        'cu': 'INR',
      },
    );
    return launchUrl(upiUri, mode: LaunchMode.externalApplication);
  }
}

class BillingScope extends InheritedNotifier<PremiumBillingController> {
  const BillingScope({
    super.key,
    required PremiumBillingController controller,
    required super.child,
  }) : super(notifier: controller);

  static PremiumBillingController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<BillingScope>();
    assert(scope != null, 'No BillingScope found');
    return scope!.notifier!;
  }
}

// ==========================================
// SPECIAL TEST SERIES PAYMENT SCREEN ("Buy" BUTTON ONLY — NO FREE PREVIEWS!)
// ==========================================

class SpecialTestSeriesStoreScreen extends StatelessWidget {
  const SpecialTestSeriesStoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final billing = BillingScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF880E4F),
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('special_series', hi)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF880E4F), Color(0xFF6A1B9A)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '✨ SPECIAL JRF TEST SERIES',
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hi
                        ? 'सभी लेक्चर वीडियो, नोट्स, नियमित मॉक और PYQs बिल्कुल मुफ्त हैं!'
                        : 'All Lecture Videos, Notes, Regular Mocks & PYQs are 100% FREE!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hi
                        ? 'विशेष JRF टेस्ट सीरीज़ और PYQ पैक खरीदने के लिए नीचे Buy पर क्लिक करें।'
                        : 'Tap Buy on any Special Test Series pack to pay directly through your phone\'s UPI app.',
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...billing.packs.asMap().entries.map((entry) {
              final pack = entry.value;
              final unlocked = billing.isPackUnlocked(pack.productId);

              return PetalEntrance(
                index: entry.key,
                child: Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: unlocked
                          ? Colors.green.shade400
                          : pack.accentColor.withAlpha(90),
                      width: 1.4,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (pack.badge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: pack.accentColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  pack.badge!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: unlocked
                                    ? Colors.green.shade50
                                    : const Color(0xFFFFF0F5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                unlocked ? 'UNLOCKED ✓' : pack.priceLabel,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: unlocked
                                      ? Colors.green.shade800
                                      : pack.accentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          pack.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3A1C33),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          pack.subtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const Divider(height: 20),
                        ...pack.highlights.map(
                          (h) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 17,
                                  color: pack.accentColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    h,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: unlocked
                              ? FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.green.shade700,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                  ),
                                  onPressed: () => Navigator.push(
                                    context,
                                    FloralPageRoute(
                                      page: UnlockedPackScreen(pack: pack),
                                    ),
                                  ),
                                  icon: const Icon(Icons.auto_stories_rounded),
                                  label: Text(hi ? 'पैक खोलें' : 'Open Pack'),
                                )
                              : FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: pack.accentColor,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final opened =
                                        await billing.launchUpiPayment(pack);
                                    if (!opened && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            hi
                                                ? 'आपके फ़ोन में कोई UPI ऐप नहीं मिला (GPay / PhonePe / Paytm इंस्टॉल करें)।'
                                                : 'No UPI payment app found on this phone (install GPay, PhonePe, or Paytm).',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: Text(
                                    AppStrings.t('buy', hi),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                      ],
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

class UnlockedPackScreen extends StatelessWidget {
  final SpecialTestPack pack;
  const UnlockedPackScreen({super.key, required this.pack});

  Future<void> _openPdf(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final billing = BillingScope.of(context);
    final isCombo = pack.productId == 'homesci_complete_jrf_combo';

    final allGuides = isCombo
        ? billing.packs.expand((p) => p.guides).toList()
        : pack.guides;
    final allMocks = isCombo
        ? billing.packs.expand((p) => p.exclusiveMocks).toList()
        : pack.exclusiveMocks;
    final allPdfs = isCombo
        ? billing.packs.expand((p) => p.pdfs).toList()
        : pack.pdfs;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: pack.accentColor,
          foregroundColor: Colors.white,
          title: Text(pack.title),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.amberAccent,
            tabs: [
              Tab(text: 'Guides (${allGuides.length})'),
              Tab(text: 'Mocks (${allMocks.length})'),
              Tab(text: 'PDFs (${allPdfs.length})'),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              allGuides.isEmpty
                  ? const Center(child: Text('Study guides coming soon!'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: allGuides.length,
                      itemBuilder: (ctx, idx) {
                        final mod = allGuides[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text(
                              mod.title,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(mod.subtitle),
                            trailing: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: pack.accentColor,
                              ),
                              onPressed: () => Navigator.push(
                                ctx,
                                FloralPageRoute(
                                  page: InteractiveGuideReaderScreen(
                                    module: mod,
                                    accentColor: pack.accentColor,
                                  ),
                                ),
                              ),
                              child: const Text('Read'),
                            ),
                          ),
                        );
                      },
                    ),
              PracticeMockTab(
                questions: allMocks,
                accentColor: pack.accentColor,
                title: '${pack.title} — Special Mock',
              ),
              allPdfs.isEmpty
                  ? const Center(child: Text('No PDFs in this pack yet.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: allPdfs.length,
                      itemBuilder: (ctx, idx) {
                        final pdf = allPdfs[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text(pdf.title),
                            subtitle: Text(pdf.subtitle),
                            trailing: FilledButton(
                              onPressed: () => _openPdf(ctx, pdf.pdfUrl),
                              child: const Text('Open'),
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class InteractiveGuideReaderScreen extends StatelessWidget {
  final InteractiveGuideModule module;
  final Color accentColor;

  const InteractiveGuideReaderScreen({
    super.key,
    required this.module,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        title: Text(module.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        top: false,
        child: NotesTab(
          notesEn: module.contentEn,
          notesHi: module.contentHi ?? module.contentEn,
          accentColor: accentColor,
        ),
      ),
    );
  }
}
