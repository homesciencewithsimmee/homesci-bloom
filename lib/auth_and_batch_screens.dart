import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'animations.dart';
import 'models_and_data.dart';

// ==========================================
// DYNAMIC UGC NET SESSION CALCULATOR (AUTO-UPDATES JAN-JUN & JUL-DEC!)
// ==========================================

class BatchOption {
  final String id;
  final String title;
  final String teachingWindow;
  final String badgeText;
  final DateTime examDate;
  final bool isLiveNow;
  final Color primaryColor;
  final Color secondaryColor;

  const BatchOption({
    required this.id,
    required this.title,
    required this.teachingWindow,
    required this.badgeText,
    required this.examDate,
    required this.isLiveNow,
    required this.primaryColor,
    required this.secondaryColor,
  });

  int get daysLeft {
    final diff = examDate.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }
}

/// Automatically updates according to today's date:
/// • Jan – June  => Active: June (Year)   | Next: December (Year)
/// • July – Dec  => Active: Dec (Year)    | Next: June (Year + 1)
List<BatchOption> getDynamicUgcNetBatches() {
  final now = DateTime.now();
  final y = now.year;

  if (now.month <= 6) {
    // Currently teaching Jan -> June for June Session
    return [
      BatchOption(
        id: 'jun_$y',
        title: 'June $y Session',
        teachingWindow: 'Teaching Batch: January – June $y',
        badgeText: '🌸 LIVE TEACHING NOW',
        examDate: DateTime(y, 6, 18),
        isLiveNow: true,
        primaryColor: const Color(0xFFC2185B),
        secondaryColor: const Color(0xFF880E4F),
      ),
      BatchOption(
        id: 'dec_$y',
        title: 'December $y Session',
        teachingWindow: 'Teaching Batch: July – December $y',
        badgeText: '✨ NEXT TARGET BATCH',
        examDate: DateTime(y, 12, 18),
        isLiveNow: false,
        primaryColor: const Color(0xFF7E57C2),
        secondaryColor: const Color(0xFF4A148C),
      ),
    ];
  } else {
    // Currently teaching July -> Dec for December Session
    return [
      BatchOption(
        id: 'dec_$y',
        title: 'December $y Session',
        teachingWindow: 'Teaching Batch: July – December $y',
        badgeText: '🌸 LIVE TEACHING NOW',
        examDate: DateTime(y, 12, 18),
        isLiveNow: true,
        primaryColor: const Color(0xFFC2185B),
        secondaryColor: const Color(0xFF880E4F),
      ),
      BatchOption(
        id: 'jun_${y + 1}',
        title: 'June ${y + 1} Session',
        teachingWindow: 'Teaching Batch: January – June ${y + 1}',
        badgeText: '✨ UPCOMING TARGET BATCH',
        examDate: DateTime(y + 1, 6, 18),
        isLiveNow: false,
        primaryColor: const Color(0xFF7E57C2),
        secondaryColor: const Color(0xFF4A148C),
      ),
    ];
  }
}

// ==========================================
// USER SESSION CONTROLLER (GMAIL ONLY + BATCH SELECTION)
// ==========================================

class UserSessionController extends ChangeNotifier {
  static const _emailKey = 'simmee_user_gmail';
  static const _batchIdKey = 'simmee_batch_id';
  static const _batchTitleKey = 'simmee_batch_title';

  String? _userGmail;
  String? _selectedBatchId;
  String? _selectedBatchTitle;

  String? get userGmail => _userGmail;
  String? get selectedBatchId => _selectedBatchId;
  String? get selectedBatchTitle => _selectedBatchTitle;

  bool get isLoggedIn => _userGmail != null && _userGmail!.isNotEmpty;
  bool get hasSelectedBatch =>
      _selectedBatchTitle != null && _selectedBatchTitle!.isNotEmpty;

  String get displayName {
    if (_userGmail == null || !_userGmail!.contains('@')) return 'Scholar';
    final raw = _userGmail!.split('@').first.replaceAll(RegExp(r'[._0-9]+'), ' ').trim();
    if (raw.isEmpty) return 'Scholar';
    return raw[0].toUpperCase() + raw.substring(1);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _userGmail = prefs.getString(_emailKey);
    _selectedBatchId = prefs.getString(_batchIdKey);
    _selectedBatchTitle = prefs.getString(_batchTitleKey);
    notifyListeners();
  }

  Future<void> loginWithGmail(String gmail) async {
    _userGmail = gmail.trim().toLowerCase();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, _userGmail!);
  }

  Future<void> selectBatch(BatchOption batch, StudyAppController app) async {
    _selectedBatchId = batch.id;
    _selectedBatchTitle = batch.title;
    await app.setTargetExamDate(batch.examDate);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_batchIdKey, batch.id);
    await prefs.setString(_batchTitleKey, batch.title);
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
    _userGmail = null;
    _selectedBatchId = null;
    _selectedBatchTitle = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
    await prefs.remove(_batchIdKey);
    await prefs.remove(_batchTitleKey);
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
// CUSTOM APP BRAND LOGO WIDGET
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
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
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

// ==========================================
// 60 FPS FEMININE DRIFTING PETALS & SPARKLES BACKGROUND
// ==========================================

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
      final x = (m.x + math.sin(t * math.pi * 2 + m.phase) * m.drift) * size.width;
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

// ==========================================
// CRISP 4-COLOR GOOGLE 'G' LOGO PAINTER
// ==========================================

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

    // Red top
    p.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -math.pi * 0.78, math.pi * 0.56, false, p);
    // Yellow left
    p.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, math.pi * 0.78, math.pi * 0.44, false, p);
    // Green bottom
    p.color = const Color(0xFF34A853);
    canvas.drawArc(rect, math.pi * 0.22, math.pi * 0.56, false, p);
    // Blue right
    p.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -math.pi * 0.04, math.pi * 0.28, false, p);

    // Blue crossbar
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
// SCREEN 1: GOOGLE GMAIL-ONLY LOGIN SCREEN (NO MOBILE NUMBER!)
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

  Future<void> _onGoogleTap() async {
    HapticFeedback.lightImpact();
    setState(() => _connecting = true);
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() => _connecting = false);
    _showGmailPickerSheet();
  }

  void _showGmailPickerSheet() {
    final ctrl = TextEditingController();
    String? errorText;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                20,
                22,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GoogleGIcon(size: 24),
                      SizedBox(width: 10),
                      Text(
                        'Sign in with Google',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3A1C33),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enter your Gmail address to sync your study progress.\nNo mobile number needed!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Google Gmail Address',
                      hintText: 'yourname@gmail.com',
                      errorText: errorText,
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                        color: Color(0xFFC2185B),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFC2185B),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        final email = ctrl.text.trim().toLowerCase();
                        if (!email.endsWith('@gmail.com') || email.length < 12) {
                          setSheetState(() {
                            errorText = 'Please enter a valid @gmail.com address';
                          });
                          return;
                        }
                        Navigator.pop(ctx);
                        setState(() => _connecting = true);
                        await Future.delayed(const Duration(milliseconds: 550));
                        if (!mounted) return;
                        await SessionScope.of(context).loginWithGmail(email);
                      },
                      child: const Text(
                        'Continue with Gmail',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
                // Gently Floating Brand Logo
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
                    letterSpacing: 0.3,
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
                  'Complete 10-Unit Video Lectures, Interactive HTML Notes,\n3D Flashcards, Timed Mocks & PYQs',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: Colors.grey.shade700,
                  ),
                ),
                const Spacer(flex: 2),

                // Google Gmail Login Button
                if (_connecting)
                  Column(
                    children: [
                      const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          color: Color(0xFFC2185B),
                          strokeWidth: 3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Preparing your feminine study studio... 🌸',
                        style: TextStyle(
                          color: Colors.pink.shade800,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                else
                  BloomScaleTap(
                    onTap: _onGoogleTap,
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
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFC2185B).withAlpha(24),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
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

                const SizedBox(height: 14),
                Text(
                  'Quick Gmail sign-in only • No mobile number required',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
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
// SCREEN 2: INTERACTIVE AUTO-UPDATING BATCH SELECTION SCREEN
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
  int _selectedIdx = 0;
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

  Future<void> _confirmBatch() async {
    HapticFeedback.mediumImpact();
    setState(() => _celebrate = true);
    final chosen = _batches[_selectedIdx];
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await SessionScope.of(context).selectBatch(chosen, AppScope.of(context));
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final reduceAnim = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      body: Stack(
        children: [
          FeminineAmbientBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const AppBrandLogo(size: 74),
                    const SizedBox(height: 14),
                    Text(
                      'Welcome, ${session.displayName}! 🌸',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7B1147),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Which UGC NET Home Science batch are you preparing for?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Two Interactive Animated Session Batch Buttons
                    Expanded(
                      child: ListView.separated(
                        itemCount: _batches.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (_, idx) {
                          final b = _batches[idx];
                          final isSelected = _selectedIdx == idx;
                          return PetalEntrance(
                            index: idx,
                            child: BloomScaleTap(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedIdx = idx);
                              },
                              child: RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: _shimmerCtrl,
                                  builder: (_, child) {
                                    final angle = reduceAnim
                                        ? 0.4
                                        : _shimmerCtrl.value * math.pi * 2;
                                    return AnimatedContainer(
                                      duration: const Duration(milliseconds: 240),
                                      padding: EdgeInsets.all(isSelected ? 3.2 : 1.5),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        gradient: isSelected
                                            ? SweepGradient(
                                                transform: GradientRotation(angle),
                                                colors: [
                                                  b.primaryColor,
                                                  const Color(0xFFFFD54F),
                                                  const Color(0xFFCE93D8),
                                                  b.primaryColor,
                                                ],
                                              )
                                            : LinearGradient(
                                                colors: [
                                                  const Color(0xFFF3D1E0),
                                                  const Color(0xFFE1BEE7),
                                                ],
                                              ),
                                      ),
                                      child: child,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(21),
                                      gradient: isSelected
                                          ? LinearGradient(
                                              colors: [
                                                b.primaryColor,
                                                b.secondaryColor,
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            )
                                          : const LinearGradient(
                                              colors: [
                                                Colors.white,
                                                Color(0xFFFFF7FA),
                                              ],
                                            ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isSelected
                                                    ? Colors.white24
                                                    : b.primaryColor.withAlpha(24),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                b.badgeText,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: isSelected
                                                      ? Colors.amberAccent
                                                      : b.primaryColor,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              isSelected
                                                  ? Icons.check_circle_rounded
                                                  : Icons.radio_button_unchecked,
                                              color: isSelected
                                                  ? Colors.amberAccent
                                                  : Colors.grey.shade400,
                                              size: 24,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          b.title,
                                          style: TextStyle(
                                            fontSize: 21,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? Colors.white
                                                : const Color(0xFF3A1C33),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          b.teachingWindow,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: isSelected
                                                ? Colors.white70
                                                : Colors.grey.shade700,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.calendar_month_rounded,
                                              size: 16,
                                              color: isSelected
                                                  ? Colors.amberAccent
                                                  : b.primaryColor,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '${b.daysLeft} Days to Exam • Complete 10 Units',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: isSelected
                                                    ? Colors.white
                                                    : b.primaryColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Confirm & Enter Studio Button
                    SizedBox(
                      width: double.infinity,
                      child: BloomScaleTap(
                        onTap: _confirmBatch,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFC2185B), Color(0xFF7E57C2)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            'Start ${_batches[_selectedIdx].title} ✨',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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
// NTA EXAM BLUEPRINT & GOOGLE PLAY DISCLAIMER SCREEN
// ==========================================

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
