// Free Firebase (Spark) via REST: accounts, community, provider listings, admin.
// The web API key below is a public client identifier (it ships inside every
// Firebase app); access is enforced by Firestore security rules, not the key.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'core.dart';

const _key = 'AIzaSyAwBqXYUqjbTjUgP-jUTTPrEm-waWLo8NI';
const _proj = 'egypt-discover-6b2db';
const adminEmail = String.fromEnvironment('ADMIN_EMAIL', defaultValue: 'hmada12hoka@gmail.com');
const _fs = 'https://firestore.googleapis.com/v1/projects/$_proj/databases/(default)/documents';

class Cloud extends ChangeNotifier {
  String? idToken, refreshToken, uid, email, name;
  bool verified = false;
  bool get signedIn => idToken != null;
  bool get isAdmin => signedIn && adminEmail.isNotEmpty && email?.toLowerCase() == adminEmail.toLowerCase();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    refreshToken = p.getString('cl_rt');
    name = p.getString('cl_name');
    if (refreshToken != null) { await _refresh(); }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    if (refreshToken == null) { await p.remove('cl_rt'); await p.remove('cl_name'); } else { await p.setString('cl_rt', refreshToken!); if (name != null) await p.setString('cl_name', name!); }
  }

  String _err(http.Response r) {
    try { final m = (jsonDecode(r.body)['error']['message'] ?? '').toString(); return m; } catch (_) { return 'HTTP ${r.statusCode}'; }
  }

  Future<bool> _refresh() async {
    try {
      final r = await http.post(Uri.parse('https://securetoken.googleapis.com/v1/token?key=$_key'), headers: {'Content-Type': 'application/x-www-form-urlencoded'}, body: 'grant_type=refresh_token&refresh_token=$refreshToken').timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) { return false; }
      final j = jsonDecode(r.body);
      idToken = j['id_token']; refreshToken = j['refresh_token']; uid = j['user_id'];
      await _lookup();
      notifyListeners();
      return true;
    } catch (_) { return false; }
  }

  Future<void> _lookup() async {
    final r = await http.post(Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=$_key'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'idToken': idToken}));
    if (r.statusCode == 200) {
      final u = (jsonDecode(r.body)['users'] as List).first;
      email = u['email']; verified = u['emailVerified'] == true; name = (u['displayName'] ?? name ?? (email ?? '').split('@').first);
    }
  }

  /// Returns null on success or an error code string.
  Future<String?> auth(bool signUp, String em, String pw, String display) async {
    try {
      final r = await http.post(Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:${signUp ? 'signUp' : 'signInWithPassword'}?key=$_key'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': em.trim(), 'password': pw, 'returnSecureToken': true})).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return _err(r);
      final j = jsonDecode(r.body);
      idToken = j['idToken']; refreshToken = j['refreshToken']; uid = j['localId'];
      if (signUp && display.trim().isNotEmpty) {
        await http.post(Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:update?key=$_key'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'idToken': idToken, 'displayName': display.trim(), 'returnSecureToken': false}));
        name = display.trim();
        await sendVerify();
      }
      await _lookup();
      await _save();
      notifyListeners();
      return null;
    } catch (e) { return 'NETWORK'; }
  }

  Future<void> sendVerify() async {
    try { await http.post(Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$_key'), headers: {'Content-Type': 'application/json', 'X-Firebase-Locale': _loc}, body: jsonEncode({'requestType': 'VERIFY_EMAIL', 'idToken': idToken})); } catch (_) {}
  }

  Future<String?> resetPassword(String em) async {
    try {
      final r = await http.post(Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$_key'), headers: {'Content-Type': 'application/json', 'X-Firebase-Locale': _loc}, body: jsonEncode({'requestType': 'PASSWORD_RESET', 'email': em.trim()}));
      return r.statusCode == 200 ? null : _err(r);
    } catch (_) { return 'NETWORK'; }
  }

  Future<void> signOut() async { idToken = null; refreshToken = null; uid = null; email = null; verified = false; await _save(); notifyListeners(); }

  Future<void> reload() async { if (refreshToken != null) await _refresh(); }

  // ---- Firestore helpers ----
  String get _loc => S.ar ? 'ar' : 'en';
  Map<String, String> get _h => {'Content-Type': 'application/json', if (idToken != null) 'Authorization': 'Bearer $idToken'};

  dynamic _val(Map v) {
    if (v.containsKey('stringValue')) return v['stringValue'];
    if (v.containsKey('integerValue')) return int.tryParse(v['integerValue']) ?? 0;
    if (v.containsKey('booleanValue')) return v['booleanValue'];
    if (v.containsKey('doubleValue')) return v['doubleValue'];
    return null;
  }

  Map<String, dynamic> _doc(Map d) {
    final f = (d['fields'] ?? {}) as Map;
    final o = <String, dynamic>{for (final e in f.entries) e.key: _val(e.value as Map)};
    o['_id'] = (d['name'] as String).split('/').last;
    return o;
  }

  Map _enc(Map<String, dynamic> m) => {'fields': {for (final e in m.entries) e.key: e.value is int ? {'integerValue': '${e.value}'} : e.value is bool ? {'booleanValue': e.value} : {'stringValue': '${e.value}'}}};

  Future<List<Map<String, dynamic>>> list(String col, {String? status}) async {
    try {
      http.Response r;
      if (status != null) {
        r = await http.post(Uri.parse('$_fs:runQuery'), headers: _h, body: jsonEncode({'structuredQuery': {'from': [{'collectionId': col}], 'where': {'fieldFilter': {'field': {'fieldPath': 'status'}, 'op': 'EQUAL', 'value': {'stringValue': status}}}, 'limit': 100}}));
        if (r.statusCode != 200) return [];
        return [for (final x in jsonDecode(r.body) as List) if (x['document'] != null) _doc(x['document'])]..sort((a, b) => ((b['ts'] ?? 0) as int).compareTo((a['ts'] ?? 0) as int));
      }
      r = await http.get(Uri.parse('$_fs/$col?pageSize=100'), headers: _h).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return [];
      final docs = (jsonDecode(r.body)['documents'] ?? []) as List;
      return [for (final d in docs) _doc(d)]..sort((a, b) => ((b['ts'] ?? 0) as int).compareTo((a['ts'] ?? 0) as int));
    } catch (_) { return []; }
  }

  Future<String?> add(String col, Map<String, dynamic> data) async {
    try {
      final r = await http.post(Uri.parse('$_fs/$col'), headers: _h, body: jsonEncode(_enc({...data, 'uid': uid ?? '', 'author': name ?? '', 'ts': DateTime.now().millisecondsSinceEpoch})));
      return r.statusCode == 200 ? null : _err(r);
    } catch (_) { return 'NETWORK'; }
  }

  Future<String?> setStatus(String col, String id, String status) async {
    try {
      final r = await http.patch(Uri.parse('$_fs/$col/$id?updateMask.fieldPaths=status'), headers: _h, body: jsonEncode(_enc({'status': status})));
      return r.statusCode == 200 ? null : _err(r);
    } catch (_) { return 'NETWORK'; }
  }

  Future<String?> remove(String col, String id) async {
    try {
      final r = await http.delete(Uri.parse('$_fs/$col/$id'), headers: _h);
      return r.statusCode == 200 ? null : _err(r);
    } catch (_) { return 'NETWORK'; }
  }
}

final cloud = Cloud();

String cloudErr(String e) {
  if (e.contains('EMAIL_EXISTS')) return tr('هذا البريد مسجل بالفعل', 'This email is already registered');
  if (e.contains('INVALID_LOGIN') || e.contains('INVALID_PASSWORD') || e.contains('EMAIL_NOT_FOUND')) return tr('البريد أو كلمة المرور غير صحيحة', 'Wrong email or password');
  if (e.contains('WEAK_PASSWORD')) return tr('كلمة المرور ضعيفة (6 أحرف على الأقل)', 'Password too weak (min 6 characters)');
  if (e.contains('INVALID_EMAIL')) return tr('بريد غير صالح', 'Invalid email');
  if (e.contains('PERMISSION_DENIED')) return tr('غير مسموح', 'Not allowed');
  if (e.contains('NETWORK')) return tr('تحقق من الإنترنت', 'Check your internet connection');
  return tr('حدث خطأ. حاول مرة أخرى', 'Something went wrong. Try again') + ' ($e)';
}
