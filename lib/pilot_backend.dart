import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Staging only. No API keys or privileged credentials belong in the APK.
class PilotBackend {
  static const endpoint = 'https://script.google.com/macros/s/AKfycbw-LvtasW5B--xF0qQa70yhTlKgDs_-1Ioz33SAHtxax94zOpkKKkx9PJjWdRkr80Aq/exec';
  static const webClientId = '678623794666-vkghfidbgc0413n5anl973ofqij4i87e.apps.googleusercontent.com';
  static const _signedOutKey = 'google_session_explicit_logout_v1';
  static const _accountHintKey = 'google_session_account_hint_v1';
  static Future<void>? _initialization;
  static GoogleSignInAccount? _account;
  static Future<GoogleSignInAccount?>? _restoring;
  static int _generation = 0;
  static String? get email => _account?.email.toLowerCase();
  static bool get signedIn => _account != null;

  static Future<void> _initialize() =>
      _initialization ??= GoogleSignIn.instance.initialize(serverClientId: webClientId);

  static bool _usable(GoogleSignInAccount account) {
    final token = account.authentication.idToken;
    return token != null && token.isNotEmpty;
  }

  // This is only an expiry hint for refreshing the Google credential.
  // The backend, not the APK, verifies the token and authorizes requests.
  static bool _expiresSoon(String token) {
    try {
      final parts = token.split('.');
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map;
      final expiry = claims['exp'] as num;
      return expiry <= DateTime.now().millisecondsSinceEpoch ~/ 1000 + 120;
    } catch (_) { return true; }
  }

  static Future<GoogleSignInAccount?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_signedOutKey) == true) return null;
    if (_account != null && _usable(_account!) && !_expiresSoon(_account!.authentication.idToken!)) {
      return _account;
    }
    final pending = _restoring;
    if (pending != null) return pending;
    final generation = _generation;
    final expected = email ?? prefs.getString(_accountHintKey);
    final future = _restore(expected, generation);
    _restoring = future;
    try { return await future; }
    finally { if (identical(_restoring, future)) _restoring = null; }
  }

  static Future<GoogleSignInAccount?> _restore(String? expected, int generation) async {
    try {
      await _initialize();
      final future = GoogleSignIn.instance.attemptLightweightAuthentication();
      // The Android APK returns a Future. Do not assume a saved email is proof
      // of a signed-in account on platforms where the operation is event-only.
      if (future == null) return null;
      final account = await future;
      if (generation != _generation || account == null || !_usable(account)) return null;
      if (expected != null && account.email.toLowerCase() != expected) return null;
      final prefs = await SharedPreferences.getInstance();
      if (generation != _generation || prefs.getBool(_signedOutKey) == true) return null;
      await prefs.setString(_accountHintKey, account.email.toLowerCase());
      if (generation != _generation) return null;
      _account = account;
      return account;
    } catch (_) { return null; }
  }

  static Future<GoogleSignInAccount> signIn() async {
    final generation = ++_generation;
    await _initialize();
    final account = await GoogleSignIn.instance.authenticate();
    if (!_usable(account)) throw StateError('Google ID token unavailable.');
    if (generation != _generation) throw StateError('Account changed.');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accountHintKey, account.email.toLowerCase());
    if (generation != _generation) throw StateError('Account changed.');
    await prefs.setBool(_signedOutKey, false);
    if (generation != _generation) throw StateError('Account changed.');
    _account = account;
    return account;
  }

  static Future<void> signOut() async {
    ++_generation;
    _account = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_signedOutKey, true);
      await prefs.remove(_accountHintKey);
    } finally {
      try { await _initialize(); await GoogleSignIn.instance.signOut(); } catch (_) {}
    }
  }

  static Future<Map<String, dynamic>> post(Map<String, dynamic> body) async {
    final original = _account;
    final generation = _generation;
    if (original == null) throw StateError('Sign in with Google first.');
    var token = original.authentication.idToken;
    if (token == null || token.isEmpty || _expiresSoon(token)) {
      final restored = await restoreSession();
      if (restored == null || restored.id != original.id || generation != _generation) {
        throw StateError('Google session needs to be restored. Please retry.');
      }
      token = restored.authentication.idToken;
    }
    if (token == null || token.isEmpty || _expiresSoon(token)) throw StateError('Google login expired. Please reconnect.');
    // Always send credentials only to this explicit, trusted staging endpoint.
    // Apps Script ContentService responds using a GET redirect, never resend the POST.
    final client = http.Client();
    try {
      final request = http.Request('POST', Uri.parse(endpoint))
        ..followRedirects = false
        ..headers['Content-Type'] = 'text/plain; charset=utf-8'
        ..body = jsonEncode({...body, 'idToken': token});
      final streamed = await client.send(request).timeout(const Duration(seconds: 35));
      var response = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 35));
      if ([301, 302, 303].contains(response.statusCode)) {
        final next = Uri.parse(response.headers['location'] ?? '');
        if (next.scheme != 'https' || next.host != 'script.googleusercontent.com') {
          throw StateError('Unexpected backend redirect.');
        }
        response = await client.get(next).timeout(const Duration(seconds: 35));
      }
      if (response.statusCode != 200) throw StateError('Backend unavailable.');
      final result = jsonDecode(response.body) as Map<String, dynamic>;
      if (generation != _generation || _account?.id != original.id) throw StateError('Account changed during request.');
      return result;
    } finally {
      client.close();
    }
  }
}
