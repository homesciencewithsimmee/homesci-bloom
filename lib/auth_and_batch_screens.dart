import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'animations.dart';
import 'app_strings_and_notifications.dart';

// ==========================================
// DYNAMIC UGC NET SESSION CALCULATOR (ACTIVE-ONLY CLICKABLE)
// ==========================================

class BatchOption {
  final String id;
  final String titleEn;
  final String titleHi;
  final String periodEn;
  final String periodHi;
  final bool isActive;
  final Color primaryColor;
  final Color secondaryColor;

  const BatchOption({
    required this.id,
    required this.titleEn,
    required this.titleHi,
    required this.periodEn,
    required this.periodHi,
    required this.isActive,
    required this.primaryColor,
    required this.secondaryColor,
  });
}

/// Auto-updates based on today's date:
/// • Jan – June  => June Session ACTIVE (clickable) | December Session DISABLED (grey)
/// • July – Dec  => December Session ACTIVE (clickable) | June Session DISABLED (grey)
List<BatchOption> getDynamicUgcNetBatches() {
  final now = DateTime.now();
  final y = now.year;

  if (now.month <= 6) {
    return [
      BatchOption(
        id: 'jun_$y',
        titleEn: 'June $y Session',
        titleHi: 'जून $y सत्र',
        periodEn: 'Teaching Period: January to June $y',
        periodHi: 'शिक्षण अवधि: जनवरी से जून $y',
        isActive: true,
        primaryColor: const Color(0xFFC2185B),
        secondaryColor: const Color(0xFF880E4F),
      ),
      BatchOption(
        id: 'dec_$y',
        titleEn: 'December $y Session',
        titleHi: 'दिसंबर $y सत्र',
        periodEn: 'Teaching Period: July to December $y',
        periodHi: 'शिक्षण अवधि: जुलाई से दिसंबर $y',
        isActive: false,
        primaryColor: Colors.grey.shade500,
        secondaryColor: Colors.grey.shade600,
      ),
    ];
  } else {
    return [
      BatchOption(
        id: 'dec_$y',
        titleEn: 'December $y Session',
        titleHi: 'दिसंबर $y सत्र',
        periodEn: 'Teaching Period: July to December $y',
        periodHi: 'शिक्षण अवधि: जुलाई से दिसंबर $y',
        isActive: true,
        primaryColor: const Color(0xFFC2185B),
        secondaryColor: const Color(0xFF880E4F),
      ),
      BatchOption(
        id: 'jun_${y + 1}',
        titleEn: 'June ${y + 1} Session',
        titleHi: 'जून ${y + 1} सत्र',
        periodEn: 'Teaching Period: January to June ${y + 1}',
        periodHi: 'शिक्षण अवधि: जनवरी से जून ${y + 1}',
        isActive: false,
        primaryColor: Colors.grey.shade500,
        secondaryColor: Colors.grey.shade600,
      ),
    ];
  }
}

// ==========================================
// USER SESSION CONTROLLER (GOOGLE ACCOUNT + BATCH + LANGUAGE)
// ==========================================

class UserSessionController extends ChangeNotifier {
  // Optional: Paste your Google Cloud Web Client ID here once you link Firebase/Google Cloud
  static const String googleServerClientId = '';

  static const _emailKey = 'simmee_user_gmail';
  static const _nameKey = 'simmee_user_name';
  static const _batchIdKey = 'simmee_batch_id';
  static const _batchTitleKey = 'simmee_batch_title';
  static const _langKey = 'simmee_lang_is_hi';
  static const _langChosenKey = 'simmee_lang_chosen';

  String? _userGmail;
  String? _userName;
  String? _selectedBatchId;
  String? _selectedBatchTitle;
  bool _isHindi = false;
  bool _hasChosenLanguage = false;

  String? get userGmail => _userGmail;
  String? get selectedBatchId => _selectedBatchId;
  String? get selectedBatchTitle => _selectedBatchTitle;
  bool get isHindi => _isHindi;
  bool get hasChosenLanguage => _hasChosenLanguage;

  bool get isLoggedIn => _userGmail != null && _userGmail!.isNotEmpty;
  bool get hasSelectedBatch =>
      _selectedBatchTitle != null && _selectedBatchTitle!.isNotEmpty;

  String get displayName {
    if (_userName != null && _userName!.trim().isNotEmpty) return _userName!;
    if (_userGmail == null || !_userGmail!.contains('@')) return 'Scholar';
    final raw =
        _userGmail!.split('@').first.replaceAll(RegExp(r'[._0-9]+'), ' ').trim();
    if (raw.isEmpty) return 'Scholar';
    return raw[0].toUpperCase() + raw.substring(1);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _userGmail = prefs.getString(_emailKey);
    _userName = prefs.getString(_nameKey);
    _selectedBatchId = prefs.getString(_batchIdKey);
    _selectedBatchTitle = prefs.getString(_batchTitleKey);
    _isHindi = prefs.getBool(_langKey) ?? false;
    _hasChosenLanguage = prefs.getBool(_langChosenKey) ?? false;
    notifyListeners();
  }

  Future<void> loginWithGoogleAccount(String email, String? name) async {
    _userGmail = email.trim().toLowerCase();
    _userName = name?.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, _userGmail!);
    if (_userName != null && _userName!.isNotEmpty) {
      await prefs.setString(_nameKey, _userName!);
    }
  }

  Future<void> selectBatch(BatchOption batch) async {
    _selectedBatchId = batch.id;
    _selectedBatchTitle = batch.titleEn;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_batchIdKey, batch.id);
    await prefs.setString(_batchTitleKey, batch.titleEn);
  }

  Future<void> setLanguage(bool hindi) async {
    _isHindi = hindi;
    _hasChosenLanguage = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_langKey, hindi);
    await prefs.setBool(_langChosenKey, true);
    MotivationNotificationService.scheduleDailyQuotes(isHindi: hindi);
  }

  Future<void> clearBatchForSwitch() async {
    _selectedBatchId = null;
    _selectedBatchTitle = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_batchIdKey);
    await prefs.remove(_batchTitleKey);
  }

  Future<void> logout() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    _userGmail = null;
    _userName = null;
    _selectedBatchId = null;
    _selectedBatchTitle = null;
    _hasChosenLanguage = false;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_batchIdKey);
    await prefs.remove(_batchTitleKey);
    await prefs.remove(_langChosenKey);
  }
}

class SessionScope extends InheritedNotifier<UserSessionController> {
  const SessionScope({
    super.key,
    required UserSessionController controller,
    required super.child,
  }) : super(notifier: controller);

  static UserSessionController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'No SessionScope found');
    return scope!.notifier!;
  }
}

// ==========================================
// BRAND LOGO & AMBIENT FEMININE BACKGROUND (60 FPS)
// ==========================================

class AppBrandLogo extends StatelessWidget {
  final double size;
  const AppBrandLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFF48FB1), Color(0xFFFFD54F), Color(0xFFCE93D8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: Container(
          color: const Color(0xFFFFF5FA),
          child: Image.asset(
            'assets/app_logo.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(
              Icons.local_florist_rounded,
              size: size * 0.55,
              color: const Color(0xFFC2185B),
            ),
          ),
        ),
      ),
    );
  }
}

class FeminineAmbientBackground extends StatefulWidget {
  final Widget child;
  const FeminineAmbientBackground({super.key, required this.child});

  @override
  State<FeminineAmbientBackground> createState() =>
      _FeminineAmbientBackgroundState();
}

class _FeminineAmbientBackgroundState extends State<FeminineAmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_FloatingMote> _motes;
  final Paint _paint = Paint()..style = PaintingStyle.fill;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    const colors = [
      Color(0xFFF48FB1),
      Color(0xFFCE93D8),
      Color(0xFFF8BBD0),
      Color(0xFFFFD54F),
      Color(0xFF80CBC4),
    ];
    _motes = List.generate(18, (i) {
      return _FloatingMote(
        x: rng.nextDouble(),
        yOffset: rng.nextDouble(),
        radius: 5 + rng.nextDouble() * 9,
        drift: 0.03 + rng.nextDouble() * 0.05,
        phase: rng.nextDouble() * math.pi * 2,
        isSparkle: i % 3 == 0,
        color: colors[i % colors.length],
      );
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF1F6), Color(0xFFF7EEFB), Color(0xFFFFF8FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          if (!disableAnim)
            Positioned.fill(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _AmbientPetalPainter(
                      motes: _motes,
                      repaint: _ctrl,
                      paintObj: _paint,
                    ),
                  ),
                ),
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _FloatingMote {
  final double x, yOffset, radius, drift, phase;
  final bool isSparkle;
  final Color color;
  const _FloatingMote({
    required this.x,
    required this.yOffset,
    required this.radius,
    required this.drift,
    required this.phase,
    required this.isSparkle,
    required this.color,
  });
}

class _AmbientPetalPainter extends CustomPainter {
  final List<_FloatingMote> motes;
  final Animation<double> repaint;
  final Paint paintObj;

  _AmbientPetalPainter({
    required this.motes,
    required this.repaint,
    required this.paintObj,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final t = repaint.value;
    for (int i = 0; i < motes.length; i++) {
      final m = motes[i];
      final yNorm = (m.yOffset + t) % 1.0;
      final y = yNorm * size.height;
      final x =
          (m.x + math.sin(t * math.pi * 2 + m.phase) * m.drift) * size.width;
      paintObj.color = m.color.withAlpha(m.isSparkle ? 140 : 85);

      if (m.isSparkle) {
        final r = m.radius * 0.65;
        final path = Path()
          ..moveTo(x, y - r)
          ..quadraticBezierTo(x, y, x + r, y)
          ..quadraticBezierTo(x, y, x, y + r)
          ..quadraticBezierTo(x, y, x - r, y)
          ..quadraticBezierTo(x, y, x, y - r)
          ..close();
        canvas.drawPath(path, paintObj);
      } else {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(t * math.pi * 2 + m.phase);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: m.radius * 1.6,
            height: m.radius * 0.95,
          ),
          paintObj,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientPetalPainter oldDelegate) => false;
}

class GoogleGIcon extends StatelessWidget {
  final double size;
  const GoogleGIcon({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.20;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    p.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -math.pi * 0.78, math.pi * 0.56, false, p);
    p.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, math.pi * 0.78, math.pi * 0.44, false, p);
    p.color = const Color(0xFF34A853);
    canvas.drawArc(rect, math.pi * 0.22, math.pi * 0.56, false, p);
    p.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -math.pi * 0.04, math.pi * 0.28, false, p);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke * 0.9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.52, size.height * 0.50),
      Offset(size.width * 0.90, size.height * 0.50),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ==========================================
// SCREEN 1: GOOGLE ACCOUNT PICKER LOGIN PAGE
// ==========================================

class GoogleLoginScreen extends StatefulWidget {
  const GoogleLoginScreen({super.key});

  @override
  State<GoogleLoginScreen> createState() => _GoogleLoginScreenState();
}

class _GoogleLoginScreenState extends State<GoogleLoginScreen>
    with SingleTickerProviderStateMixin {
  bool _connecting = false;
  late final AnimationController _floatCtrl;
  late final Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -5.0, end: 5.0).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  /// Directly triggers Android's native Google Account Selection sheet!
  Future<void> _signInWithNativeGooglePicker() async {
    HapticFeedback.lightImpact();
    setState(() => _connecting = true);
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: UserSessionController.googleServerClientId.isEmpty
            ? null
            : UserSessionController.googleServerClientId,
      );
      final account = await GoogleSignIn.instance.authenticate();
      if (!mounted) return;
      await SessionScope.of(context)
          .loginWithGoogleAccount(account.email, account.displayName);
    } on GoogleSignInException catch (e) {
      if (!mounted) return;
      setState(() => _connecting = false);
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      // Fallback only if Google Cloud SHA-1 isn't linked yet during local APK testing
      _showQuickTestFallback(
        'Google Account Picker needs Firebase/Google Cloud SHA-1 linked for Play Store. For testing right now, continue with your Gmail:',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _connecting = false);
      _showQuickTestFallback(
        'Link Google Cloud SHA-1 to enable 1-tap Google Account Picker. For testing right now, choose a Gmail:',
      );
    }
  }

  void _showQuickTestFallback(String note) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GoogleGIcon(size: 22),
                SizedBox(width: 8),
                Text(
                  'Choose Google Account',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              note,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Gmail Address',
                hintText: 'student@gmail.com',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFC2185B),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: () async {
                  final mail = ctrl.text.trim().isEmpty
                      ? 'scholar@gmail.com'
                      : ctrl.text.trim();
                  Navigator.pop(ctx);
                  await SessionScope.of(context)
                      .loginWithGoogleAccount(mail, null);
                },
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FeminineAmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
            child: Column(
              children: [
                const Spacer(flex: 2),
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _floatAnim,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(0, _floatAnim.value),
                      child: child,
                    ),
                    child: const AppBrandLogo(size: 120),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Home Science with Simmee',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7B1147),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF48FB1)),
                  ),
                  child: const Text(
                    '✨ UGC NET / JRF Home Science (Code 12)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF880E4F),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Complete 10-Unit Video Lectures, Interactive Notes,\nTimed Mock Tests & Previous Year Questions',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: Colors.grey.shade700,
                  ),
                ),
                const Spacer(flex: 2),
                if (_connecting)
                  const Column(
                    children: [
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          color: Color(0xFFC2185B),
                          strokeWidth: 3,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Opening Google Account Picker... 🌸',
                        style: TextStyle(
                          color: Color(0xFF880E4F),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                else
                  BloomScaleTap(
                    onTap: _signInWithNativeGooglePicker,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFF48FB1),
                          width: 1.6,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GoogleGIcon(size: 23),
                          SizedBox(width: 12),
                          Text(
                            'Continue with Google',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3A1C33),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// SCREEN 2: COURSE / BATCH SELECTION (ONLY ACTIVE SESSION CLICKABLE!)
// ==========================================

class BatchSelectionScreen extends StatefulWidget {
  const BatchSelectionScreen({super.key});

  @override
  State<BatchSelectionScreen> createState() => _BatchSelectionScreenState();
}

class _BatchSelectionScreenState extends State<BatchSelectionScreen>
    with SingleTickerProviderStateMixin {
  late final List<BatchOption> _batches;
  late final AnimationController _shimmerCtrl;
  bool _celebrate = false;

  @override
  void initState() {
    super.initState();
    _batches = getDynamicUgcNetBatches();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectActiveBatch(BatchOption batch) async {
    if (!batch.isActive) return;
    HapticFeedback.mediumImpact();
    setState(() => _celebrate = true);
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    await SessionScope.of(context).selectBatch(batch);
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final hi = session.isHindi;
    final reduceAnim = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: Stack(
        children: [
          FeminineAmbientBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  children: [
                    const AppBrandLogo(size: 74),
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.t('choose_batch', hi),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7B1147),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.t('choose_batch_sub', hi),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _batches.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (_, idx) {
                          final b = _batches[idx];
                          final active = b.isActive;

                          return PetalEntrance(
                            index: idx,
                            child: Opacity(
                              opacity: active ? 1.0 : 0.55,
                              child: BloomScaleTap(
                                onTap: active
                                    ? () => _selectActiveBatch(b)
                                    : null,
                                child: RepaintBoundary(
                                  child: AnimatedBuilder(
                                    animation: _shimmerCtrl,
                                    builder: (_, child) {
                                      final angle = reduceAnim
                                          ? 0.4
                                          : _shimmerCtrl.value * math.pi * 2;
                                      return Container(
                                        padding: EdgeInsets.all(active ? 3.2 : 1.5),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          gradient: active
                                              ? SweepGradient(
                                                  transform:
                                                      GradientRotation(angle),
                                                  colors: [
                                                    b.primaryColor,
                                                    const Color(0xFFFFD54F),
                                                    const Color(0xFFCE93D8),
                                                    b.primaryColor,
                                                  ],
                                                )
                                              : LinearGradient(
                                                  colors: [
                                                    Colors.grey.shade400,
                                                    Colors.grey.shade300,
                                                  ],
                                                ),
                                        ),
                                        child: child,
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(21),
                                        gradient: active
                                            ? LinearGradient(
                                                colors: [
                                                  b.primaryColor,
                                                  b.secondaryColor,
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              )
                                            : LinearGradient(
                                                colors: [
                                                  Colors.grey.shade300,
                                                  Colors.grey.shade200,
                                                ],
                                              ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: active
                                                      ? Colors.white24
                                                      : Colors.black12,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  active
                                                      ? (hi
                                                          ? '🌸 सक्रिय शिक्षण बैच'
                                                          : '🌸 ACTIVE TEACHING BATCH')
                                                      : (hi
                                                          ? '🔒 अभी बंद है'
                                                          : '🔒 CURRENTLY INACTIVE'),
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: active
                                                        ? Colors.amberAccent
                                                        : Colors.grey.shade700,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                active
                                                    ? Icons.arrow_circle_right_rounded
                                                    : Icons.lock_rounded,
                                                color: active
                                                    ? Colors.amberAccent
                                                    : Colors.grey.shade600,
                                                size: 26,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            hi ? b.titleHi : b.titleEn,
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              color: active
                                                  ? Colors.white
                                                  : Colors.grey.shade700,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            hi ? b.periodHi : b.periodEn,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              color: active
                                                  ? Colors.white70
                                                  : Colors.grey.shade600,
                                            ),
                                          ),
                                          if (active) ...[
                                            const SizedBox(height: 12),
                                            const Text(
                                              'Tap to Enter This Batch ✨',
                                              style: TextStyle(
                                                color: Colors.amberAccent,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_celebrate)
            Positioned.fill(
              child: PetalCelebrationOverlay(
                onFinished: () {
                  if (mounted) setState(() => _celebrate = false);
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// SCREEN 3: LANGUAGE SELECTION PAGE (ENGLISH / HINDI)
// ==========================================

class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);

    return Scaffold(
      body: FeminineAmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppBrandLogo(size: 82),
                const SizedBox(height: 18),
                const Text(
                  'Select Your Preferred Language\nअपनी पसंदीदा भाषा चुनें',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7B1147),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'You can switch language anytime inside Settings, Notes, PYQs & Mock Tests.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 28),
                _LanguageChoiceCard(
                  title: 'English',
                  subtitle: 'Full app interface & study material in English',
                  badge: 'EN',
                  color: const Color(0xFFC2185B),
                  onTap: () => session.setLanguage(false),
                ),
                const SizedBox(height: 16),
                _LanguageChoiceCard(
                  title: 'हिंदी (Hindi)',
                  subtitle: 'पूरा ऐप और अध्ययन सामग्री हिंदी में देखें',
                  badge: 'हिं',
                  color: const Color(0xFF7E57C2),
                  onTap: () => session.setLanguage(true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageChoiceCard extends StatelessWidget {
  final String title, subtitle, badge;
  final Color color;
  final VoidCallback onTap;

  const _LanguageChoiceCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BloomScaleTap(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color, width: 1.6),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color,
              child: Text(
                badge,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3A1C33),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: color, size: 18),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// SETTINGS SCREEN (CHANGE LANGUAGE ANYTIME + SIGN OUT)
// ==========================================

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final hi = session.isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('settings', hi)),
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
                    Text(
                      AppStrings.t('app_language', hi),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF880E4F),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('English')),
                            selected: !hi,
                            selectedColor: const Color(0xFFFCE4EC),
                            onSelected: (_) => session.setLanguage(false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('हिंदी (Hindi)')),
                            selected: hi,
                            selectedColor: const Color(0xFFFCE4EC),
                            onSelected: (_) => session.setLanguage(true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.notifications_active_rounded,
                      color: Color(0xFFC2185B),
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
                            SnackBar(
                              content: Text(
                                hi
                                    ? 'नोटिफिकेशन सक्रिय किए गए ✨'
                                    : 'Motivational notifications refreshed ✨',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(hi ? 'सक्रिय' : 'Enable'),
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
                    leading:
                        const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    title: Text(AppStrings.t('sign_out', hi)),
                    subtitle: Text(session.userGmail ?? ''),
                    onTap: () {
                      Navigator.pop(context);
                      session.logout();
                    },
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

class ExamBlueprintScreen extends StatelessWidget {
  const ExamBlueprintScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF9C1B56),
        foregroundColor: Colors.white,
        title: const Text('NTA Blueprint & Disclaimer'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Card(
              child: ListTile(
                title: Text(
                  'UGC NET Home Science — Code 12',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    '• Paper I: 50 MCQs (100 Marks)\n'
                    '• Paper II (Home Science): 100 MCQs (200 Marks)\n'
                    '• Duration: 180 Minutes (No break)\n'
                    '• Marking: +2 per correct answer, ZERO negative marking.',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFFFF8E1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.amber.shade300),
              ),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Important Disclaimer (Google Play Policy)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: Color(0xFF5D4037),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Home Science with Simmee is an independent educational app created for Home Science students. It is NOT an official app of, nor affiliated with, UGC, NTA, or any Government of India entity.\n\nFor official notifications & syllabus, visit: https://ugcnet.nta.nic.in',
                      style: TextStyle(fontSize: 12.5, height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
