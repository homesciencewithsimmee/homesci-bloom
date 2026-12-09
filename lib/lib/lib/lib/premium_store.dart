import 'dart:convert';
import 'pilot_backend.dart';
import 'staging_orders.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'ai_doubt_service.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';
import 'auth_and_batch_screens.dart';
import 'lecture_screen.dart';
import 'models_and_data.dart';
import 'orders_and_help.dart';
import 'remote_app_config.dart';

Map<String, dynamic> _decodePaidJson(String body) {
  return jsonDecode(body) as Map<String, dynamic>;
}

class InteractiveGuideModule {
  final String title, subtitle, contentEn;
  final String? contentHi;

  const InteractiveGuideModule({
    required this.title,
    required this.subtitle,
    required this.contentEn,
    this.contentHi,
  });

  factory InteractiveGuideModule.fromJson(Map<String, dynamic> j) =>
      InteractiveGuideModule(
        title: j['title'] ?? 'Premium Study Guide',
        subtitle: j['subtitle'] ?? '',
        contentEn: j['htmlContent'] ?? j['contentEn'] ?? '<p>Coming soon.</p>',
        contentHi: j['htmlContentHi'] ?? j['contentHi'],
      );
}

class PdfResource {
  final String title, subtitle, pdfUrl;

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
  final String productId, title, subtitle;
  final int priceAmount;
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
    title: '10-Year Solved PYQ Premium Pack',
    subtitle: '2015–2026 UGC NET Home Science Official Solved Papers & PDFs',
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
    title: 'JRF Ranker Premium Mock Test Series',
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
    title: 'Complete JRF Premium Combo Pack',
    subtitle: 'Unlocks ALL 10-Year Solved PYQs + 15 JRF Premium Mock Tests',
    priceAmount: 399,
    badge: 'BEST VALUE',
    accentColor: Color(0xFF880E4F),
    highlights: [
      'Unlocks ALL 10-Year Solved PYQ Papers & PDFs',
      'Unlocks ALL 15 JRF Ranker Premium Mock Tests',
      'Bonus: Last-Minute Theorists, Acts & Formula Booklet',
      'One-time payment (No monthly subscription)',
    ],
    guides: [],
    pdfs: [],
    exclusiveMocks: [],
  ),
];

class PremiumBillingController extends ChangeNotifier {
  static const String educatorUpiId = 'simmee@upi';
  static const String educatorPayeeName = 'Home Science with Simmee';
  static const _unlockedKey = 'bloom_unlocked_packs';

  List<SpecialTestPack> _packs = List.of(defaultSpecialPacks);
  final Set<String> _unlockedProductIds = {};
  String? _unlockOwner;
  int _accessGeneration = 0;

  List<SpecialTestPack> get packs => _packs;

  bool isPackUnlocked(String productId) {
    if (!PilotBackend.signedIn || _unlockOwner != PilotBackend.email) return false;
    if (_unlockedProductIds.contains('homesci_complete_jrf_combo')) return true;
    return _unlockedProductIds.contains(productId);
  }

  Future<void> init() async {
    ++_accessGeneration;
    _unlockOwner = null;
    _unlockedProductIds.clear();
    notifyListeners();
    syncPacksFromCloud();
  }

  Future<void> syncPacksFromCloud() async {
    final url = StudyAppController.remoteContentUrl;
    if (url.isEmpty) return;
    try {
      final res = await http
          .get(
            Uri.parse('$url?v=${DateTime.now().millisecondsSinceEpoch}'),
            headers: const {'Cache-Control': 'no-cache'},
          )
          .timeout(const Duration(seconds: 12));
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

  // Staging never launches a real payment.
  Future<bool> launchUpiPayment(SpecialTestPack pack) async => false;

  Future<bool> refreshEntitlements({required String email, required String name, required String batch}) async {
    if (PilotBackend.email != email) return false;
    final generation = ++_accessGeneration;
    bool current() => generation == _accessGeneration && PilotBackend.email == email;
    try {
      final r = await PilotBackend.post({'action':'register_student','email':email,'name':name,'batch':batch});
      if (r['ok'] != true) throw StateError('Access refresh rejected');
      final packs = List<String>.from(r['unlockedPacks'] as List);
      if (!current()) return false;
      _unlockOwner = email;
      _unlockedProductIds..clear()..addAll(packs);
      notifyListeners();
      return true;
    } catch (_) {
      // Staging requires a fresh server response; never restore revoked access from a local cache.
      if (current()) {
        _unlockOwner = null;
        _unlockedProductIds.clear();
        notifyListeners();
      }
      return false;
    }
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
// PREMIUM TEST SERIES + MY ORDERS + PAYMENT HELP
// ==========================================

class SpecialTestSeriesStoreScreen extends StatefulWidget {
  final bool embedded;
  const SpecialTestSeriesStoreScreen({super.key, this.embedded = false});

  @override
  State<SpecialTestSeriesStoreScreen> createState() =>
      _SpecialTestSeriesStoreScreenState();
}

class _SpecialTestSeriesStoreScreenState
    extends State<SpecialTestSeriesStoreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _refreshAccess(showMessage:false); });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _startBuyFlow(SpecialTestPack pack, bool hi) async {
    final created = await showDialog<bool>(context:context, barrierDismissible:false, builder: (_) => StagingOrderDialog(productId:pack.productId,title:pack.title,amount:pack.priceAmount));
    if (mounted && created == true) {
      _tabCtrl.animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Test order submitted. No money was collected.')));
    }
  }

  Future<void> _refreshAccess({bool showMessage = true}) async {
    final ses = SessionScope.of(context);
    final email = ses.userGmail;
    if (email == null) return;
    final ok = await BillingScope.of(context).refreshEntitlements(email:email,name:ses.displayName,batch:ses.selectedBatchTitle??'');
    if (mounted && showMessage) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?'Access refreshed from the server.':'Access could not be verified. Please retry.')));
  }

  @override
  Widget build(BuildContext context) {
    final billing = BillingScope.of(context);
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    final body = Column(
      children: [
        Container(
          color: Theme.of(context).cardColor,
          child: TabBar(
            controller: _tabCtrl,
            labelColor: cfg.primaryColor,
            indicatorColor: cfg.primaryColor,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
            tabs: [
              Tab(text: hi ? 'पैक' : 'Packs'),
              Tab(text: hi ? 'मेरे ऑर्डर' : 'My Orders'),
              Tab(text: hi ? 'भुगतान सहायता' : 'Payment Help'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // TAB 1: PREMIUM PACKS
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [cfg.primaryColor, cfg.secondaryColor],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '✨ PREMIUM JRF TEST SERIES',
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
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('STAGING TEST • No real payments', style: TextStyle(fontWeight:FontWeight.bold)),
                  OutlinedButton.icon(onPressed: _refreshAccess, icon: const Icon(Icons.refresh), label: const Text('Refresh test access')),
                  ...billing.packs.asMap().entries.map((entry) {
                    final pack = entry.value;
                    final unlocked = billing.isPackUnlocked(pack.productId);
                    return PetalEntrance(
                      index: entry.key,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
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
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: pack.accentColor,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        pack.badge!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    unlocked ? 'UNLOCKED ✓' : pack.priceLabel,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: unlocked
                                          ? Colors.green.shade700
                                          : pack.accentColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                pack.title,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pack.subtitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const Divider(height: 18),
                              ...pack.highlights.map(
                                (h) => Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          size: 16, color: pack.accentColor),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(h, style: const TextStyle(fontSize: 13)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: unlocked
                                    ? FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.green.shade700,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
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
                                            vertical: 12,
                                          ),
                                        ),
                                        onPressed: () => _startBuyFlow(pack, hi),
                                        child: Text(
                                          hi ? 'टेस्ट ऑर्डर' : 'Create test order',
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

              // TAB 2: MY ORDERS & BILL HISTORY
              const StagingOrdersTab(teacher:false),

              // TAB 3: CUSTOMER PAYMENT HELP
              const Center(child: Padding(padding:EdgeInsets.all(24),child:Text('This is a staging build. Do not pay or enter bank transaction details. Test order approval is not bank verification.'))),
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('premium_series', hi)),
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}

class UnlockedPackScreen extends StatelessWidget {
  final SpecialTestPack pack;
  const UnlockedPackScreen({super.key, required this.pack});

  @override
  Widget build(BuildContext context) {
    final billing = BillingScope.of(context);
    if (!billing.isPackUnlocked(pack.productId)) return Scaffold(appBar:AppBar(title:Text(pack.title)),body:const Center(child:Text('Access is locked. Return to the store and refresh approval.')));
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
                            title: Text(mod.title,
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(mod.subtitle),
                            trailing: FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: pack.accentColor),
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
                title: '${pack.title} — Premium Mock',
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
                              onPressed: () => launchUrl(
                                Uri.parse(pdf.pdfUrl),
                                mode: LaunchMode.externalApplication,
                              ),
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
