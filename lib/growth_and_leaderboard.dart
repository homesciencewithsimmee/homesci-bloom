import 'dart:math';
import 'pilot_backend.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_and_batch_screens.dart';
import 'remote_app_config.dart';

class GrowthApi {
  static Future<Map<String, dynamic>> _post(String url, Map<String, dynamic> body) async {
    // Never forward a teacher PIN or send an identity token to a remotely supplied URL.
    final payload = Map<String, dynamic>.of(body)..remove('pin');
    return PilotBackend.post(payload);
  }

  static Future<List<String>> registerAndSyncUnlocks({
    required String url,
    required String email,
    required String name,
    required String batch,
  }) async {
    try {
      final data = await _post(url, {
        'action': 'register_student',
        'email': email,
        'name': name,
        'batch': batch,
      });
      if (data['ok'] == true) {
        final packs = List<String>.from(data['unlockedPacks'] ?? []);
        if (PilotBackend.email != email.trim().toLowerCase()) return [];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList('premium_v3:${Uri.encodeComponent(email.trim().toLowerCase())}', packs);
        return packs;
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> submitMockScore({
    required String url,
    required String email,
    required String name,
    required String testTitle,
    required int score,
    required int total,
  }) async {
    try {
      final data = await _post(url, {
        'action': 'submit_score',
        'attemptId': List.generate(16, (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0')).join(),
        'email': email,
        'name': name,
        'testTitle': testTitle,
        'score': score,
        'total': total,
      });
      if (data['ok'] == true) return data;
    } catch (_) {}
    return null;
  }

  static Future<List<Map<String, dynamic>>> fetchLeaderboard(String url) async {
    try {
      final data = await _post(url, {'action': 'get_leaderboard'});
      if (data['ok'] == true) {
        return List<Map<String, dynamic>>.from(
          (data['entries'] as List? ?? [])
              .map((e) => Map<String, dynamic>.from(e)),
        );
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> fetchTeacherStudents(
    String url,
    String pin,
  ) async {
    try {
      final data = await _post(url, {'action': 'teacher_students', 'pin': pin});
      if (data['ok'] == true) return data;
    } catch (_) {}
    return null;
  }

  static Future<bool> unlockStudentPack({
    required String url,
    required String pin,
    required String studentEmail,
    required String productId,
    bool revoke = false,
  }) async {
    try {
      final data = await _post(url, {
        'action': revoke ? 'revoke_student' : 'unlock_student',
        'pin': pin,
        'studentEmail': studentEmail,
        'productId': productId,
      });
      return data['ok'] == true;
    } catch (_) {
      return false;
    }
  }
}

// ==========================================
// STUDENT APP: LIVE MOCK TEST LEADERBOARD SCREEN
// ==========================================

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _entries = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final url = ConfigScope.of(context).doubtApiUrl;
    setState(() => _loading = true);
    final list = await GrowthApi.fetchLeaderboard(url);
    if (mounted) {
      setState(() {
        _entries = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ConfigScope.of(context);
    final hi = SessionScope.of(context).isHindi;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cfg.primaryColor,
        foregroundColor: Colors.white,
        title: Text(hi ? '🏆 मॉक टेस्ट लीडरबोर्ड' : '🏆 Top Scholars Leaderboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _entries.isEmpty
                ? Center(
                    child: Text(
                      hi
                          ? 'पहला मॉक टेस्ट दें और #1 रैंक पाएं! 🏆'
                          : 'Take a Mock Test to claim Rank #1! 🏆',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _entries.length,
                    itemBuilder: (_, i) {
                      final e = _entries[i];
                      final medal = i == 0
                          ? '🥇'
                          : i == 1
                              ? '🥈'
                              : i == 2
                                  ? '🥉'
                                  : '#${i + 1}';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: i < 3
                                ? const Color(0xFFFFF8E1)
                                : cfg.primaryColor.withAlpha(28),
                            child: Text(
                              medal,
                              style: TextStyle(
                                fontSize: i < 3 ? 20 : 13,
                                fontWeight: FontWeight.bold,
                                color: cfg.primaryColor,
                              ),
                            ),
                          ),
                          title: Text(
                            e['name'] ?? 'Scholar',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${e['testTitle']} • ${e['date']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: cfg.primaryColor.withAlpha(24),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${e['percent']}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: cfg.primaryColor,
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
// TEACHER APP: LIVE STUDENT COUNTER & 1-TAP PAID UNLOCK TAB
// ==========================================

class TeacherStudentsTab extends StatefulWidget {
  final String apiUrl;
  const TeacherStudentsTab({super.key, required this.apiUrl});

  @override
  State<TeacherStudentsTab> createState() => _TeacherStudentsTabState();
}

class _TeacherStudentsTabState extends State<TeacherStudentsTab> {
  final String _pin = '';
  String _packId = 'homesci_complete_jrf_combo';
  bool _loading = false;
  int _total = 0, _today = 0;
  List<Map<String, dynamic>> _students = [];
  final _emailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted || _loading || widget.apiUrl.trim().isEmpty) return;
    setState(() => _loading = true);
    final res = await GrowthApi.fetchTeacherStudents(widget.apiUrl, _pin);
    if (mounted) {
      setState(() {
        _loading = false;
        if (res != null) {
          _total = res['totalStudents'] ?? 0;
          _today = res['activeToday'] ?? 0;
          _students = List<Map<String, dynamic>>.from(
            (res['students'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e)),
          );
        } else {
          _students = []; _total = 0; _today = 0;
        }
      });
    }
  }

  Future<void> _changeAccess({required bool revoke}) async {
    if (_loading) return;
    final em = _emailCtrl.text.trim().toLowerCase();
    final pack = _packId;
    if (em.isEmpty || !_students.any((s) => (s['email'] ?? '').toString().trim().toLowerCase() == em)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Choose an existing registered test student from the list.')));
      return;
    }
    final confirmed = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(revoke ? 'Revoke test access?' : 'Grant complimentary test access?'),
      content:Text('Student: $em\nPack: $pack\n\nThis changes access in the staging database only. It does not change order status or verify a payment. Use only your own test accounts. A combo grant can still unlock individual packs.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(revoke?'Revoke access':'Grant access')),
      ],
    ));
    if (!mounted || confirmed != true || _loading) return;
    setState(() => _loading = true);
    final ok = await GrowthApi.unlockStudentPack(
      url:widget.apiUrl,pin:_pin,studentEmail:em,productId:pack,revoke:revoke,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok
      ? 'Test access change saved. Student must refresh access.'
      : 'Access change not confirmed. Refresh and check before retrying.')));
    if (ok) await _refresh();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.apiUrl.trim().isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Paste your Apps Script URL in 🎨 Design tab and Publish LIVE first!',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Live Student Counter Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF880E4F), Color(0xFF5E35B1)],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(children: [
                Text('$_total', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                const Text('Total Students', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
              Column(children: [
                Text('$_today', style: const TextStyle(color: Colors.amberAccent, fontSize: 26, fontWeight: FontWeight.bold)),
                const Text('Active Today', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                onPressed: _loading ? null : _refresh,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 1-Tap Unlock Paid Student by Gmail!
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Test access — complimentary grants only',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF880E4F)),
                ),
                const SizedBox(height: 8),
                const Text('Use only registered test accounts. These grants are separate from payment approval.'),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailCtrl,
                  enabled: !_loading,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Student Gmail Address',
                    hintText: 'student@gmail.com',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  isExpanded: true,
                  value: _packId,
                  items: const [
                    DropdownMenuItem(value: 'homesci_special_pyq_pdf', child: Text('10-Year PYQ Pack (₹199)')),
                    DropdownMenuItem(value: 'homesci_special_mock_series', child: Text('JRF Mock Series (₹299)')),
                    DropdownMenuItem(value: 'homesci_complete_jrf_combo', child: Text('Complete Combo (₹399 — Unlocks All)')),
                  ],
                  onChanged: _loading ? null : (v) { if (v != null) setState(() => _packId = v); },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
                    onPressed: _loading ? null : () => _changeAccess(revoke:false),
                    icon: const Icon(Icons.lock_open_rounded),
                    label: const Text('Grant test access'),
                  ),
                ),
                OutlinedButton.icon(onPressed:_loading?null:()=>_changeAccess(revoke:true),icon:const Icon(Icons.lock_outline),label:const Text('Revoke test access')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Text(
          'Registered Students (${_students.length})',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 6),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
        else
          ..._students.map((s) {
            final paid = (s['unlockedPacks'] ?? '').toString().trim().isNotEmpty;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: paid ? Colors.green.shade100 : Colors.pink.shade50,
                  child: Icon(
                    paid ? Icons.workspace_premium : Icons.person,
                    color: paid ? Colors.green.shade800 : const Color(0xFFC2185B),
                    size: 18,
                  ),
                ),
                onTap: () => setState(() => _emailCtrl.text = (s['email'] ?? '').toString()),
                title: Text(s['name'] ?? 'Scholar', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${s['email']} • Active: ${s['lastActive']}'),
                trailing: paid ? const Text('ACCESS ✓', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 11)) : null,
              ),
            );
          }),
      ],
    );
  }
}
