import 'package:flutter/material.dart';
import 'core.dart';
import 'cloud.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});
  @override
  State<CommunityScreen> createState() => _CommunityState();
}

class _CommunityState extends State<CommunityScreen> {
  @override
  void initState() { super.initState(); cloud.addListener(_r); }
  @override
  void dispose() { cloud.removeListener(_r); super.dispose(); }
  void _r() { if (mounted) setState(() {}); }

  @override
  Widget build(BuildContext c) {
    if (!cloud.signedIn) return const AuthScreen();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('المجتمع', 'Community')),
          actions: [
            if (cloud.isAdmin) IconButton(tooltip: tr('الإدارة', 'Admin'), icon: const Icon(Icons.admin_panel_settings), onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const AdminScreen()))),
            PopupMenuButton<String>(onSelected: (v) async { if (v == 'out') await cloud.signOut(); }, itemBuilder: (_) => [PopupMenuItem(value: 'out', child: Text(tr('تسجيل الخروج', 'Sign out')))]),
          ],
          bottom: TabBar(labelColor: Colors.white, unselectedLabelColor: Colors.white70, indicatorColor: kGold, tabs: [Tab(text: tr('منشورات', 'Posts')), Tab(text: tr('مزوّدو الخدمة', 'Providers')), Tab(text: tr('إعلانات', 'News'))]),
        ),
        body: Column(children: [
          if (!cloud.verified) _VerifyBanner(),
          const Expanded(child: TabBarView(children: [_Feed(col: 'posts'), _Providers(), _Feed(col: 'announcements')])),
        ]),
      ),
    );
  }
}

class _VerifyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext c) => Material(
        color: Colors.amber.shade100,
        child: ListTile(
          dense: true,
          leading: const Icon(Icons.mark_email_unread_outlined),
          title: Text(tr('فعّل بريدك: أرسلنا لك رابط تأكيد', 'Verify your email: we sent you a link'), style: const TextStyle(fontSize: 13)),
          trailing: TextButton(onPressed: () async { await cloud.reload(); if (c.mounted && !cloud.verified) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(tr('لم يتم التأكيد بعد', 'Not verified yet')))); }, child: Text(tr('تحقق', 'Check'))),
        ),
      );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  final em = TextEditingController(), pw = TextEditingController(), nm = TextEditingController();
  bool signUp = false, busy = false;
  String? err;

  Future<void> go() async {
    setState(() { busy = true; err = null; });
    final e = await cloud.auth(signUp, em.text, pw.text, nm.text);
    if (!mounted) return;
    setState(() { busy = false; err = e == null ? null : cloudErr(e); });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(tr('حسابك', 'Your account'))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Icon(Icons.groups_2_outlined, size: 64, color: kGold),
          const SizedBox(height: 8),
          Text(tr('انضم للمجتمع: شارك تجاربك، اطلع على مزوّدي الخدمة والإعلانات. التطبيق كله يعمل بدون حساب.', 'Join the community: share tips, see providers and news. The rest of the app works without an account.'), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          if (signUp) TextField(controller: nm, decoration: InputDecoration(labelText: tr('الاسم', 'Display name'), border: const OutlineInputBorder())),
          if (signUp) const SizedBox(height: 10),
          TextField(controller: em, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: tr('البريد الإلكتروني', 'Email'), border: const OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: pw, obscureText: true, decoration: InputDecoration(labelText: tr('كلمة المرور', 'Password'), border: const OutlineInputBorder())),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 14),
          FilledButton(onPressed: busy ? null : go, child: busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(signUp ? tr('إنشاء حساب', 'Create account') : tr('دخول', 'Sign in'))),
          TextButton(onPressed: () => setState(() { signUp = !signUp; err = null; }), child: Text(signUp ? tr('لدي حساب', 'I already have an account') : tr('حساب جديد', 'New account'))),
          if (!signUp) TextButton(onPressed: () async { final e = await cloud.resetPassword(em.text); if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(e == null ? tr('أرسلنا رابط إعادة التعيين', 'Reset link sent') : cloudErr(e)))); }, child: Text(tr('نسيت كلمة المرور', 'Forgot password'))),
        ]),
      );
}

class _Feed extends StatefulWidget {
  final String col;
  const _Feed({required this.col});
  @override
  State<_Feed> createState() => _FeedState();
}

class _FeedState extends State<_Feed> {
  List<Map<String, dynamic>>? items;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { final r = await cloud.list(widget.col); if (mounted) setState(() => items = r); }

  Future<void> post() async {
    final t = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: Text(tr('منشور جديد', 'New post')), content: TextField(controller: t, maxLines: 4, maxLength: 500), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('نشر', 'Post')))]));
    if (ok != true || t.text.trim().isEmpty) return;
    final e = await cloud.add('posts', {'text': t.text.trim()});
    if (!mounted) return;
    if (e != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(cloudErr(e))));
    load();
  }

  @override
  Widget build(BuildContext c) {
    final isPosts = widget.col == 'posts';
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: isPosts ? FloatingActionButton(onPressed: post, child: const Icon(Icons.edit)) : null,
      body: RefreshIndicator(
        onRefresh: load,
        child: items == null
            ? const Center(child: CircularProgressIndicator())
            : items!.isEmpty
                ? ListView(children: [Padding(padding: const EdgeInsets.all(40), child: Text(isPosts ? tr('لا منشورات بعد. كن الأول.', 'No posts yet. Be the first.') : tr('لا إعلانات حالياً', 'No announcements yet'), textAlign: TextAlign.center))])
                : ListView(padding: const EdgeInsets.all(12), children: [
                    for (final p in items!)
                      Card(
                        child: ListTile(
                          title: Text('${p['text'] ?? ''}'),
                          subtitle: Text('${p['author'] ?? ''}'),
                          trailing: (cloud.isAdmin || p['uid'] == cloud.uid) ? IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await cloud.remove(widget.col, p['_id']); load(); }) : null,
                        ),
                      ),
                  ]),
      ),
    );
  }
}

class _Providers extends StatefulWidget {
  const _Providers();
  @override
  State<_Providers> createState() => _ProvState();
}

class _ProvState extends State<_Providers> {
  List<Map<String, dynamic>>? items;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { final r = await cloud.list('providers', status: 'approved'); if (mounted) setState(() => items = r); }

  Future<void> submit() async {
    final n = TextEditingController(), k = TextEditingController(), city = TextEditingController(), ct = TextEditingController(), d = TextEditingController();
    Widget f(TextEditingController t, String l, {int lines = 1}) => Padding(padding: const EdgeInsets.only(bottom: 8), child: TextField(controller: t, maxLines: lines, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder())));
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(tr('أضف خدمتك', 'List your service')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [f(n, tr('الاسم', 'Name')), f(k, tr('النوع (مرشد، فندق، رحلات…)', 'Type (guide, hotel, tours...)')), f(city, tr('المدينة', 'City')), f(ct, tr('وسيلة التواصل', 'Contact')), f(d, tr('وصف', 'Description'), lines: 3), Text(tr('تظهر بعد مراجعة الإدارة. لا نتحقق من الأسعار أو الجودة.', 'Shown after admin review. We do not verify prices or quality.'), style: const TextStyle(fontSize: 11))])),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('إرسال', 'Submit')))],
    ));
    if (ok != true || n.text.trim().isEmpty) return;
    final e = await cloud.add('providers', {'name': n.text.trim(), 'kind': k.text.trim(), 'city': city.text.trim(), 'contact': ct.text.trim(), 'desc': d.text.trim(), 'status': 'pending'});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e == null ? tr('أُرسل للمراجعة', 'Sent for review') : cloudErr(e))));
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(onPressed: submit, icon: const Icon(Icons.add_business), label: Text(tr('أضف خدمة', 'Add service'))),
        body: RefreshIndicator(
          onRefresh: load,
          child: items == null
              ? const Center(child: CircularProgressIndicator())
              : items!.isEmpty
                  ? ListView(children: [Padding(padding: const EdgeInsets.all(40), child: Text(tr('لا مزودين معتمدين بعد', 'No approved providers yet'), textAlign: TextAlign.center))])
                  : ListView(padding: const EdgeInsets.all(12), children: [
                      for (final p in items!) Card(child: ListTile(title: Text('${p['name']}'), subtitle: Text('${p['kind']} · ${p['city']}\n${p['desc']}\n${p['contact']}'), isThreeLine: true)),
                    ]),
        ),
      );
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminState();
}

class _AdminState extends State<AdminScreen> {
  List<Map<String, dynamic>>? pending;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { final r = await cloud.list('providers', status: 'pending'); if (mounted) setState(() => pending = r); }

  Future<void> announce() async {
    final t = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: Text(tr('إعلان جديد', 'New announcement')), content: TextField(controller: t, maxLines: 4), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('نشر', 'Publish')))]));
    if (ok != true || t.text.trim().isEmpty) return;
    final e = await cloud.add('announcements', {'text': t.text.trim()});
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e == null ? tr('تم النشر', 'Published') : cloudErr(e))));
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(tr('الإدارة', 'Admin'))),
        floatingActionButton: FloatingActionButton.extended(onPressed: announce, icon: const Icon(Icons.campaign), label: Text(tr('إعلان', 'Announce'))),
        body: pending == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(12), children: [
                Text(tr('طلبات مزودي الخدمة بانتظار المراجعة', 'Provider requests awaiting review'), style: const TextStyle(fontWeight: FontWeight.bold)),
                if (pending!.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(tr('لا طلبات', 'Nothing pending'))),
                for (final p in pending!)
                  Card(child: ListTile(
                    title: Text('${p['name']}'),
                    subtitle: Text('${p['kind']} · ${p['city']}\n${p['desc']}\n${p['contact']}'),
                    isThreeLine: true,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), onPressed: () async { await cloud.setStatus('providers', p['_id'], 'approved'); load(); }),
                      IconButton(icon: const Icon(Icons.cancel, color: Colors.red), onPressed: () async { await cloud.remove('providers', p['_id']); load(); }),
                    ]),
                  )),
              ]),
      );
}
