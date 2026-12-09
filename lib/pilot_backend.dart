import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PilotIdentity {
  final String email;
  final String? displayName;
  const PilotIdentity(this.email,this.displayName);
}
class PilotSessionException implements Exception {
  final String code;
  const PilotSessionException(this.code);
}

/// Staging only. Google is invoked ONLY by an explicit sign-in button.
/// A server-issued/verified bearer is kept in Android Keystore-backed storage.
class PilotBackend {
  static const endpoint = 'https://script.google.com/macros/s/AKfycbw-LvtasW5B--xF0qQa70yhTlKgDs_-1Ioz33SAHtxax94zOpkKKkx9PJjWdRkr80Aq/exec';
  static const webClientId = '678623794666-vkghfidbgc0413n5anl973ofqij4i87e.apps.googleusercontent.com';
  static const _signedOutKey='google_session_explicit_logout_v1';
  static const _sessionKey='simmee_verified_session_v1';
  static const _storage=FlutterSecureStorage();
  static Future<void>? _initialization;
  static PilotIdentity? _account;
  static String? _token;
  static int _generation=0;
  static void Function()? onSessionInvalidated;
  static String? get email=>_account?.email;
  static bool get signedIn=>_account!=null && _token!=null;

  static Future<void> _initialize() =>
      _initialization ??= GoogleSignIn.instance.initialize(serverClientId:webClientId);

  static String _randomToken() {
    final random=Random.secure();
    return base64Url.encode(List<int>.generate(32,(_)=>random.nextInt(256))).replaceAll('=','');
  }
  static PilotIdentity _identity(Map<String,dynamic> data) {
    final email=data['email'];
    if(data['ok']!=true||email is! String||email.isEmpty||!email.contains('@')) {
      throw PilotSessionException(data['error']?.toString()??'SESSION_CHECK_FAILED');
    }
    return PilotIdentity(email.trim().toLowerCase(),data['name'] is String?data['name'] as String:null);
  }
  static Future<void> _clearLocal() async {
    final p=await SharedPreferences.getInstance();
    if(!await p.setBool(_signedOutKey,true)) throw const PilotSessionException('LOCAL_LOGOUT_FAILED');
    await _storage.delete(key:_sessionKey);
    await p.remove('google_session_account_hint_v1');
  }
  static Future<PilotIdentity?> restoreSession() async {
    final generation=_generation;
    if(signedIn)return _account;
    final p=await SharedPreferences.getInstance();
    if(p.getBool(_signedOutKey)==true)return null;
    final token=await _storage.read(key:_sessionKey);
    if(token==null||token.isEmpty)return null;
    final data=await _request({'action':'session_check','sessionToken':token});
    if(generation!=_generation)return null;
    if(data['error']=='SESSION_INVALID') {
      await _clearLocal();
      return null;
    }
    if(data['error']=='AUTH_FAILED'||data['error']=='UNKNOWN_ACTION') {
      // An older deployment is not proof that a previously stored session expired.
      throw const PilotSessionException('SESSION_BACKEND_SETUP_REQUIRED');
    }
    final identity=_identity(data);
    if(generation!=_generation)return null;
    _token=token;_account=identity;
    return identity;
  }
  static Future<PilotIdentity> signIn() async {
    final generation=++_generation;
    await _initialize();
    final google=await GoogleSignIn.instance.authenticate();
    final idToken=google.authentication.idToken;
    if(idToken==null||idToken.isEmpty)throw const PilotSessionException('GOOGLE_TOKEN_MISSING');
    final token=_randomToken();
    final data=await _request({'action':'session_issue','idToken':idToken,'newSessionToken':token});
    if(data['error']=='UNKNOWN_ACTION')throw const PilotSessionException('SESSION_BACKEND_SETUP_REQUIRED');
    final identity=_identity(data);
    if(identity.email!=google.email.toLowerCase()||generation!=_generation) {
      throw const PilotSessionException('ACCOUNT_CHANGED');
    }
    final p=await SharedPreferences.getInstance();
    // Write the secure bearer before enabling automatic restoration.
    await _storage.write(key:_sessionKey,value:token);
    if(generation!=_generation)throw const PilotSessionException('ACCOUNT_CHANGED');
    if(!await p.setBool(_signedOutKey,false))throw const PilotSessionException('SESSION_SAVE_FAILED');
    if(generation!=_generation)throw const PilotSessionException('ACCOUNT_CHANGED');
    _token=token;_account=identity;
    return identity;
  }
  static Future<void> signOut() async {
    ++_generation;
    var token=_token;
    _token=null;_account=null;
    // A failed startup check may have left the credential only in secure storage.
    // Recover it solely to revoke it, never to sign back in.
    if(token==null) {
      try { token=await _storage.read(key:_sessionKey); } catch (_) {}
    }
    // Local logout takes precedence, including when there is no network.
    await _clearLocal();
    if(token!=null) {
      try {await _request({'action':'session_logout','sessionToken':token}).timeout(const Duration(seconds:8));}
      catch (_) {} // Offline server revocation is best effort; local credential is deleted.
    }
    try {await _initialize();await GoogleSignIn.instance.signOut();}catch(_){}
  }
  static Future<void> _invalidate(int generation) async {
    if(generation!=_generation)return;
    ++_generation;_token=null;_account=null;
    try {await _clearLocal();} finally {onSessionInvalidated?.call();}
  }
  static Future<Map<String,dynamic>> post(Map<String,dynamic> body) async {
    final token=_token, generation=_generation;
    if(token==null||_account==null)throw const PilotSessionException('SIGN_IN_REQUIRED');
    final data=await _request({...body,'sessionToken':token});
    if(generation!=_generation||_token!=token)throw const PilotSessionException('ACCOUNT_CHANGED');
    if(data['error']=='SESSION_INVALID')await _invalidate(generation);
    return data;
  }
  static Future<Map<String,dynamic>> _request(Map<String,dynamic> body) async {
    // Always send credentials only to this explicit, trusted staging endpoint.
    // Apps Script ContentService responds using a GET redirect, never resend the POST.
    final client = http.Client();
    try {
      final request = http.Request('POST', Uri.parse(endpoint))
        ..followRedirects = false
        ..headers['Content-Type'] = 'text/plain; charset=utf-8'
        ..body = jsonEncode(body);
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

      return result;
    } finally {
      client.close();
    }
  }
}
