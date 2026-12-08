import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// Staging only. No API keys or privileged credentials belong in the APK.
class PilotBackend {
  static const endpoint = 'https://script.google.com/macros/s/AKfycbw-LvtasW5B--xF0qQa70yhTlKgDs_-1Ioz33SAHtxax94zOpkKKkx9PJjWdRkr80Aq/exec';
  static const webClientId = '678623794666-vkghfidbgc0413n5anl973ofqij4i87e.apps.googleusercontent.com';
  static Future<void>? _initialization;
  static GoogleSignInAccount? _account;
  static String? get email => _account?.email.toLowerCase();
  static bool get signedIn => _account != null;

  static Future<GoogleSignInAccount> signIn() async {
    await (_initialization ??= GoogleSignIn.instance.initialize(serverClientId: webClientId));
    final account = await GoogleSignIn.instance.authenticate();
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) {
      await GoogleSignIn.instance.signOut();
      throw StateError('Google ID token unavailable.');
    }
    _account = account;
    return account;
  }

  static Future<void> signOut() async {
    _account = null;
    try { await GoogleSignIn.instance.signOut(); } catch (_) {}
  }

  static Future<Map<String, dynamic>> post(Map<String, dynamic> body) async {
    final account = _account;
    if (account == null) throw StateError('Sign in with Google first.');
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) throw StateError('Google login expired.');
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
      if (!identical(_account, account)) throw StateError('Account changed during request.');
      return result;
    } finally {
      client.close();
    }
  }
}
