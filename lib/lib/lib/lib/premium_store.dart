import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'animations.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';

Map<String, dynamic> _decodePaidJson(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

// ==========================================
// PAID SPECIAL PACKS MODELS (HTML + MOCKS + PDFS)
// ==========================================

class InteractiveHtmlModule {
  final String title;
  final String subtitle;
  final String htmlContent;

  const InteractiveHtmlModule({
    required this.title,
    required this.subtitle,
    required this.htmlContent,
  });

  factory InteractiveHtmlModule.fromJson(Map<String, dynamic> j) =>
      InteractiveHtmlModule(
        title: j['title'] ?? 'Interactive Booklet',
        subtitle: j['subtitle'] ?? '',
        htmlContent: j['htmlContent'] ?? '<p>Content coming soon.</p>',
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
  final String fallbackPriceInr;
  final String? badge;
  final Color accentColor;
  final List<String> highlights;
  final List<InteractiveHtmlModule> htmlModules;
  final List<PdfResource> pdfs;
  final List<QuizQuestion> exclusiveMocks;

  const SpecialTestPack({
    required this.productId,
    required this.title,
    required this.subtitle,
    required this.fallbackPriceInr,
    this.badge,
    required this.accentColor,
    required this.highlights,
    required this.htmlModules,
    required this.pdfs,
    required this.exclusiveMocks,
  });

  SpecialTestPack copyWithCloud({
    List<InteractiveHtmlModule>? htmlModules,
    List<PdfResource>? pdfs,
    List<QuizQuestion>? exclusiveMocks,
  }) {
    return SpecialTestPack(
      productId: productId,
      title: title,
      subtitle: subtitle,
      fallbackPriceInr: fallbackPriceInr,
      badge: badge,
      accentColor: accentColor,
      highlights: highlights,
      htmlModules: (htmlModules != null && htmlModules.isNotEmpty)
          ? htmlModules
          : this.htmlModules,
      pdfs: (pdfs != null && pdfs.isNotEmpty) ? pdfs : this.pdfs,
      exclusiveMocks: (exclusiveMocks != null && exclusiveMocks.isNotEmpty)
          ? exclusiveMocks
          : this.exclusiveMocks,
    );
  }
}

// ==========================================
// DEFAULT SPECIAL PAID PACKS
// ==========================================

const List<SpecialTestPack> defaultSpecialPacks = [
  SpecialTestPack(
    productId: 'homesci_special_pyq_pdf',
    title: '10-Year Solved PYQ Interactive Pack',
    subtitle: '2015–2025 Interactive HTML Solved Papers + Printable PDFs',
    fallbackPriceInr: '₹199',
    badge: 'MOST POPULAR',
    accentColor: Color(0xFFC2185B),
    highlights: [
      'Interactive HTML Solved PYQ Booklets (tap to reveal answers!)',
      '20+ Official NTA Home Science Papers segregated unit-wise',
      'Optional Printable PDFs included for offline revision',
      'Lifetime access + Free updates for upcoming cycles',
    ],
    htmlModules: [
      InteractiveHtmlModule(
        title: 'Interactive Solved PYQ Sampler (Tap-to-Reveal)',
        subtitle: 'Unit I–X High-Frequency Repeated Questions',
        htmlContent: '''
          <div style="background:#FFF0F5; border-left:4px solid #C2185B; padding:12px; border-radius:10px; margin-bottom:14px;">
            <strong style="color:#880E4F;">Interactive Revision Mode:</strong> Read each PYQ and tap the purple box below it to check your answer!
          </div>
          <h3 style="color:#880E4F;">Q1. (UGC NET Dec 2024)</h3>
          <p>Which Indian committee recommended the three-tier Panchayati Raj system in 1957?</p>
          <details style="background:#F3E5F5; padding:12px; border-radius:10px; margin-bottom:14px;">
            <summary style="font-weight:bold; color:#4A148C;">Tap to Reveal Answer & Explanation</summary>
            <p style="margin-top:8px;"><strong>Answer: Balwant Rai Mehta Committee (1957).</strong><br/>Ashok Mehta Committee (1977) recommended a two-tier system.</p>
          </details>
          <h3 style="color:#880E4F;">Q2. (UGC NET June 2024)</h3>
          <p>In Mundel's Classes of Change, changing the height of a kitchen counter falls under which class?</p>
          <details style="background:#F3E5F5; padding:12px; border-radius:10px;">
            <summary style="font-weight:bold; color:#4A148C;">Tap to Reveal Answer & Explanation</summary>
            <p style="margin-top:8px;"><strong>Answer: Class 2 — Changes in Work & Storage Space and Equipment.</strong></p>
          </details>
        ''',
      ),
    ],
    pdfs: [
      PdfResource(
        title: 'UGC NET Home Science Dec 2024 Solved PDF',
        subtitle: 'Printable Answer Key & Explanations',
        pdfUrl: 'https://example.com/your-pyq-2024.pdf',
      ),
    ],
    exclusiveMocks: [
      QuizQuestion(
        id: 'sp_pyq_1',
        yearTag: 'Special PYQ Pack',
        type: QuestionType.assertionReason,
        question: 'Exclusive High-Frequency NTA Assertion-Reason Question:',
        assertion:
            'In Edgar Dale\'s Cone of Experience, direct purposeful experiences sit at the base of the cone.',
        reason:
            'Learners retain the highest percentage of information when they actively perform real-life tasks.',
        options: [
          'Both (A) and (R) are true and (R) is the correct explanation of (A)',
          'Both (A) and (R) are true but (R) is NOT the correct explanation of (A)',
          '(A) is true but (R) is false',
          '(A) is false but (R) is true',
        ],
        correctIndex: 0,
        explanation:
            'Direct purposeful experiences are at the wide base (most concrete), leading to maximum retention.',
      ),
    ],
  ),
  SpecialTestPack(
    productId: 'homesci_special_mock_series',
    title: 'JRF Ranker Special Mock Test Series',
    subtitle: '15 Full-Length NTA Pattern Mocks + Interactive HTML Solution Guides',
    fallbackPriceInr: '₹299',
    badge: 'JRF BOOSTER',
    accentColor: Color(0xFF7E57C2),
    highlights: [
      '15 NTA Pattern Full Mocks (1,500+ Expected MCQs)',
      'Interactive HTML Revision Tables & Memory Tricks',
      'Heavy focus on Match List I–II, Chronology & Assertion-Reason',
      'Includes Printable PDF Solution Booklets',
    ],
    htmlModules: [
      InteractiveHtmlModule(
        title: 'Master Match-the-Following HTML Table (All 10 Units)',
        subtitle: 'Quick 10-minute high-yield revision before mock tests',
        htmlContent: '''
          <h3 style="color:#6A1B9A;">Must-Know Home Science Theorists</h3>
          <table border="1" cellpadding="8" style="border-collapse:collapse; width:100%; border-color:#CE93D8;">
            <tr style="background:#F3E5F5; color:#4A148C;"><th>Theorist</th><th>Famous Concept</th></tr>
            <tr><td><strong>Piaget</strong></td><td>Cognitive Development Stages</td></tr>
            <tr><td><strong>Erikson</strong></td><td>8 Psychosocial Stages</td></tr>
            <tr><td><strong>Bronfenbrenner</strong></td><td>Ecological Systems Theory</td></tr>
            <tr><td><strong>Everett Rogers</strong></td><td>Diffusion of Innovation</td></tr>
          </table>
        ''',
      ),
    ],
    pdfs: [],
    exclusiveMocks: [
      QuizQuestion(
        id: 'sp_mock_1',
        type: QuestionType.matchList,
        question: 'Special JRF Expected Question — Match List I with List II:',
        matchRows: [
          ['A. Mundel\'s Classes of Change', 'I. Extension Teaching'],
          ['B. Baumrind Parenting Styles', 'II. Work Simplification'],
          ['C. Everett Rogers Model', 'III. Family Studies'],
          ['D. Leagan\'s Model', 'IV. Diffusion of Innovation'],
        ],
        options: [
          'A-II, B-III, C-IV, D-I',
          'A-III, B-II, C-IV, D-I',
          'A-II, B-IV, C-III, D-I',
          'A-I, B-III, C-IV, D-II',
        ],
        correctIndex: 0,
        explanation:
            'Mundel = Work Simplification, Baumrind = Parenting Styles, Rogers = Diffusion, Leagan = Extension/Communication.',
      ),
    ],
  ),
  SpecialTestPack(
    productId: 'homesci_complete_jrf_combo',
    title: 'Complete JRF Special Combo Pack',
    subtitle: 'Unlocks ALL Interactive HTML Booklets, PDFs & 15 Special Mocks',
    fallbackPriceInr: '₹399',
    badge: 'BEST VALUE • SAVE ₹99',
    accentColor: Color(0xFF880E4F),
    highlights: [
      'Unlocks ALL 10-Year Solved PYQ Interactive HTML & PDFs',
      'Unlocks ALL 15 JRF Ranker Special Mock Tests',
      'Bonus: Last-Minute Theorists, Acts & Formula Interactive HTML Booklet',
      'One-time payment via Google Pay / UPI (No subscription!)',
    ],
    htmlModules: [],
    pdfs: [],
    exclusiveMocks: [],
  ),
];

// ==========================================
// GOOGLE PLAY BILLING CONTROLLER (GOOGLE PAY / UPI)
// ==========================================

class PremiumBillingController extends ChangeNotifier {
  static const _unlockedKey = 'bloom_unlocked_packs';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  List<SpecialTestPack> _packs = List.of(defaultSpecialPacks);
  final Set<String> _unlockedProductIds = {};
  final Map<String, ProductDetails> _storeProducts = {};
  bool _storeAvailable = false;
  bool _isPurchasing = false;
  String? _statusMessage;

  List<SpecialTestPack> get packs => _packs;
  bool get storeAvailable => _storeAvailable;
  bool get isPurchasing => _isPurchasing;
  String? get statusMessage => _statusMessage;

  bool isPackUnlocked(String productId) {
    if (_unlockedProductIds.contains('homesci_complete_jrf_combo')) return true;
    return _unlockedProductIds.contains(productId);
  }

  String priceForPack(SpecialTestPack pack) {
    return _storeProducts[pack.productId]?.price ?? pack.fallbackPriceInr;
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _unlockedProductIds
      ..clear()
      ..addAll(prefs.getStringList(_unlockedKey) ?? []);

    _subscription = _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (err) {
        _isPurchasing = false;
        _statusMessage = 'Payment error: $err';
        notifyListeners();
      },
    );

    _storeAvailable = await _iap.isAvailable();
    if (_storeAvailable) {
      final ids = _packs.map((p) => p.productId).toSet();
      final response = await _iap.queryProductDetails(ids);
      for (final prod in response.productDetails) {
        _storeProducts[prod.id] = prod;
      }
    }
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
          htmlModules: (cloud['htmlModules'] as List? ?? [])
              .map((h) => InteractiveHtmlModule.fromJson(h))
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

  Future<String?> buyPack(SpecialTestPack pack) async {
    if (!_storeAvailable) {
      return 'Install via Google Play Store to pay securely using Google Pay / UPI.';
    }
    final product = _storeProducts[pack.productId];
    if (product == null) {
      return 'Product "${pack.productId}" will activate once you add it in Google Play Console -> In-App Products.';
    }
    _isPurchasing = true;
    _statusMessage = null;
    notifyListeners();

    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    return null;
  }

  Future<void> restorePurchases() async {
    if (!_storeAvailable) return;
    _statusMessage = 'Checking Google Play for previous purchases...';
    notifyListeners();
    await _iap.restorePurchases();
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        _isPurchasing = true;
        _statusMessage = 'Payment pending via Google Pay / UPI...';
      } else if (purchase.status == PurchaseStatus.error) {
        _isPurchasing = false;
        _statusMessage = purchase.error?.message ?? 'Payment failed.';
      } else if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await _unlockProduct(purchase.productID);
        _isPurchasing = false;
        _statusMessage = 'Unlocked successfully! Happy Studying ✨';
      } else if (purchase.status == PurchaseStatus.canceled) {
        _isPurchasing = false;
        _statusMessage = 'Payment cancelled.';
      }
      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
    notifyListeners();
  }

  Future<void> _unlockProduct(String productId) async {
    _unlockedProductIds.add(productId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_unlockedKey, _unlockedProductIds.toList());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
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
// SPECIAL TEST SERIES & INTERACTIVE HTML STORE SCREEN
// ==========================================

class SpecialTestSeriesStoreScreen extends StatelessWidget {
  const SpecialTestSeriesStoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final billing = BillingScope.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF880E4F),
        foregroundColor: Colors.white,
        title: const Text('Special Test Series & Guides'),
        actions: [
          TextButton(
            onPressed: () async {
              await billing.restorePurchases();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Checked Google Play purchases!')),
                );
              }
            },
            child: const Text(
              'Restore',
              style: TextStyle(color: Colors.amberAccent),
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
                gradient: const LinearGradient(
                  colors: [Color(0xFF880E4F), Color(0xFF6A1B9A)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '✨ SPECIAL JRF INTERACTIVE BUNDLES',
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'All Lectures, HTML Notes, Regular Mocks & PYQs stay 100% FREE!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Unlock Interactive HTML Booklets, Exclusive JRF Mocks & Printable PDFs safely via Google Pay / UPI.',
                    style: TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            if (billing.statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E5F5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  billing.statusMessage!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4A148C),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ...billing.packs.asMap().entries.map((entry) {
              final pack = entry.value;
              final unlocked = billing.isPackUnlocked(pack.productId);
              final price = billing.priceForPack(pack);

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
                                unlocked ? 'UNLOCKED ✓' : price,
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
                        if (unlocked)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  FloralPageRoute(
                                    page: UnlockedPackScreen(pack: pack),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.auto_stories_rounded),
                              label: const Text(
                                'Open Interactive Guides & Mocks',
                              ),
                            ),
                          )
                        else
                          Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: pack.accentColor,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                  ),
                                  onPressed: billing.isPurchasing
                                      ? null
                                      : () async {
                                          final err =
                                              await billing.buyPack(pack);
                                          if (err != null && context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(content: Text(err)),
                                            );
                                          }
                                        },
                                  icon: const Icon(Icons.lock_open_rounded),
                                  label: Text(
                                    'Pay $price via Google Pay / UPI',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              if (pack.htmlModules.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        FloralPageRoute(
                                          page: InteractiveHtmlReaderScreen(
                                            module: pack.htmlModules.first,
                                            accentColor: pack.accentColor,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.visibility_rounded,
                                      size: 17,
                                    ),
                                    label: const Text(
                                      'Free Sample Preview (Interactive HTML)',
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Secured by Google Play Billing • Supports Google Pay & UPI',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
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

// ==========================================
// UNLOCKED PACK VIEWER (INTERACTIVE HTML + MOCKS + PDFS)
// ==========================================

class UnlockedPackScreen extends StatelessWidget {
  final SpecialTestPack pack;

  const UnlockedPackScreen({super.key, required this.pack});

  Future<void> _openPdf(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open PDF link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final billing = BillingScope.of(context);
    final isCombo = pack.productId == 'homesci_complete_jrf_combo';

    final allHtml = isCombo
        ? billing.packs.expand((p) => p.htmlModules).toList()
        : pack.htmlModules;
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
              Tab(
                icon: const Icon(Icons.auto_awesome_mosaic_rounded, size: 19),
                text: 'HTML (${allHtml.length})',
              ),
              Tab(
                icon: const Icon(Icons.quiz_rounded, size: 19),
                text: 'Mocks (${allMocks.length})',
              ),
              Tab(
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 19),
                text: 'PDFs (${allPdfs.length})',
              ),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              allHtml.isEmpty
                  ? const Center(child: Text('Interactive HTML modules coming soon!'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: allHtml.length,
                      itemBuilder: (context, idx) {
                        final mod = allHtml[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              backgroundColor: pack.accentColor.withAlpha(30),
                              child: Icon(
                                Icons.article_rounded,
                                color: pack.accentColor,
                              ),
                            ),
                            title: Text(
                              mod.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: mod.subtitle.isNotEmpty
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(mod.subtitle),
                                  )
                                : null,
                            trailing: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: pack.accentColor,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  FloralPageRoute(
                                    page: InteractiveHtmlReaderScreen(
                                      module: mod,
                                      accentColor: pack.accentColor,
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Read'),
                            ),
                          ),
                        );
                      },
                    ),
              PracticeMockTab(
                questions: allMocks,
                accentColor: pack.accentColor,
                title: '${pack.title} — Exclusive CBT Mock',
              ),
              allPdfs.isEmpty
                  ? const Center(child: Text('No external PDFs in this pack.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: allPdfs.length,
                      itemBuilder: (context, idx) {
                        final pdf = allPdfs[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              backgroundColor: Colors.red.shade50,
                              child: const Icon(
                                Icons.picture_as_pdf_rounded,
                                color: Colors.red,
                              ),
                            ),
                            title: Text(
                              pdf.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(pdf.subtitle),
                            trailing: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: pack.accentColor,
                              ),
                              onPressed: () => _openPdf(context, pdf.pdfUrl),
                              child: const Text('Open PDF'),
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

class InteractiveHtmlReaderScreen extends StatelessWidget {
  final InteractiveHtmlModule module;
  final Color accentColor;

  const InteractiveHtmlReaderScreen({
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
        title: Text(
          module.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: HtmlNotesTab(
          htmlContent: module.htmlContent,
          accentColor: accentColor,
        ),
      ),
    );
  }
}
