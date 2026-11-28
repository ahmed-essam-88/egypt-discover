import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core.dart';
import 'ai_tools.dart';
import 'community.dart';

// ============ shared widgets ============
Future<void> openUrl(String u) async {
  try { await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication); } catch (_) {}
}

void snack(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 96});
  @override
  Widget build(BuildContext c) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset('assets/icon/icon.png', width: size, height: size, fit: BoxFit.cover),
      );
}

/// Subtle pharaonic border pattern: repeating stepped diamonds.
class PatternPainter extends CustomPainter {
  final Color color;
  PatternPainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.2;
    const step = 28.0;
    for (double x = 0; x < s.width + step; x += step) {
      for (double y = 0; y < s.height + step; y += step) {
        final path = ui.Path()..moveTo(x, y - 9)..lineTo(x + 9, y)..lineTo(x, y + 9)..lineTo(x - 9, y)..close();
        canvas.drawPath(path, p);
      }
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class PlaceImage extends StatelessWidget {
  final String? url;
  final double? h, w;
  final BorderRadius? radius;
  const PlaceImage(this.url, {super.key, this.h, this.w, this.radius});
  @override
  Widget build(BuildContext c) {
    final ph = Container(
      height: h, width: w,
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [kNavy2, kNavy], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: CustomPaint(painter: PatternPainter(kGold.withValues(alpha: 0.25))),
    );
    Widget img = url == null
        ? ph
        : Image.network(url!, height: h, width: w, fit: BoxFit.cover,
            loadingBuilder: (c, child, pr) => pr == null ? child : Stack(children: [ph, const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: kGold)))]),
            errorBuilder: (c, e, s) => ph);
    return ClipRRect(borderRadius: radius ?? BorderRadius.circular(18), child: img);
  }
}

class PlaceCard extends StatelessWidget {
  final Place p;
  final double w;
  const PlaceCard(this.p, {super.key, this.w = 170});
  @override
  Widget build(BuildContext c) => GestureDetector(
        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => DetailScreen(p))),
        child: Container(
          width: w, margin: const EdgeInsetsDirectional.only(end: 12),
          decoration: BoxDecoration(color: Theme.of(c).cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              PlaceImage(p.img, h: 110, w: w, radius: const BorderRadius.vertical(top: Radius.circular(20))),
              if (S.fav.contains(p.id)) const Positioned(top: 8, right: 8, child: Icon(Icons.favorite, color: kGold2, size: 20)),
            ]),
            Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 3),
              Text(govOf(p.gov).name, style: TextStyle(fontSize: 12, color: Theme.of(c).hintColor)),
            ])),
          ]),
        ),
      );
}

class PlaceTile extends StatelessWidget {
  final Place p;
  final String? trailing;
  const PlaceTile(this.p, {super.key, this.trailing});
  @override
  Widget build(BuildContext c) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        leading: SizedBox(width: 64, height: 64, child: PlaceImage(p.img, h: 64, w: 64, radius: BorderRadius.circular(14))),
        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${govOf(p.gov).name} · ${catOf(p.cat).name}', style: const TextStyle(fontSize: 12)),
        trailing: trailing != null ? Text(trailing!, style: const TextStyle(color: kGold, fontWeight: FontWeight.w700)) : const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => DetailScreen(p))),
      );
}

Widget sectionTitle(String t, {VoidCallback? onAll}) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Row(children: [
        Container(width: 4, height: 18, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Expanded(child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        if (onAll != null) TextButton(onPressed: onAll, child: Text(tr('الكل', 'See all'))),
      ]),
    );

Widget hlist(List<Place> l) => SizedBox(height: 190, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: l.map((p) => PlaceCard(p)).toList()));

Widget note(String t, {IconData icon = Icons.info_outline}) => Container(
      margin: const EdgeInsets.symmetric(vertical: 8), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kGold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14), border: Border.all(color: kGold.withValues(alpha: 0.4))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, size: 18, color: kGold), const SizedBox(width: 8), Expanded(child: Text(t, style: const TextStyle(fontSize: 12.5, height: 1.4)))]),
    );

// ============ gate: splash + onboarding ============
class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> with SingleTickerProviderStateMixin {
  late AnimationController ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
  bool splash = true;
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 2200), () { if (mounted) setState(() => splash = false); });
  }
  @override
  void dispose() { ac.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) {
    if (splash) {
      return Scaffold(
        backgroundColor: kNavy,
        body: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: PatternPainter(kGold.withValues(alpha: 0.10)))),
          Center(child: FadeTransition(opacity: ac, child: ScaleTransition(scale: Tween(begin: 0.8, end: 1.0).animate(CurvedAnimation(parent: ac, curve: Curves.easeOutBack)), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BrandMark(size: 140),
            const SizedBox(height: 22),
            const Text('EGYPT DISCOVER', style: TextStyle(color: kGold2, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 3)),
            const SizedBox(height: 8),
            Text(core('tagline'), textAlign: TextAlign.center, style: const TextStyle(color: kSand, fontSize: 14)),
          ])))),
        ]),
      );
    }
    return S.onboarded ? const Shell() : const Onboarding();
  }
}

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnbState();
}

class _OnbState extends State<Onboarding> {
  final pc = PageController();
  int i = 0;
  @override
  Widget build(BuildContext c) {
    final pages = [
      (Icons.account_balance, tr('استكشف ١٢٨ مكاناً في كل المحافظات الـ٢٧', 'Explore 128 places across all 27 governorates'), tr('أسماء بالعربية والإنجليزية وإحداثيات حقيقية ومصادر لكل معلومة.', 'Arabic and English names, real coordinates and a source for every fact.')),
      (Icons.map_outlined, tr('خريطة وخطة رحلة', 'Map and trip planner'), tr('خريطة OpenStreetMap، فنادق ومطاعم ومستشفيات قريبة، وخطة رحلة بمسافات حقيقية.', 'OpenStreetMap, nearby hotels, restaurants and hospitals, and a trip plan with real distances.')),
      (Icons.shield_outlined, tr('أمانك أولاً', 'Safety first'), tr('أرقام الطوارئ الرسمية بضغطة واحدة. التطبيق لا يحل محل الخدمات الرسمية.', 'Official emergency numbers one tap away. The app does not replace official services.')),
    ];
    return Scaffold(
      backgroundColor: kNavy,
      body: SafeArea(child: Column(children: [
        Align(alignment: AlignmentDirectional.centerEnd, child: PopupMenuButton<String>(
          icon: const Icon(Icons.language, color: kGold2),
          onSelected: S.setLang,
          itemBuilder: (_) => langs.entries.map((e) => PopupMenuItem(value: e.key, child: Text(e.value))).toList(),
        )),
        Expanded(child: PageView(controller: pc, onPageChanged: (v) => setState(() => i = v), children: pages.map((p) => Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(28), decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withValues(alpha: 0.15), border: Border.all(color: kGold, width: 2)), child: Icon(p.$1, size: 64, color: kGold2)),
          const SizedBox(height: 32),
          Text(p.$2, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Text(p.$3, textAlign: TextAlign.center, style: const TextStyle(color: kSand, fontSize: 15, height: 1.5)),
        ]))).toList())),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (k) => AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.all(4), width: i == k ? 24 : 8, height: 8, decoration: BoxDecoration(color: i == k ? kGold : Colors.white24, borderRadius: BorderRadius.circular(4))))),
        Padding(padding: const EdgeInsets.all(24), child: SizedBox(width: double.infinity, child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, padding: const EdgeInsets.all(16)),
          onPressed: () { if (i < 2) { pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut); } else { S.onboarded = true; S.commit(); } },
          child: Text(i < 2 ? tr('التالي', 'Next') : tr('ابدأ الاستكشاف', 'Start exploring'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ))),
      ])),
    );
  }
}

// ============ shell ============
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  @override
  Widget build(BuildContext c) {
    final pages = [const HomeTab(), const ExploreTab(), const MapTab(), const TripsTab(), const MoreTab()];
    return Scaffold(
      body: IndexedStack(index: i, children: pages),
      bottomNavigationBar: _NavBar(index: i, onTap: (v) => setState(() => i = v)),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _NavBar({required this.index, required this.onTap});
  @override
  Widget build(BuildContext c) {
    final items = <(IconData, IconData, String)>[
      (Icons.home_outlined, Icons.home, core('home')),
      (Icons.explore_outlined, Icons.explore, core('explore')),
      (Icons.map_outlined, Icons.map, core('map')),
      (Icons.luggage_outlined, Icons.luggage, core('trips')),
      (Icons.apps, Icons.apps, core('more')),
    ];
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            for (var k = 0; k < items.length; k++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(k),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
                      decoration: BoxDecoration(color: k == index ? kGold.withValues(alpha: 0.3) : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                      child: Icon(k == index ? items[k].$2 : items[k].$1, color: k == index ? kNavy : Colors.black54, size: 24),
                    ),
                    const SizedBox(height: 2),
                    Text(items[k].$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: k == index ? FontWeight.w800 : FontWeight.w500, color: k == index ? kNavy : Colors.black54)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ============ home ============
const featuredIds = ['giza-pyramid-complex', 'great-sphinx-of-giza', 'grand-egyptian-museum', 'karnak', 'abu-simbel-temples', 'philae', 'bibliotheca-alexandrina', 'valley-of-the-kings', 'siwa-oasis', 'saint-catherine-s-monastery', 'egyptian-museum', 'khan-el-khalili'];

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeState();
}

class _HomeState extends State<HomeTab> {
  List<Place>? near;
  bool locating = false;
  Map<String, dynamic>? wx;
  @override
  void initState() { super.initState(); _wx(30.0444, 31.2357); }
  Future<void> _wx(double la, double lo) async {
    try {
      final r = await http.get(Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$la&longitude=$lo&current=temperature_2m,weather_code,wind_speed_10m&timezone=auto')).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200 && mounted) setState(() => wx = jsonDecode(r.body)['current']);
    } catch (_) {}
  }
  Future<void> _nearby() async {
    setState(() => locating = true);
    final pos = await getPos();
    if (!mounted) return;
    if (pos == null) { setState(() => locating = false); snack(context, tr('لم يتم السماح بالموقع', 'Location not available or not allowed')); return; }
    final l = places.where((p) => p.hasCoords).toList()..sort((a, b) => km(pos.latitude, pos.longitude, a.lat!, a.lon!).compareTo(km(pos.latitude, pos.longitude, b.lat!, b.lon!)));
    setState(() { near = l.take(8).toList(); locating = false; });
    _wx(pos.latitude, pos.longitude);
  }
  @override
  Widget build(BuildContext c) {
    final feat = featuredIds.map(placeById).whereType<Place>().toList();
    final m = modeOf(S.mode);
    final rec = places.where((p) => m.cats.contains(p.cat) && p.img != null).take(10).toList();
    final recent = S.recent.map(placeById).whereType<Place>().toList();
    final counts = <String, int>{};
    for (final p in places) { counts[p.gov] = (counts[p.gov] ?? 0) + 1; }
    final quiet = places.where((p) => (counts[p.gov] ?? 0) <= 4 && p.cat != 'city' && p.img != null).take(10).toList();
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(child: Container(
        height: 330,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [kNavy, kNavy2], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: Stack(children: [
          if (feat.isNotEmpty && feat.first.img != null) Positioned.fill(child: Opacity(opacity: 0.45, child: Image.network(feat.first.img!, fit: BoxFit.cover, errorBuilder: (c, e, s) => const SizedBox()))),
          Positioned.fill(child: CustomPaint(painter: PatternPainter(kGold.withValues(alpha: 0.10)))),
          Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, kNavy.withValues(alpha: 0.85)])))),
          SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const BrandMark(size: 40), const SizedBox(width: 10),
              const Expanded(child: Text('EGYPT DISCOVER', style: TextStyle(color: kGold2, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 15))),
              if (wx != null) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)), child: Text('${(wx!['temperature_2m'] as num).round()}°C', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
              IconButton(icon: const Icon(Icons.sos, color: Colors.redAccent), onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const EmergencyScreen()))),
            ]),
            const Spacer(),
            Text(core('tagline'), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => showSearch(context: c, delegate: PlaceSearch()),
              child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: Row(children: [const Icon(Icons.search, color: kNavy), const SizedBox(width: 8), Expanded(child: Text(core('search'), style: const TextStyle(color: Colors.black54))), const Icon(Icons.mic, color: kGold)])),
            ),
          ]))),
        ]),
      )),
      SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: Row(children: [
          Expanded(child: _shortcut(c, Icons.smart_toy_outlined, core('guide'), () => Navigator.push(c, MaterialPageRoute(builder: (_) => const GuideScreen())))),
          const SizedBox(width: 10),
          Expanded(child: _shortcut(c, Icons.restaurant, tr('الأكل المصري', 'Egyptian food'), () => Navigator.push(c, MaterialPageRoute(builder: (_) => const FoodScreen())))),
          const SizedBox(width: 10),
          Expanded(child: _shortcut(c, Icons.menu_book, tr('تاريخ وثقافة', 'History'), () => Navigator.push(c, MaterialPageRoute(builder: (_) => const CultureScreen())))),
        ])),
        SizedBox(height: 92, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), children: cats.where((k) => k.id != 'city').map((k) => GestureDetector(
          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ListScreen(title: k.name, list: searchPlaces('', cat: k.id)))),
          child: Container(width: 78, margin: const EdgeInsetsDirectional.only(end: 10), child: Column(children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kGold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(16)), child: Icon(k.icon, color: kGold)),
            const SizedBox(height: 4), Text(k.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
          ])),
        )).toList())),
        sectionTitle(tr('أماكن مميزة', 'Featured destinations')),
        hlist(feat),
        sectionTitle(tr('مقترحة لنمطك: ${m.ar}', 'For your style: ${m.en}'), onAll: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ListScreen(title: m.name, list: places.where((p) => m.cats.contains(p.cat)).toList())))),
        hlist(rec),
        sectionTitle(tr('بالقرب منك', 'Near you')),
        if (near == null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: OutlinedButton.icon(onPressed: locating ? null : _nearby, icon: locating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location), label: Text(tr('اعرض الأماكن القريبة (يطلب إذن الموقع)', 'Show nearby places (asks for location)')))) else hlist(near!),
        if (recent.isNotEmpty) ...[sectionTitle(tr('شاهدتها مؤخراً', 'Recently viewed')), hlist(recent)],
        sectionTitle(tr('محافظات أقل شهرة', 'Off the beaten path')),
        hlist(quiet),
        Padding(padding: const EdgeInsets.all(16), child: note(tr('الصور والنصوص من ويكيبيديا (CC BY-SA) بتاريخ $dataDate. مواعيد العمل وأسعار التذاكر غير مضمّنة لأنها لم تُتحقق من مصدر رسمي.', 'Photos and texts from Wikipedia (CC BY-SA), retrieved $dataDate. Opening hours and ticket prices are not included because they were not verified from an official source.'))),
      ])),
    ]);
  }
  Widget _shortcut(BuildContext c, IconData i, String t, VoidCallback f) => InkWell(
        onTap: f, borderRadius: BorderRadius.circular(16),
        child: Container(padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(16)), child: Column(children: [Icon(i, color: kGold2), const SizedBox(height: 6), Text(t, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))])),
      );
}

// ============ search ============
class PlaceSearch extends SearchDelegate<void> {
  final stt = SpeechToText();
  @override
  String get searchFieldLabel => core('search');
  @override
  List<Widget>? buildActions(BuildContext c) => [
        IconButton(icon: const Icon(Icons.mic), onPressed: () async {
          final ok = await stt.initialize();
          if (!ok) { if (c.mounted) snack(c, tr('التعرف على الصوت غير متاح', 'Speech recognition not available')); return; }
          await stt.listen(localeId: S.ar ? 'ar_EG' : null, onResult: (r) { query = r.recognizedWords; });
        }),
        if (query.isNotEmpty) IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];
  @override
  Widget? buildLeading(BuildContext c) => IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(c, null));
  @override
  Widget buildResults(BuildContext c) => _res(c);
  @override
  Widget buildSuggestions(BuildContext c) => query.isEmpty
      ? ListView(children: [
          if (S.searchHistory.isNotEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(tr('عمليات البحث الأخيرة', 'Recent searches'), style: const TextStyle(fontWeight: FontWeight.w800))),
          ...S.searchHistory.map((h) => ListTile(leading: const Icon(Icons.history), title: Text(h), onTap: () { query = h; showResults(c); })),
          Padding(padding: const EdgeInsets.all(16), child: Text(tr('جرّب: الأقصر، مواقع دينية، متحف، شاطئ، pyramds (التصحيح الإملائي يعمل)', 'Try: Luxor, museum, beach, pyramds (typo tolerance works)'), style: const TextStyle(color: Colors.grey))),
        ])
      : _res(c);
  Widget _res(BuildContext c) {
    final r = searchPlaces(query);
    final food = culture.where((e) => normalize(e.en).contains(normalize(query)) || normalize(e.ar ?? '').contains(normalize(query))).toList();
    if (query.trim().length > 1) S.addSearch(query.trim());
    if (r.isEmpty && food.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(tr('لا نتائج. جرّب كلمة أخرى.', 'No results. Try another word.'))));
    return ListView(padding: const EdgeInsets.all(12), children: [
      ...r.take(40).map((p) => PlaceTile(p)),
      ...food.map((e) => ListTile(leading: const Icon(Icons.restaurant_menu, color: kGold), title: Text(e.name), subtitle: Text(shortText(e.desc, 1), maxLines: 2, overflow: TextOverflow.ellipsis), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => EntryScreen(e))))),
    ]);
  }
}

// ============ explore ============
class ExploreTab extends StatefulWidget {
  const ExploreTab({super.key});
  @override
  State<ExploreTab> createState() => _ExploreState();
}

class _ExploreState extends State<ExploreTab> {
  String? gov, cat;
  @override
  Widget build(BuildContext c) {
    final list = searchPlaces('', gov: gov, cat: cat);
    return Scaffold(
      appBar: AppBar(title: Text(core('explore')), actions: [IconButton(icon: const Icon(Icons.search), onPressed: () => showSearch(context: c, delegate: PlaceSearch()))]),
      body: Column(children: [
        SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(tr('كل المحافظات', 'All governorates')), selected: gov == null, onSelected: (_) => setState(() => gov = null))),
          ...govs.map((g) => Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(g.name), selected: gov == g.id, onSelected: (_) => setState(() => gov = g.id)))),
        ])),
        SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(tr('كل الأنواع', 'All types')), selected: cat == null, onSelected: (_) => setState(() => cat = null))),
          ...cats.map((k) => Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(avatar: Icon(k.icon, size: 16), label: Text(k.name), selected: cat == k.id, onSelected: (_) => setState(() => cat = k.id)))),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Align(alignment: AlignmentDirectional.centerStart, child: Text(tr('${list.length} مكان', '${list.length} places'), style: const TextStyle(color: Colors.grey)))),
        Expanded(child: list.isEmpty
            ? Center(child: Text(tr('لا أماكن بهذه الفلاتر في قاعدة البيانات الحالية.', 'No places match these filters in the current database.')))
            : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: list.length, itemBuilder: (c, i) => PlaceTile(list[i]))),
      ]),
    );
  }
}

class ListScreen extends StatelessWidget {
  final String title;
  final List<Place> list;
  const ListScreen({super.key, required this.title, required this.list});
  @override
  Widget build(BuildContext c) => Scaffold(appBar: AppBar(title: Text(title)), body: list.isEmpty ? Center(child: Text(tr('لا شيء هنا بعد', 'Nothing here yet'))) : ListView(padding: const EdgeInsets.all(12), children: list.map((p) => PlaceTile(p)).toList()));
}

// ============ detail ============
class DetailScreen extends StatefulWidget {
  final Place p;
  const DetailScreen(this.p, {super.key});
  @override
  State<DetailScreen> createState() => _DetailState();
}

final tts = FlutterTts();

class _DetailState extends State<DetailScreen> {
  bool speaking = false;
  List<Poi>? pois;
  String? poiKind;
  bool loading = false;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => S.view(widget.p.id)); }
  @override
  void dispose() { tts.stop(); super.dispose(); }
  Future<void> _speak() async {
    if (speaking) { await tts.stop(); setState(() => speaking = false); return; }
    await tts.setLanguage(S.ar ? 'ar' : 'en-US');
    setState(() => speaking = true);
    tts.setCompletionHandler(() { if (mounted) setState(() => speaking = false); });
    await tts.speak('${widget.p.name}. ${widget.p.desc}');
  }
  Future<void> _load(String k) async {
    final p = widget.p;
    if (!p.hasCoords) return;
    setState(() { loading = true; poiKind = k; });
    try { pois = await fetchOsm(k, p.lat!, p.lon!); } catch (_) { pois = []; if (mounted) snack(context, tr('تعذر التحميل', 'Could not load (check internet)')); }
    if (mounted) setState(() => loading = false);
  }
  @override
  Widget build(BuildContext c) {
    final p = widget.p;
    final nearby = !p.hasCoords ? <Place>[] : (places.where((x) => x.hasCoords && x.id != p.id && km(p.lat!, p.lon!, x.lat!, x.lon!) < 40).toList()..sort((a, b) => km(p.lat!, p.lon!, a.lat!, a.lon!).compareTo(km(p.lat!, p.lon!, b.lat!, b.lon!))));
    final fav = S.fav.contains(p.id), vis = S.visited.contains(p.id);
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true, expandedHeight: 280, backgroundColor: kNavy, foregroundColor: Colors.white,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(p.name, style: const TextStyle(fontSize: 16, shadows: [Shadow(blurRadius: 8)])),
            background: Stack(fit: StackFit.expand, children: [PlaceImage(p.img, radius: BorderRadius.zero), Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)])))]),
          ),
          actions: [IconButton(icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? kGold2 : null), onPressed: () { S.toggleFav(p.id); setState(() {}); })],
        ),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (p.altName.isNotEmpty) Text(p.altName, style: TextStyle(color: Theme.of(c).hintColor)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            Chip(avatar: const Icon(Icons.place, size: 16), label: Text(govOf(p.gov).name)),
            Chip(avatar: Icon(catOf(p.cat).icon, size: 16), label: Text(catOf(p.cat).name)),
          ]),
          if (p.short.isNotEmpty) Tx(p.short, style: const TextStyle(fontWeight: FontWeight.w700, color: kGold)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(onPressed: _speak, icon: Icon(speaking ? Icons.stop : Icons.volume_up), label: Text(speaking ? tr('إيقاف', 'Stop') : tr('جولة صوتية', 'Audio guide'))),
            if (p.hasCoords) OutlinedButton.icon(onPressed: () => openUrl('https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lon}'), icon: const Icon(Icons.directions), label: Text(tr('الاتجاهات', 'Directions'))),
            OutlinedButton.icon(onPressed: () { S.toggleVisited(p.id); setState(() {}); snack(c, vis ? tr('أُزيل الختم', 'Stamp removed') : tr('تم ختم جواز السفر', 'Passport stamped')); }, icon: Icon(vis ? Icons.verified : Icons.approval), label: Text(vis ? tr('تمت الزيارة', 'Visited') : tr('سجّل زيارة', 'Mark visited'))),
            OutlinedButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: '${p.name} - ${govOf(p.gov).name}\n${p.url}')); snack(c, tr('تم النسخ', 'Copied')); }, icon: const Icon(Icons.share), label: Text(tr('نسخ للمشاركة', 'Copy to share'))),
          ]),
          const SizedBox(height: 14),
          Tx(p.desc, style: const TextStyle(fontSize: 15, height: 1.6)),
          const SizedBox(height: 14),
          if (p.hasCoords) ...[
            Text(tr('الموقع', 'Location'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            Text('${p.lat!.toStringAsFixed(4)}, ${p.lon!.toStringAsFixed(4)}  (Wikipedia/Wikidata)', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            SizedBox(height: 200, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: FlutterMap(
              options: MapOptions(initialCenter: LatLng(p.lat!, p.lon!), initialZoom: 12),
              children: [
                TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.egyptdiscover.egypt_discover'),
                MarkerLayer(markers: [Marker(point: LatLng(p.lat!, p.lon!), width: 40, height: 40, child: const Icon(Icons.location_on, color: Colors.red, size: 40))]),
                const RichAttributionWidget(attributions: [TextSourceAttribution('© OpenStreetMap contributors')]),
              ],
            ))),
          ] else note(tr('لا توجد إحداثيات موثقة لهذا المكان، لذلك لا يظهر على الخريطة.', 'No verified coordinates for this place, so it is not pinned on the map.')),
          const SizedBox(height: 12),
          note(tr('مواعيد العمل ورسوم الدخول وإمكانية الوصول: غير متوفرة في هذه النسخة لأنها لم تُتحقق من مصدر رسمي. راجع الموقع الرسمي قبل الزيارة.', 'Opening hours, entrance fees and accessibility: not included in this version because they were not verified from an official source. Check the official site before you go.'), icon: Icons.schedule),
          if (p.hasCoords) ...[
            Text(tr('خدمات قريبة (OpenStreetMap)', 'Nearby services (OpenStreetMap)'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Wrap(spacing: 8, children: osmKinds.map((k) => ChoiceChip(label: Text(osmLabel(k)), selected: poiKind == k, onSelected: (_) => _load(k))).toList()),
            if (loading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
            if (!loading && pois != null) ...[
              if (pois!.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(tr('لا نتائج في خريطة OSM لهذه المنطقة.', 'No results in OSM for this area.'))),
              ...pois!.take(10).map((o) => ListTile(dense: true, leading: const Icon(Icons.place_outlined), title: Text(o.name), subtitle: Text('${o.dist.toStringAsFixed(1)} km${o.phone != null ? ' · ${o.phone}' : ''}'), onTap: () => openUrl('https://www.google.com/maps/search/?api=1&query=${o.lat},${o.lon}'))),
              note(tr('بيانات مجتمعية من OpenStreetMap وغير مؤكدة رسمياً.', 'Community data from OpenStreetMap, not officially verified.')),
            ],
          ],
          if (nearby.isNotEmpty) ...[sectionTitleInline(tr('أماكن قريبة', 'Nearby attractions')), ...nearby.take(5).map((x) => PlaceTile(x, trailing: '${km(p.lat!, p.lon!, x.lat!, x.lon!).toStringAsFixed(0)} km'))],
          const Divider(height: 32),
          Text(tr('المصدر', 'Source'), style: const TextStyle(fontWeight: FontWeight.w800)),
          InkWell(onTap: () => openUrl(p.url), child: Text('${p.url}\n${tr('ويكيبيديا، رخصة CC BY-SA. تاريخ الجلب', 'Wikipedia, CC BY-SA. Retrieved')} $dataDate', style: const TextStyle(color: kGold, fontSize: 12))),
        ]))),
      ]),
    );
  }
}

Widget sectionTitleInline(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 6), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)));

const _osmL = {
  'hotel': ('فنادق', 'Hotels'), 'restaurant': ('مطاعم', 'Restaurants'), 'hospital': ('مستشفيات', 'Hospitals'),
  'pharmacy': ('صيدليات', 'Pharmacies'), 'police': ('شرطة', 'Police'), 'station': ('محطات', 'Stations'),
};
String osmLabel(String k) => tr(_osmL[k]!.$1, _osmL[k]!.$2);

// ============ map ============
class MapTab extends StatefulWidget {
  const MapTab({super.key});
  @override
  State<MapTab> createState() => _MapState();
}

class _MapState extends State<MapTab> {
  final mc = MapController();
  String? cat;
  String? kind;
  List<Poi> pois = [];
  bool loading = false, list = false;
  LatLng? me;
  Future<void> _loc() async {
    final pos = await getPos();
    if (pos == null) { if (mounted) snack(context, tr('الموقع غير متاح', 'Location not available')); return; }
    setState(() => me = LatLng(pos.latitude, pos.longitude));
    mc.move(me!, 11);
  }
  Future<void> _search(String k) async {
    final ctr = mc.camera.center;
    setState(() { kind = k; loading = true; });
    try { pois = await fetchOsm(k, ctr.latitude, ctr.longitude, radius: 6000); } catch (_) { pois = []; if (mounted) snack(context, tr('تعذر التحميل', 'Could not load (check internet)')); }
    if (mounted) setState(() => loading = false);
  }
  @override
  Widget build(BuildContext c) {
    final ps = places.where((p) => p.hasCoords && (cat == null || p.cat == cat)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(core('map')), actions: [IconButton(icon: Icon(list ? Icons.map : Icons.list), onPressed: () => setState(() => list = !list)), IconButton(icon: const Icon(Icons.my_location), onPressed: _loc)]),
      body: Column(children: [
        SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(tr('كل المعالم', 'All attractions')), selected: cat == null, onSelected: (_) => setState(() => cat = null))),
          ...cats.map((k) => Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: Text(k.name), selected: cat == k.id, onSelected: (_) => setState(() => cat = k.id)))),
        ])),
        SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: osmKinds.map((k) => Padding(padding: const EdgeInsets.all(4), child: ActionChip(avatar: kind == k ? const Icon(Icons.check, size: 16) : null, label: Text(osmLabel(k)), onPressed: () => _search(k)))).toList())),
        if (loading) const LinearProgressIndicator(color: kGold),
        Expanded(child: list
            ? ListView(padding: const EdgeInsets.all(12), children: [...ps.map((p) => PlaceTile(p)), ...pois.map((o) => ListTile(leading: const Icon(Icons.place_outlined), title: Text(o.name), subtitle: Text('${o.dist.toStringAsFixed(1)} km')))])
            : FlutterMap(
                mapController: mc,
                options: const MapOptions(initialCenter: LatLng(27.0, 30.5), initialZoom: 5.6, minZoom: 4, maxZoom: 18),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.egyptdiscover.egypt_discover'),
                  MarkerLayer(markers: [
                    ...ps.map((p) => Marker(point: LatLng(p.lat!, p.lon!), width: 34, height: 34, child: GestureDetector(
                      onTap: () => showModalBottomSheet(context: c, builder: (_) => Padding(padding: const EdgeInsets.all(12), child: Column(mainAxisSize: MainAxisSize.min, children: [PlaceTile(p)]))),
                      child: Container(decoration: BoxDecoration(color: kNavy, shape: BoxShape.circle, border: Border.all(color: kGold, width: 2)), child: Icon(catOf(p.cat).icon, size: 16, color: kGold2))))),
                    ...pois.map((o) => Marker(point: LatLng(o.lat, o.lon), width: 28, height: 28, child: GestureDetector(onTap: () => snack(c, '${o.name} · ${o.dist.toStringAsFixed(1)} km'), child: const Icon(Icons.location_on, color: Colors.redAccent, size: 28)))),
                    if (me != null) Marker(point: me!, width: 24, height: 24, child: Container(decoration: BoxDecoration(color: Colors.blue, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)))),
                  ]),
                  const RichAttributionWidget(attributions: [TextSourceAttribution('© OpenStreetMap contributors')]),
                ],
              )),
        Padding(padding: const EdgeInsets.all(6), child: Text(tr('المعالم من ويكيبيديا. الفنادق والمطاعم والمستشفيات من OpenStreetMap (غير مؤكدة رسمياً). الخريطة تحتاج إنترنت.', 'Attractions: Wikipedia. Hotels, restaurants, hospitals: OpenStreetMap (not officially verified). The map needs internet.'), style: const TextStyle(fontSize: 11, color: Colors.grey))),
      ]),
    );
  }
}

// ============ trips ============
class TripsTab extends StatefulWidget {
  const TripsTab({super.key});
  @override
  State<TripsTab> createState() => _TripsState();
}

class _TripsState extends State<TripsTab> {
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(core('trips'))),
        floatingActionButton: FloatingActionButton.extended(backgroundColor: kGold, foregroundColor: kNavy, onPressed: () async { await Navigator.push(c, MaterialPageRoute(builder: (_) => const PlannerScreen())); setState(() {}); }, icon: const Icon(Icons.add), label: Text(tr('رحلة جديدة', 'New trip'))),
        body: S.trips.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.luggage, size: 64, color: kGold), const SizedBox(height: 12), Text(tr('لا رحلات بعد. اصنع خطة بمسافات حقيقية بين الأماكن.', 'No trips yet. Build a plan with real distances between places.'), textAlign: TextAlign.center)])))
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (var i = 0; i < S.trips.length; i++) Dismissible(
                  key: ValueKey(S.trips[i]['name'].toString() + i.toString()), background: Container(color: Colors.red),
                  onDismissed: (_) { S.trips.removeAt(i); S.commit(); setState(() {}); },
                  child: Card(child: ListTile(
                    leading: const Icon(Icons.map, color: kGold), title: Text(S.trips[i]['name']),
                    subtitle: Text(tr('${(S.trips[i]['days'] as List).length} أيام', '${(S.trips[i]['days'] as List).length} days')),
                    onTap: () async { await Navigator.push(c, MaterialPageRoute(builder: (_) => TripScreen(i))); setState(() {}); },
                  ))),
              ]),
      );
}

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});
  @override
  State<PlannerScreen> createState() => _PlannerState();
}

class _PlannerState extends State<PlannerScreen> {
  final sel = <String>{'cairo', 'giza'};
  final interests = <String>{'historic'};
  double days = 3;
  final name = TextEditingController(text: tr('رحلتي في مصر', 'My Egypt trip'));
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(tr('مخطط الرحلة', 'Trip planner'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: name, decoration: InputDecoration(labelText: tr('اسم الرحلة', 'Trip name'), border: const OutlineInputBorder())),
          sectionTitleInline(tr('المحافظات', 'Governorates')),
          Wrap(spacing: 8, children: govs.map((g) => FilterChip(label: Text(g.name), selected: sel.contains(g.id), onSelected: (v) => setState(() => v ? sel.add(g.id) : sel.remove(g.id)))).toList()),
          sectionTitleInline(tr('الاهتمامات', 'Interests')),
          Wrap(spacing: 8, children: cats.where((k) => k.id != 'city').map((k) => FilterChip(label: Text(k.name), selected: interests.contains(k.id), onSelected: (v) => setState(() => v ? interests.add(k.id) : interests.remove(k.id)))).toList()),
          sectionTitleInline(tr('عدد الأيام: ${days.round()}', 'Days: ${days.round()}')),
          Slider(value: days, min: 1, max: 14, divisions: 13, onChanged: (v) => setState(() => days = v)),
          note(tr('الخطة تُبنى من إحداثيات حقيقية وترتيب الأقرب فالأقرب. لا تتضمن أسعاراً مقدرة لأنها غير موثقة؛ استخدم متتبع الميزانية في لوحة الرحلة.', 'The plan is built from real coordinates, nearest place first. It has no estimated prices because those are not verified; use the budget tracker in the trip dashboard.')),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, padding: const EdgeInsets.all(16)),
            onPressed: () {
              final plan = buildItinerary(govIds: sel.toList(), interests: interests.toList(), days: days.round());
              if (plan.isEmpty) { snack(c, tr('لا أماكن كافية. اختر محافظات أخرى.', 'Not enough places. Pick other governorates.')); return; }
              S.trips.insert(0, {'name': name.text.trim().isEmpty ? 'Trip' : name.text.trim(), 'days': plan.map((d) => d.map((id) => {'id': id, 'done': false}).toList()).toList()});
              S.commit(); Navigator.pop(c);
            },
            icon: const Icon(Icons.auto_awesome), label: Text(tr('أنشئ الخطة', 'Generate plan')),
          ),
        ]),
      );
}

class TripScreen extends StatefulWidget {
  final int idx;
  const TripScreen(this.idx, {super.key});
  @override
  State<TripScreen> createState() => _TripState();
}

class _TripState extends State<TripScreen> {
  Map<String, dynamic> get t => S.trips[widget.idx];
  List get daysL => t['days'] as List;
  String exportText() {
    final b = StringBuffer('${t['name']}\n');
    for (var d = 0; d < daysL.length; d++) {
      b.writeln('\n${tr('اليوم', 'Day')} ${d + 1}');
      for (final s in daysL[d] as List) { final p = placeById(s['id']); if (p != null) b.writeln('- ${p.name} (${govOf(p.gov).name})'); }
    }
    return b.toString();
  }
  @override
  Widget build(BuildContext c) {
    var done = 0, total = 0;
    for (final d in daysL) { for (final s in d as List) { total++; if (s['done'] == true) done++; } }
    return Scaffold(
      appBar: AppBar(title: Text(t['name']), actions: [
        IconButton(icon: const Icon(Icons.copy), onPressed: () { Clipboard.setData(ClipboardData(text: exportText())); snack(c, tr('تم نسخ الخطة', 'Plan copied')); }),
        IconButton(icon: const Icon(Icons.send), onPressed: () => openUrl('https://wa.me/?text=${Uri.encodeComponent(exportText())}')),
      ]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        LinearProgressIndicator(value: total == 0 ? 0 : done / total, color: kGold, minHeight: 8, borderRadius: BorderRadius.circular(4)),
        Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(tr('التقدم: $done من $total', 'Progress: $done of $total'))),
        for (var d = 0; d < daysL.length; d++) ...[
          sectionTitle('${tr('اليوم', 'Day')} ${d + 1}'),
          for (var s = 0; s < (daysL[d] as List).length; s++) _stop(c, d, s),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
            TextButton.icon(onPressed: () async { final p = await Navigator.push<Place>(c, MaterialPageRoute(builder: (_) => const PickPlace())); if (p != null) { (daysL[d] as List).add({'id': p.id, 'done': false}); S.commit(); setState(() {}); } }, icon: const Icon(Icons.add), label: Text(tr('أضف مكاناً', 'Add place'))),
            TextButton.icon(onPressed: () => _route(d), icon: const Icon(Icons.alt_route), label: Text(tr('المسار', 'Route'))),
          ])),
        ],
      ]),
    );
  }
  void _route(int d) {
    final ps = (daysL[d] as List).map((s) => placeById(s['id'])).whereType<Place>().where((p) => p.hasCoords).toList();
    if (ps.length < 2) return;
    final wp = ps.sublist(1, ps.length - 1).map((p) => '${p.lat},${p.lon}').join('|');
    openUrl('https://www.google.com/maps/dir/?api=1&origin=${ps.first.lat},${ps.first.lon}&destination=${ps.last.lat},${ps.last.lon}${wp.isEmpty ? '' : '&waypoints=${Uri.encodeComponent(wp)}'}');
  }
  Widget _stop(BuildContext c, int d, int s) {
    final list = daysL[d] as List;
    final st = list[s];
    final p = placeById(st['id']);
    if (p == null) return const SizedBox();
    String? dist;
    if (s > 0) { final prev = placeById(list[s - 1]['id']); if (prev != null && prev.hasCoords && p.hasCoords) dist = '${km(prev.lat!, prev.lon!, p.lat!, p.lon!).toStringAsFixed(0)} km'; }
    return Card(child: ListTile(
      leading: Checkbox(value: st['done'] == true, onChanged: (v) { st['done'] = v; S.commit(); setState(() {}); }),
      title: Text(p.name), subtitle: Text('${govOf(p.gov).name}${dist != null ? ' · ${tr('من السابق', 'from previous')} $dist (${tr('خط مستقيم', 'straight line')})' : ''}', style: const TextStyle(fontSize: 11.5)),
      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => DetailScreen(p))),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: const Icon(Icons.arrow_upward, size: 18), onPressed: s == 0 ? null : () { list.insert(s - 1, list.removeAt(s)); S.commit(); setState(() {}); }),
        IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () { list.removeAt(s); S.commit(); setState(() {}); }),
      ]),
    ));
  }
}

class PickPlace extends StatelessWidget {
  const PickPlace({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(appBar: AppBar(title: Text(tr('اختر مكاناً', 'Pick a place'))), body: ListView(children: places.where((p) => p.cat != 'city').map((p) => ListTile(leading: SizedBox(width: 48, height: 48, child: PlaceImage(p.img, h: 48, w: 48, radius: BorderRadius.circular(10))), title: Text(p.name), subtitle: Text(govOf(p.gov).name), onTap: () => Navigator.pop(c, p))).toList()));
}

// ============ more ============
class MoreTab extends StatelessWidget {
  const MoreTab({super.key});
  @override
  Widget build(BuildContext c) {
    Widget item(IconData i, String t, String s, Widget w) => Card(child: ListTile(leading: Icon(i, color: kGold), title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(s, style: const TextStyle(fontSize: 12)), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => w))));
    return Scaffold(
      appBar: AppBar(title: Text(core('more'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        item(Icons.smart_toy_outlined, core('guide'), tr('اسأل عن الأماكن والتاريخ وخطط الرحلات (بدون إنترنت)', 'Ask about places, history and trip plans (works offline)'), const GuideScreen()),
        item(Icons.auto_awesome, tr('كاميرا وترجمة', 'Camera & translator'), tr('تعرّف على الصور وترجمة على الجهاز (مجاني)', 'Photo recognition and on-device translation (free)'), const AiToolsScreen()),
        item(Icons.groups_2_outlined, tr('المجتمع والحساب', 'Community & account'), tr('منشورات، مزوّدو خدمة، إعلانات (يحتاج حساب مجاني)', 'Posts, providers, news (free account)'), const CommunityScreen()),
        item(Icons.dashboard_customize_outlined, tr('لوحة المسافر', 'Traveler dashboard'), tr('الطقس، العملة، الميزانية، قائمة الحقائب، ملاحظات', 'Weather, currency, budget, packing list, notes'), const DashboardScreen()),
        item(Icons.restaurant, tr('المطبخ المصري', 'Egyptian cuisine'), tr('كشري، فول، طعمية، ملوخية…', 'Koshary, ful, ta\'amiya, molokhia…'), const FoodScreen()),
        item(Icons.menu_book, tr('التاريخ والثقافة', 'History & culture'), tr('الحقب، الشخصيات، اختبار', 'Eras, people, quiz'), const CultureScreen()),
        item(Icons.approval, tr('جواز السفر الرقمي', 'Digital passport'), tr('أختام المحافظات والمستويات', 'Governorate stamps and levels'), const PassportScreen()),
        item(Icons.favorite, core('favorites'), tr('أماكنك المحفوظة (تعمل بدون إنترنت ما عدا الصور)', 'Your saved places (work offline except photos)'), const SavedScreen()),
        item(Icons.directions_bus, tr('المواصلات والحجز', 'Transport & booking'), tr('روابط رسمية ومحطات قريبة', 'Official links and nearby stations'), const TransportScreen()),
        item(Icons.sos, core('emergency'), tr('أرقام رسمية ومستشفيات قريبة', 'Official numbers and nearby hospitals'), const EmergencyScreen()),
        item(Icons.tune, tr('أنماط السياحة', 'Tourism modes'), modeOf(S.mode).name, const ModesScreen()),
        item(Icons.settings, core('settings'), tr('اللغة، حجم الخط، التباين', 'Language, text size, contrast'), const SettingsScreen()),
        item(Icons.fact_check_outlined, tr('ما يعمل وما لا يعمل', 'What works, what does not'), tr('تقرير صادق عن الميزات', 'Honest feature report'), const StatusScreen()),
        Card(child: ListTile(leading: const Icon(Icons.code, color: kGold), title: Text(tr('المطوّر', 'Developer'), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: const Text('احمد عصام محمد توفيق حسن'))),
      ]),
    );
  }
}

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});
  @override
  Widget build(BuildContext c) => ListScreen(title: core('favorites'), list: S.fav.map(placeById).whereType<Place>().toList());
}

class ModesScreen extends StatefulWidget {
  const ModesScreen({super.key});
  @override
  State<ModesScreen> createState() => _ModesState();
}

class _ModesState extends State<ModesScreen> {
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(tr('أنماط السياحة', 'Tourism modes'))),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          note(tr('النمط يغيّر ترتيب الأماكن المقترحة في الرئيسية حسب فئات مرتبطة به. هذه قواعد بسيطة وليست ذكاءً اصطناعياً.', 'A mode changes which place categories are recommended on Home. These are simple rules, not AI.')),
          ...modes.map((m) => RadioListTile<String>(value: m.id, groupValue: S.mode, title: Text(m.name), subtitle: Text(m.cats.map((k) => catOf(k).name).join(' · '), style: const TextStyle(fontSize: 12)), onChanged: (v) { S.mode = v!; S.commit(); setState(() {}); })),
        ]),
      );
}

// ============ guide (on-device, retrieval) ============
class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});
  @override
  State<GuideScreen> createState() => _GuideState();
}

class _Msg {
  final bool me; final String text; final List<Place> refs; final List<Map<String, String>> sources;
  _Msg(this.me, this.text, {this.refs = const [], this.sources = const []});
}

class _GuideState extends State<GuideScreen> {
  final msgs = <_Msg>[];
  final ctl = TextEditingController();
  final sc = ScrollController();
  final stt = SpeechToText();
  int level = 2; // 1 kid, 2 student, 3 adult
  bool listening = false;
  @override
  void initState() {
    super.initState();
    msgs.add(_Msg(false, tr('أهلاً! أنا مرشد مصر. أجيب من قاعدة البيانات المدمجة (ويكيبيديا) بدون إنترنت. اسأل عن مكان، محافظة، أكلة، أو قل "خطة ٣ أيام في الأقصر وأسوان".', 'Hello! I am the Egypt Guide. I answer from the built-in database (Wikipedia-sourced), offline. Ask about a place, a governorate, a dish, or say "plan 3 days in Luxor and Aswan".')));
  }
  void _send(String q) {
    if (q.trim().isEmpty) return;
    setState(() { msgs.add(_Msg(true, q)); msgs.add(answer(q)); ctl.clear(); });
    Future.delayed(const Duration(milliseconds: 100), () { if (sc.hasClients) sc.animateTo(sc.position.maxScrollExtent + 300, duration: const Duration(milliseconds: 250), curve: Curves.easeOut); });
  }
  _Msg answer(String q) {
    final n = normalize(q);
    final emerg = RegExp(r'(emergency|ambulance|police|help|danger|fire|طوارئ|اسعاف|شرطه|نجده|حريق|خطر|مساعده)').hasMatch(n);
    if (emerg) return _Msg(false, tr('لو في خطر الآن اتصل فوراً: الإسعاف 123، النجدة 122، المطافئ 180، شرطة السياحة 126. افتح شاشة الطوارئ للمزيد.', 'If you are in danger now, call immediately: ambulance 123, police 122, fire 180, tourist police 126. Open the Emergency screen for more.'));
    final plan = RegExp(r'(plan|itinerary|trip|day|days|خطه|رحله|ايام|يوم)').hasMatch(n);
    if (plan) {
      final dm = RegExp(r'(\d+)').firstMatch(q.replaceAll(RegExp('[٠-٩]'), ''));
      var d = int.tryParse(dm?.group(1) ?? '') ?? 3;
      d = d.clamp(1, 10);
      final gs = govs.where((g) => n.contains(normalize(g.en)) || n.contains(normalize(g.ar))).map((g) => g.id).toList();
      final use = gs.isEmpty ? ['cairo', 'giza', 'alexandria'] : gs;
      final pl = buildItinerary(govIds: use, interests: modeOf(S.mode).cats, days: d);
      if (pl.isEmpty) return _Msg(false, tr('لا أماكن كافية لهذه المحافظات في قاعدة البيانات.', 'Not enough places for those governorates in the database.'));
      final b = StringBuffer(tr('اقتراح خطة (من الأقرب للأقرب، بدون أسعار لأنها غير موثقة):\n', 'Suggested plan (nearest-first, no prices because those are not verified):\n'));
      for (var i = 0; i < pl.length; i++) { b.writeln('${tr('اليوم', 'Day')} ${i + 1}: ${pl[i].map((id) => placeById(id)!.name).join(' ← ')}'); }
      b.write(tr('\nافتح تبويب رحلاتي لحفظها وتعديلها.', '\nOpen the Trips tab to save and edit plans.'));
      return _Msg(false, b.toString(), refs: pl.expand((e) => e).map((id) => placeById(id)!).toList());
    }
    final food = culture.where((e) => normalize(e.en).split(' ').any((w) => w.length > 3 && n.contains(w)) || (e.ar != null && n.contains(normalize(e.ar!)))).toList();
    if (food.isNotEmpty) { final e = food.first; return _Msg(false, shortText(e.desc, level), sources: [{'t': e.name, 'u': e.url}]); }
    final r = searchPlaces(q);
    final gv = govs.where((g) => n.contains(normalize(g.en)) || n.contains(normalize(g.ar))).toList();
    if (gv.isNotEmpty && (r.isEmpty || r.length > 3)) {
      final l = places.where((p) => p.gov == gv.first.id && p.cat != 'city').take(8).toList();
      return _Msg(false, tr('في ${gv.first.ar} من قاعدة البيانات:', 'In ${gv.first.en}, from the database:'), refs: l);
    }
    if (r.isNotEmpty) {
      final p = r.first;
      final txt = shortText(p.desc, level == 1 ? 1 : (level == 2 ? 3 : 8));
      return _Msg(false, '${p.name}\n$txt', refs: [p, ...r.skip(1).take(2)], sources: [{'t': p.name, 'u': p.url}]);
    }
    return _Msg(false, tr('لم أجد إجابة في قاعدة البيانات. أنا لست ذكاءً اصطناعياً توليدياً. جرّب اسم مكان أو محافظة.', 'I could not find an answer in the database. I am not a generative AI. Try a place or governorate name.'));
  }
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(core('guide')), actions: [
          PopupMenuButton<int>(icon: const Icon(Icons.school_outlined), onSelected: (v) => setState(() => level = v), itemBuilder: (_) => [
            PopupMenuItem(value: 1, child: Text(tr('مستوى: طفل (جملة)', 'Level: kid (1 sentence)'))),
            PopupMenuItem(value: 2, child: Text(tr('مستوى: طالب', 'Level: student'))),
            PopupMenuItem(value: 3, child: Text(tr('مستوى: بالغ (كامل)', 'Level: adult (full)'))),
          ]),
        ]),
        body: Column(children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: note(tr('مساعد يعمل على الجهاز بالبحث في قاعدة البيانات، وليس ذكاءً اصطناعياً توليدياً.', 'On-device assistant that searches the built-in database. It is not generative AI.'), icon: Icons.smart_toy_outlined)),
          Expanded(child: ListView(controller: sc, padding: const EdgeInsets.all(12), children: msgs.map((m) => Align(
            alignment: m.me ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: Container(constraints: BoxConstraints(maxWidth: MediaQuery.of(c).size.width * 0.85), margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: m.me ? kNavy : kSand, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.text, style: TextStyle(color: m.me ? Colors.white : kNavy, height: 1.45)),
                if (!m.me && m.text.length > 30) TextButton.icon(onPressed: () async { await tts.setLanguage(S.ar ? 'ar' : 'en-US'); await tts.speak(m.text); }, icon: const Icon(Icons.volume_up, size: 16), label: Text(tr('استمع', 'Listen'))),
                ...m.refs.map((p) => InkWell(onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => DetailScreen(p))), child: Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.place, size: 16, color: kGold), const SizedBox(width: 4), Flexible(child: Text(p.name, style: const TextStyle(color: kNavy2, decoration: TextDecoration.underline)))])))),
                ...m.sources.map((s) => InkWell(onTap: () => openUrl(s['u']!), child: Text('${tr('المصدر', 'Source')}: ${s['t']} (Wikipedia)', style: const TextStyle(fontSize: 11, color: Colors.black54)))),
              ])),
          )).toList())),
          SafeArea(child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
            IconButton(icon: Icon(listening ? Icons.mic : Icons.mic_none, color: listening ? Colors.red : kGold), onPressed: () async {
              if (listening) { await stt.stop(); setState(() => listening = false); return; }
              final ok = await stt.initialize();
              if (!ok) { if (c.mounted) snack(c, tr('التعرف على الصوت غير متاح', 'Speech recognition not available')); return; }
              setState(() => listening = true);
              await stt.listen(localeId: S.ar ? 'ar_EG' : null, onResult: (r) { ctl.text = r.recognizedWords; if (r.finalResult) { setState(() => listening = false); _send(r.recognizedWords); } });
            }),
            Expanded(child: TextField(controller: ctl, onSubmitted: _send, decoration: InputDecoration(hintText: tr('اسأل عن مصر…', 'Ask about Egypt…'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)), contentPadding: const EdgeInsets.symmetric(horizontal: 16)))),
            IconButton(icon: const Icon(Icons.send, color: kGold), onPressed: () => _send(ctl.text)),
          ]))),
        ]),
      );
}

// ============ food + culture ============
class EntryScreen extends StatelessWidget {
  final Entry e;
  const EntryScreen(this.e, {super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(e.name)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (e.img != null) PlaceImage(e.img, h: 220),
          const SizedBox(height: 12),
          Tx(e.desc, style: const TextStyle(fontSize: 15, height: 1.6)),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () async { await tts.setLanguage(S.ar ? 'ar' : 'en-US'); await tts.speak(e.desc); }, icon: const Icon(Icons.volume_up), label: Text(tr('استمع', 'Listen'))),
          const Divider(height: 28),
          InkWell(onTap: () => openUrl(e.url), child: Text('${e.url}\n${tr('ويكيبيديا، CC BY-SA', 'Wikipedia, CC BY-SA')} · $dataDate', style: const TextStyle(color: kGold, fontSize: 12))),
        ]),
      );
}

class FoodScreen extends StatelessWidget {
  const FoodScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final l = culture.where((e) => e.kind == 'dish').toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('المطبخ المصري', 'Egyptian cuisine'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        note(tr('للمطاعم القريبة افتح الخريطة واختر "مطاعم" أو افتح أي مكان في التطبيق. بيانات المطاعم من OpenStreetMap ولا تتضمن قوائم أو تقييمات.', 'For nearby restaurants open the Map and tap "Restaurants", or open any place. Restaurant data comes from OpenStreetMap and has no menus or ratings.')),
        ...l.map((e) => Card(clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => EntryScreen(e))), child: Row(children: [
          SizedBox(width: 110, height: 110, child: PlaceImage(e.img, h: 110, w: 110, radius: BorderRadius.zero)),
          Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)), const SizedBox(height: 4), Text(shortText(e.desc, 1), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5))]))),
        ])))),
      ]),
    );
  }
}

class CultureScreen extends StatelessWidget {
  const CultureScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final eras = culture.where((e) => e.kind == 'era').toList();
    final other = culture.where((e) => e.kind == 'person' || e.kind == 'topic').toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('التاريخ والثقافة', 'History & culture'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, padding: const EdgeInsets.all(14)), onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const QuizScreen())), icon: const Icon(Icons.quiz), label: Text('${tr('اختبار', 'Quiz')} (${tr('أفضل نتيجة', 'best')}: ${S.quizBest}/10)')),
        sectionTitleInline(tr('خط زمني', 'Timeline')),
        for (final e in eras) ListTile(leading: const Icon(Icons.timeline, color: kGold), title: Text(e.name), subtitle: Text(shortText(e.desc, 1), maxLines: 2, overflow: TextOverflow.ellipsis), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => EntryScreen(e)))),
        sectionTitleInline(tr('شخصيات وموضوعات', 'People and topics')),
        for (final e in other) ListTile(leading: const Icon(Icons.auto_stories, color: kGold), title: Text(e.name), subtitle: Text(shortText(e.desc, 1), maxLines: 2, overflow: TextOverflow.ellipsis), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => EntryScreen(e)))),
      ]),
    );
  }
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizState();
}

class _QuizState extends State<QuizScreen> {
  final rnd = math.Random();
  late List<(Place, List<String>)> qs;
  int i = 0, score = 0;
  String? picked;
  @override
  void initState() {
    super.initState();
    final pool = places.where((p) => ['historic', 'museum', 'religious', 'city'].contains(p.cat)).toList()..shuffle(rnd);
    qs = pool.take(10).map((p) {
      final wrong = (govs.where((g) => g.id != p.gov).toList()..shuffle(rnd)).take(3).map((g) => g.id).toList();
      return (p, ([p.gov, ...wrong]..shuffle(rnd)));
    }).toList();
  }
  @override
  Widget build(BuildContext c) {
    if (i >= qs.length) {
      if (score > S.quizBest) { S.quizBest = score; S.commit(); }
      return Scaffold(appBar: AppBar(title: Text(tr('النتيجة', 'Result'))), body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('$score / ${qs.length}', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: kGold)), const SizedBox(height: 16), FilledButton(onPressed: () => Navigator.pop(c), child: Text(tr('إنهاء', 'Done')))])));
    }
    final (p, opts) = qs[i];
    return Scaffold(
      appBar: AppBar(title: Text('${tr('سؤال', 'Question')} ${i + 1}/${qs.length}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        PlaceImage(p.img, h: 180),
        const SizedBox(height: 14),
        Text(tr('في أي محافظة يقع: ${p.name}؟', 'Which governorate is ${p.name} in?'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final o in opts) Card(color: picked == null ? null : (o == p.gov ? Colors.green.shade100 : (o == picked ? Colors.red.shade100 : null)), child: ListTile(title: Text(govOf(o).name), onTap: picked != null ? null : () { setState(() { picked = o; if (o == p.gov) score++; }); })),
        if (picked != null) FilledButton(onPressed: () => setState(() { i++; picked = null; }), child: Text(tr('التالي', 'Next'))),
      ]),
    );
  }
}

// ============ passport ============
class PassportScreen extends StatelessWidget {
  const PassportScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final v = S.visited.map(placeById).whereType<Place>().toList();
    final stamped = v.map((p) => p.gov).toSet();
    final level = v.length >= 40 ? 5 : v.length >= 25 ? 4 : v.length >= 12 ? 3 : v.length >= 5 ? 2 : 1;
    final names = [tr('مبتدئ', 'Beginner'), tr('مستكشف', 'Explorer'), tr('رحّالة', 'Traveler'), tr('مغامر', 'Adventurer'), tr('سفير مصر', 'Egypt ambassador'), tr('أسطورة', 'Legend')];
    return Scaffold(
      appBar: AppBar(title: Text(tr('جواز السفر الرقمي', 'Digital passport')), actions: [IconButton(icon: const Icon(Icons.copy), onPressed: () { Clipboard.setData(ClipboardData(text: 'Egypt Discover passport: ${v.length} places, ${stamped.length}/27 governorates, level ${names[level - 1]}')); snack(c, tr('تم النسخ', 'Copied')); })]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [kNavy, kNavy2]), borderRadius: BorderRadius.circular(20)), child: Row(children: [
          const BrandMark(size: 60), const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(names[level - 1], style: const TextStyle(color: kGold2, fontSize: 22, fontWeight: FontWeight.w800)), Text(tr('${v.length} مكان · ${stamped.length}/27 محافظة', '${v.length} places · ${stamped.length}/27 governorates'), style: const TextStyle(color: Colors.white70))])),
        ])),
        sectionTitleInline(tr('أختام المحافظات', 'Governorate stamps')),
        GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), childAspectRatio: 1.5, mainAxisSpacing: 8, crossAxisSpacing: 8, children: govs.map((g) {
          final on = stamped.contains(g.id);
          return Container(decoration: BoxDecoration(color: on ? kGold.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? kGold : Colors.grey.shade400, width: on ? 2 : 1)), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(on ? Icons.verified : Icons.lock_outline, color: on ? kGold : Colors.grey, size: 20), Text(g.name, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: on ? FontWeight.w800 : FontWeight.w400))])));
        }).toList()),
        sectionTitleInline(tr('الأماكن المزارة', 'Visited places')),
        if (v.isEmpty) Text(tr('افتح أي مكان واضغط "سجّل زيارة".', 'Open any place and tap "Mark visited".')),
        ...v.map((p) => PlaceTile(p)),
        note(tr('الأختام تُسجّل يدوياً. لا مكافآت مالية.', 'Stamps are recorded manually. No monetary rewards.')),
      ]),
    );
  }
}

// ============ dashboard ============
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashState();
}

const _packing = ['Passport / ID', 'Visa or e-visa (check official source)', 'Travel insurance', 'Sunscreen and hat', 'Comfortable shoes', 'Modest clothing for religious sites', 'Power adapter (type C/F)', 'Phone charger / power bank', 'Water bottle', 'Cash (EGP) in small notes'];
const _packingAr = ['جواز السفر / البطاقة', 'التأشيرة (تحقق من مصدر رسمي)', 'تأمين السفر', 'كريم واقي وقبعة', 'حذاء مريح', 'ملابس محتشمة للأماكن الدينية', 'محول كهرباء (C/F)', 'شاحن / باور بانك', 'زجاجة ماء', 'نقد بالجنيه فئات صغيرة'];

class _DashState extends State<DashboardScreen> {
  Map<String, dynamic>? wx, fx;
  String wxCity = 'cairo';
  final amount = TextEditingController(text: '100');
  String cur = 'USD';
  final expCtl = TextEditingController();
  final expLbl = TextEditingController();
  final notesCtl = TextEditingController(text: S.notes);
  static const cities = {'cairo': (30.0444, 31.2357), 'alexandria': (31.2001, 29.9187), 'luxor': (25.6872, 32.6396), 'aswan': (24.0889, 32.8998), 'red-sea': (27.2579, 33.8116), 'south-sinai': (27.9158, 34.3300)};
  @override
  void initState() { super.initState(); _wx(); _fx(); }
  Future<void> _wx() async {
    final p = cities[wxCity]!;
    try {
      final r = await http.get(Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=${p.$1}&longitude=${p.$2}&current=temperature_2m,weather_code,wind_speed_10m&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=3')).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200 && mounted) setState(() => wx = jsonDecode(r.body));
    } catch (_) {}
  }
  Future<void> _fx() async {
    try {
      final r = await http.get(Uri.parse('https://open.er-api.com/v6/latest/EGP')).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200 && mounted) setState(() => fx = jsonDecode(r.body));
    } catch (_) {}
  }
  @override
  Widget build(BuildContext c) {
    final total = S.expenses.fold<double>(0, (a, e) => a + (e['amt'] as num).toDouble());
    final rate = (fx?['rates']?[cur] as num?)?.toDouble();
    final a = double.tryParse(amount.text) ?? 0;
    DateTime? start = S.tripStart != null ? DateTime.tryParse(S.tripStart!) : null;
    return Scaffold(
      appBar: AppBar(title: Text(tr('لوحة المسافر', 'Traveler dashboard'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.wb_sunny_outlined, color: kGold), const SizedBox(width: 8), Text(tr('الطقس', 'Weather'), style: const TextStyle(fontWeight: FontWeight.w800)), const Spacer(), DropdownButton<String>(value: wxCity, items: cities.keys.map((k) => DropdownMenuItem(value: k, child: Text(govOf(k).name))).toList(), onChanged: (v) { wxCity = v!; wx = null; setState(() {}); _wx(); })]),
          if (wx == null) Text(tr('يحتاج إنترنت…', 'Needs internet…')) else ...[
            Text('${(wx!['current']['temperature_2m'] as num).round()}°C · ${tr('رياح', 'wind')} ${(wx!['current']['wind_speed_10m'] as num).round()} km/h', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text('${tr('أعلى/أدنى اليوم', 'Today high/low')}: ${(wx!['daily']['temperature_2m_max'][0] as num).round()}° / ${(wx!['daily']['temperature_2m_min'][0] as num).round()}°'),
            Text('Open-Meteo · ${wx!['current']['time']}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.currency_exchange, color: kGold), const SizedBox(width: 8), Text(tr('محوّل العملات', 'Currency converter'), style: const TextStyle(fontWeight: FontWeight.w800))]),
          Row(children: [
            Expanded(child: TextField(controller: amount, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(suffixText: 'EGP'))),
            const SizedBox(width: 10),
            DropdownButton<String>(value: cur, items: ['USD', 'EUR', 'GBP', 'SAR', 'AED', 'RUB', 'CNY'].map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(), onChanged: (v) => setState(() => cur = v!)),
          ]),
          Text(rate == null ? tr('يحتاج إنترنت…', 'Needs internet…') : '= ${(a * rate).toStringAsFixed(2)} $cur', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kGold)),
          Text(fx == null ? '' : 'open.er-api.com · ${fx!['time_last_update_utc']} · ${tr('سعر إرشادي وليس سعر الصرف في البنوك', 'indicative rate, not a bank rate')}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.event, color: kGold), const SizedBox(width: 8), Text(tr('العد التنازلي', 'Trip countdown'), style: const TextStyle(fontWeight: FontWeight.w800)), const Spacer(), TextButton(onPressed: () async { final d = await showDatePicker(context: c, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 730)), initialDate: start ?? DateTime.now().add(const Duration(days: 30))); if (d != null) { S.tripStart = d.toIso8601String(); S.commit(); setState(() {}); } }, child: Text(tr('اختر التاريخ', 'Pick date')))]),
          Text(start == null ? tr('لم يُحدد تاريخ', 'No date set') : tr('${start.difference(DateTime.now()).inDays + 1} يوم متبقي', '${start.difference(DateTime.now()).inDays + 1} days to go'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.account_balance_wallet_outlined, color: kGold), const SizedBox(width: 8), Text('${tr('الميزانية', 'Budget')} · ${total.toStringAsFixed(0)} EGP', style: const TextStyle(fontWeight: FontWeight.w800))]),
          Row(children: [Expanded(child: TextField(controller: expLbl, decoration: InputDecoration(hintText: tr('البند', 'Item')))), const SizedBox(width: 8), SizedBox(width: 90, child: TextField(controller: expCtl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'EGP'))), IconButton(icon: const Icon(Icons.add_circle, color: kGold), onPressed: () { final v = double.tryParse(expCtl.text); if (v == null) return; S.expenses.add({'lbl': expLbl.text, 'amt': v}); S.commit(); expCtl.clear(); expLbl.clear(); setState(() {}); })]),
          for (var i = 0; i < S.expenses.length; i++) ListTile(dense: true, title: Text('${S.expenses[i]['lbl']}'), trailing: Text('${S.expenses[i]['amt']} EGP'), onLongPress: () { S.expenses.removeAt(i); S.commit(); setState(() {}); }),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.checklist, color: kGold), const SizedBox(width: 8), Text(tr('قائمة التجهيز والوثائق', 'Packing and documents'), style: const TextStyle(fontWeight: FontWeight.w800))]),
          for (var i = 0; i < _packing.length; i++) CheckboxListTile(dense: true, value: S.checklist[_packing[i]] ?? false, title: Text(S.ar ? _packingAr[i] : _packing[i]), onChanged: (v) { S.checklist[_packing[i]] = v!; S.commit(); setState(() {}); }),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Icon(Icons.edit_note, color: kGold), const SizedBox(width: 8), Text(tr('ملاحظات (بدون إنترنت)', 'Notes (offline)'), style: const TextStyle(fontWeight: FontWeight.w800))]),
          TextField(controller: notesCtl, maxLines: 5, onChanged: (v) { S.notes = v; S.commit(); }, decoration: const InputDecoration(border: OutlineInputBorder())),
        ]))),
      ]),
    );
  }
}

// ============ transport ============
class TransportScreen extends StatelessWidget {
  const TransportScreen({super.key});
  @override
  Widget build(BuildContext c) {
    Widget link(IconData i, String t, String s, String u) => Card(child: ListTile(leading: Icon(i, color: kGold), title: Text(t), subtitle: Text(s, style: const TextStyle(fontSize: 12)), trailing: const Icon(Icons.open_in_new, size: 18), onTap: () => openUrl(u)));
    return Scaffold(
      appBar: AppBar(title: Text(tr('المواصلات والحجز', 'Transport & booking'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        note(tr('هذه النسخة لا تحجز ولا تدفع داخل التطبيق ولا تعرض توفر الغرف أو الأسعار. نفتح مواقع رسمية أو عامة لتحجز هناك بنفسك.', 'This version does not book or take payments inside the app and shows no availability or prices. We open official or public sites so you book there yourself.')),
        link(Icons.train, tr('قطارات السكة الحديد المصرية', 'Egyptian National Railways'), tr('الموقع الرسمي للحجز', 'Official booking site'), 'https://enr.gov.eg'),
        link(Icons.flight, tr('رحلات الطيران', 'Flights'), tr('Google Flights (بحث مجاني)', 'Google Flights (free search)'), 'https://www.google.com/travel/flights'),
        link(Icons.hotel, tr('الفنادق', 'Hotels'), tr('بحث في خرائط جوجل', 'Search on Google Maps'), 'https://www.google.com/maps/search/hotels+in+Egypt'),
        link(Icons.directions_bus, tr('الحافلات والمترو', 'Buses & metro'), tr('اعرض المحطات القريبة من الخريطة (OSM)', 'See nearby stations on the Map (OSM)'), 'https://www.openstreetmap.org/#map=6/27/30'),
        sectionTitleInline(tr('محطات قريبة منك', 'Stations near you')),
        const NearbyList('station'),
      ]),
    );
  }
}

class NearbyList extends StatefulWidget {
  final String kind;
  const NearbyList(this.kind, {super.key});
  @override
  State<NearbyList> createState() => _NearbyState();
}

class _NearbyState extends State<NearbyList> {
  List<Poi>? l;
  bool busy = false;
  Future<void> _go() async {
    setState(() => busy = true);
    final pos = await getPos();
    if (pos == null) { if (mounted) { setState(() => busy = false); snack(context, tr('الموقع غير متاح', 'Location not available')); } return; }
    try { l = await fetchOsm(widget.kind, pos.latitude, pos.longitude, radius: 8000); } catch (_) { l = []; if (mounted) snack(context, tr('تعذر التحميل', 'Could not load (check internet)')); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext c) => Column(children: [
        if (l == null) OutlinedButton.icon(onPressed: busy ? null : _go, icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location), label: Text(tr('ابحث حولي (يطلب الموقع)', 'Search around me (asks for location)'))),
        if (l != null && l!.isEmpty) Text(tr('لا نتائج', 'No results')),
        ...?l?.take(15).map((o) => ListTile(dense: true, leading: const Icon(Icons.place_outlined), title: Text(o.name), subtitle: Text('${o.dist.toStringAsFixed(1)} km${o.phone != null ? ' · ${o.phone}' : ''}'), onTap: () => openUrl('https://www.google.com/maps/search/?api=1&query=${o.lat},${o.lon}'), trailing: o.phone != null ? IconButton(icon: const Icon(Icons.call), onPressed: () => openUrl('tel:${o.phone}')) : null)),
        if (l != null) Text(tr('بيانات OpenStreetMap غير مؤكدة رسمياً', 'OpenStreetMap data, not officially verified'), style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]);
}

// ============ emergency ============
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(core('emergency')), backgroundColor: Colors.red.shade800, foregroundColor: Colors.white),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          note(tr('هذا التطبيق لا يحل محل الخدمات الرسمية. في الخطر اتصل بالرقم المناسب فوراً.', 'This app does not replace official emergency services. In danger, call the right number immediately.'), icon: Icons.warning_amber),
          ...emergency.map((s) => Card(child: ListTile(leading: CircleAvatar(backgroundColor: Colors.red.shade700, child: const Icon(Icons.call, color: Colors.white)), title: Text(S.ar ? s.ar : s.en, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(s.number, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kNavy)), onTap: () => openUrl('tel:${s.number}')))),
          Wrap(children: emergencySources.map((u) => Padding(padding: const EdgeInsets.all(2), child: ActionChip(label: Text(Uri.parse(u).host, style: const TextStyle(fontSize: 11)), onPressed: () => openUrl(u)))).toList()),
          sectionTitleInline(tr('مستشفيات قريبة', 'Nearby hospitals')),
          const NearbyList('hospital'),
          sectionTitleInline(tr('صيدليات قريبة', 'Nearby pharmacies')),
          const NearbyList('pharmacy'),
          sectionTitleInline(tr('مشاركة موقعي', 'Share my location')),
          FilledButton.icon(onPressed: () async { final p = await getPos(); if (p == null) { if (c.mounted) snack(c, tr('الموقع غير متاح', 'Location not available')); return; } openUrl('https://wa.me/?text=${Uri.encodeComponent('My location: https://www.google.com/maps?q=${p.latitude},${p.longitude}')}'); }, icon: const Icon(Icons.share_location), label: Text(tr('أرسل موقعي عبر واتساب (بموافقتك)', 'Send my location via WhatsApp (you choose the contact)'))),
          note(tr('معلومات السفارات وإمكانية الوصول للكراسي المتحركة غير متوفرة لأنها لم تُتحقق من مصدر رسمي.', 'Embassy details and wheelchair accessibility are not included because they were not verified from an official source.')),
        ]),
      );
}

// ============ settings + status ============
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(core('settings'))),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          Text(tr('اللغة', 'Language'), style: const TextStyle(fontWeight: FontWeight.w800)),
          Wrap(spacing: 8, children: langs.entries.map((e) => ChoiceChip(label: Text(e.value), selected: S.lang == e.key, onSelected: (_) { S.setLang(e.key); setState(() {}); })).toList()),
          note(tr('العربية والإنجليزية كاملتان. بقية اللغات تترجم القوائم الرئيسية فقط، والنصوص التفصيلية تظهر بالإنجليزية.', 'Arabic and English are complete. Other languages translate main navigation only; detailed texts show in English.')),
          const SizedBox(height: 8),
          Text('${tr('حجم الخط', 'Text size')}: ${(S.textScale * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)),
          Slider(value: S.textScale, min: 0.85, max: 1.6, divisions: 15, onChanged: (v) { S.textScale = v; S.commit(); setState(() {}); }),
          SwitchListTile(title: Text(tr('تباين عالٍ', 'High contrast')), value: S.hiContrast, onChanged: (v) { S.hiContrast = v; S.commit(); setState(() {}); }),
          const Divider(),
          ListTile(leading: const Icon(Icons.delete_forever, color: Colors.red), title: Text(tr('حذف كل بياناتي', 'Delete all my data')), subtitle: Text(tr('المحفوظات والرحلات والميزانية. كل البيانات على جهازك فقط.', 'Saved places, trips, budget. All data stays on your device only.')), onTap: () async {
            final ok = await showDialog<bool>(context: c, builder: (_) => AlertDialog(title: Text(tr('تأكيد', 'Confirm')), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('إلغاء', 'Cancel'))), TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('احذف', 'Delete')))]));
            if (ok == true) { S.wipe(); setState(() {}); }
          }),
          const Divider(),
          Text(tr('الخصوصية: لا حسابات ولا خوادم ولا تتبع. الموقع والميكروفون يُطلبان فقط عند استخدام ميزاتهما.', 'Privacy: no accounts, no servers, no tracking. Location and microphone are requested only when you use those features.')),
        ]),
      );
}

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});
  @override
  Widget build(BuildContext c) {
    final works = [
      tr('128 مكاناً في 27 محافظة (ويكيبيديا): أسماء عربي/إنجليزي، وصف، صورة، إحداثيات، مصدر', '128 places in all 27 governorates (Wikipedia): AR/EN names, description, photo, coordinates, source'),
      tr('بحث ذكي بالعربية والإنجليزية مع تصحيح إملائي وبحث صوتي (إن دعمه الجهاز)', 'Search in Arabic/English with typo tolerance and voice search (if the device supports it)'),
      tr('خريطة OpenStreetMap مع فلاتر وموقعك وخدمات قريبة (فنادق، مطاعم، مستشفيات، صيدليات، محطات)', 'OpenStreetMap map with filters, your location and nearby services (hotels, restaurants, hospitals, pharmacies, stations)'),
      tr('مخطط رحلة بمسافات حقيقية، تعديل، تقدّم، تصدير', 'Trip planner with real distances, editing, progress, export'),
      tr('مرشد على الجهاز (بحث في القاعدة، ليس ذكاءً توليدياً) مع صوت ومستويات شرح', 'On-device guide (database search, not generative AI) with voice and explanation levels'),
      tr('أكلات، تاريخ وثقافة، اختبار، جواز سفر وأختام', 'Food, history and culture, quiz, passport stamps'),
      tr('كاميرا وترجمة على الجهاز (ML Kit): علامات الصور، قراءة نص لاتيني، ترجمة بين 8 لغات', 'On-device camera and translator (ML Kit): photo labels, Latin text reading, translation between 8 languages'),
      tr('لوحة المسافر: طقس (Open-Meteo)، عملات (open.er-api)، ميزانية، قائمة تجهيز، ملاحظات', 'Dashboard: weather (Open-Meteo), currency (open.er-api), budget, packing list, notes'),
      tr('طوارئ: أرقام رسمية، مستشفيات قريبة، مشاركة الموقع بموافقتك', 'Emergency: official numbers, nearby hospitals, location sharing with your consent'),
      tr('حسابات مجانية (Firebase) ومجتمع: منشورات، مزوّدو خدمة بمراجعة الإدارة، إعلانات، شاشة إدارة لحساب المالك فقط', 'Free accounts (Firebase) and community: posts, provider listings with admin review, announcements, owner-only admin screen'),
      tr('15 نمط سياحة، 8 لغات للواجهة، حجم خط وتباين', '15 tourism modes, 8 UI languages, text size and contrast'),
    ];
    final no = [
      tr('الحجز والدفع والطيران داخل التطبيق: يحتاج اتفاقيات مدفوعة. نفتح مواقع رسمية فقط', 'In-app booking, payments, flights: needs paid provider agreements. We only link to official sites'),
      tr('مواعيد العمل والأسعار والوصول للكراسي: غير مدرجة لعدم وجود مصدر رسمي مجاني موحد', 'Opening hours, prices, wheelchair access: not included, no free official unified source'),
      tr('ذكاء اصطناعي توليدي (محادثة حرة): يحتاج مفتاح خدمة. لم يُبنَ. وتعرّف الكاميرا عام (علامات) وليس باسم المعلم', 'Generative AI chat: needs a service key, not built. Camera recognition gives generic labels, not exact landmark names'),
      tr('متجر/سوق وتقييمات متقدمة ودردشة فورية: لم تُبنَ. المجتمع محدود بمنشورات ومزوّدين وإعلانات', 'Marketplace, advanced reviews, live chat: not built. Community is posts, provider listings and announcements only'),
      tr('الواقع المعزز و3D والجولات الافتراضية: لم تُبنَ بعد', 'AR, 3D, virtual tours: not built yet'),
      tr('الخرائط بدون إنترنت: الأماكن المحفوظة تعمل، لكن بلاط الخريطة لا يُحمّل', 'Offline maps: saved places work, but map tiles are not downloaded'),
      tr('النصوص بلغات غير العربية والإنجليزية: الواجهة فقط', 'Text in languages other than Arabic and English: UI only'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(tr('ما يعمل وما لا يعمل', 'What works, what does not'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Text('v1.0.0 · ${tr('لم يُجرَّب على هاتف حقيقي بعد', 'not yet run on a real phone')}', style: const TextStyle(color: Colors.grey)),
        sectionTitleInline(tr('يعمل', 'Works')), ...works.map((w) => ListTile(dense: true, leading: const Icon(Icons.check_circle, color: Colors.green), title: Text(w))),
        sectionTitleInline(tr('غير متاح بعد / غير ممكن مجاناً', 'Not available yet / not possible for free')), ...no.map((w) => ListTile(dense: true, leading: const Icon(Icons.remove_circle_outline, color: Colors.orange), title: Text(w))),
        sectionTitleInline(tr('المصادر والتراخيص', 'Sources and licenses')),
        Text(tr('ويكيبيديا / ويكيميديا كومنز (CC BY-SA) · OpenStreetMap (ODbL) · Open-Meteo · open.er-api.com. الأرقام الرسمية من مواقع حكومية.', 'Wikipedia / Wikimedia Commons (CC BY-SA) · OpenStreetMap (ODbL) · Open-Meteo · open.er-api.com. Emergency numbers from government pages.')),
      ]),
    );
  }
}
