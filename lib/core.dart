import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ---------- brand ----------
const kNavy = Color(0xFF0B1F3A);
const kNavy2 = Color(0xFF14315A);
const kGold = Color(0xFFC9A227);
const kGold2 = Color(0xFFECC95C);
const kSand = Color(0xFFF3E6CF);
const kSandLight = Color(0xFFFAF4E8);

// ---------- languages ----------
const langs = <String, String>{
  'en': 'English',
  'ar': 'العربية',
  'fr': 'Français',
  'de': 'Deutsch',
  'es': 'Español',
  'it': 'Italiano',
  'ru': 'Русский',
  'zh': '中文',
};

/// Core navigation strings for the extra languages. Content text (place
/// descriptions) is only available in Arabic and English and falls back to
/// English; the UI says so in Settings.
const _core = <String, Map<String, String>>{
  'home': {'en': 'Home', 'ar': 'الرئيسية', 'fr': 'Accueil', 'de': 'Start', 'es': 'Inicio', 'it': 'Home', 'ru': 'Главная', 'zh': '首页'},
  'explore': {'en': 'Explore', 'ar': 'استكشف', 'fr': 'Explorer', 'de': 'Entdecken', 'es': 'Explorar', 'it': 'Esplora', 'ru': 'Обзор', 'zh': '探索'},
  'map': {'en': 'Map', 'ar': 'الخريطة', 'fr': 'Carte', 'de': 'Karte', 'es': 'Mapa', 'it': 'Mappa', 'ru': 'Карта', 'zh': '地图'},
  'trips': {'en': 'Trips', 'ar': 'رحلاتي', 'fr': 'Voyages', 'de': 'Reisen', 'es': 'Viajes', 'it': 'Viaggi', 'ru': 'Поездки', 'zh': '行程'},
  'more': {'en': 'More', 'ar': 'المزيد', 'fr': 'Plus', 'de': 'Mehr', 'es': 'Más', 'it': 'Altro', 'ru': 'Ещё', 'zh': '更多'},
  'search': {'en': 'Search places, cities, dishes…', 'ar': 'ابحث عن أماكن، مدن، أكلات…', 'fr': 'Rechercher…', 'de': 'Suchen…', 'es': 'Buscar…', 'it': 'Cerca…', 'ru': 'Поиск…', 'zh': '搜索…'},
  'tagline': {'en': 'Discover the Timeless Magic of Egypt', 'ar': 'اكتشف سحر مصر الخالد', 'fr': "Découvrez la magie intemporelle de l'Égypte", 'de': 'Entdecke die zeitlose Magie Ägyptens', 'es': 'Descubre la magia eterna de Egipto', 'it': "Scopri la magia senza tempo dell'Egitto", 'ru': 'Откройте вечную магию Египта', 'zh': '探索埃及永恒的魅力'},
  'emergency': {'en': 'Emergency', 'ar': 'الطوارئ', 'fr': 'Urgence', 'de': 'Notfall', 'es': 'Emergencia', 'it': 'Emergenza', 'ru': 'Экстренные', 'zh': '紧急'},
  'settings': {'en': 'Settings', 'ar': 'الإعدادات', 'fr': 'Réglages', 'de': 'Einstellungen', 'es': 'Ajustes', 'it': 'Impostazioni', 'ru': 'Настройки', 'zh': '设置'},
  'favorites': {'en': 'Saved', 'ar': 'المحفوظات', 'fr': 'Favoris', 'de': 'Gespeichert', 'es': 'Guardados', 'it': 'Salvati', 'ru': 'Сохранённое', 'zh': '收藏'},
  'guide': {'en': 'Egypt Guide', 'ar': 'مرشد مصر', 'fr': 'Guide', 'de': 'Guide', 'es': 'Guía', 'it': 'Guida', 'ru': 'Гид', 'zh': '向导'},
};

class AppState extends ChangeNotifier {
  late SharedPreferences p;
  String lang = 'en';
  Set<String> fav = {};
  List<String> recent = [];
  Set<String> visited = {};
  String mode = 'international';
  double textScale = 1.0;
  bool hiContrast = false;
  bool onboarded = false;
  List<Map<String, dynamic>> trips = [];
  List<Map<String, dynamic>> expenses = [];
  Map<String, bool> checklist = {};
  String notes = '';
  String? tripStart;
  int quizBest = 0;
  List<String> searchHistory = [];

  bool get ar => lang == 'ar';
  TextDirection get dir => ar ? TextDirection.rtl : TextDirection.ltr;

  Future<void> load() async {
    p = await SharedPreferences.getInstance();
    lang = p.getString('lang') ?? 'en';
    fav = (p.getStringList('fav') ?? []).toSet();
    recent = p.getStringList('recent') ?? [];
    visited = (p.getStringList('visited') ?? []).toSet();
    mode = p.getString('mode') ?? 'international';
    textScale = p.getDouble('ts') ?? 1.0;
    hiContrast = p.getBool('hc') ?? false;
    onboarded = p.getBool('onb') ?? false;
    trips = _jl('trips');
    expenses = _jl('exp');
    final cl = p.getString('chk');
    if (cl != null) checklist = (jsonDecode(cl) as Map).map((k, v) => MapEntry(k as String, v as bool));
    notes = p.getString('notes') ?? '';
    tripStart = p.getString('tstart');
    quizBest = p.getInt('qbest') ?? 0;
    searchHistory = p.getStringList('sh') ?? [];
  }

  List<Map<String, dynamic>> _jl(String k) {
    final s = p.getString(k);
    if (s == null) return [];
    return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void _save() {
    p.setString('lang', lang);
    p.setStringList('fav', fav.toList());
    p.setStringList('recent', recent);
    p.setStringList('visited', visited.toList());
    p.setString('mode', mode);
    p.setDouble('ts', textScale);
    p.setBool('hc', hiContrast);
    p.setBool('onb', onboarded);
    p.setString('trips', jsonEncode(trips));
    p.setString('exp', jsonEncode(expenses));
    p.setString('chk', jsonEncode(checklist));
    p.setString('notes', notes);
    if (tripStart != null) p.setString('tstart', tripStart!);
    p.setInt('qbest', quizBest);
    p.setStringList('sh', searchHistory);
    notifyListeners();
  }

  void commit() => _save();
  void setLang(String l) { lang = l; _save(); }
  void toggleFav(String id) { fav.contains(id) ? fav.remove(id) : fav.add(id); _save(); }
  void toggleVisited(String id) { visited.contains(id) ? visited.remove(id) : visited.add(id); _save(); }
  void view(String id) { recent.remove(id); recent.insert(0, id); if (recent.length > 12) recent = recent.sublist(0, 12); _save(); }
  void addSearch(String q) { searchHistory.remove(q); searchHistory.insert(0, q); if (searchHistory.length > 8) searchHistory = searchHistory.sublist(0, 8); _save(); }
  void wipe() {
    fav = {}; recent = []; visited = {}; trips = []; expenses = []; checklist = {}; notes = ''; tripStart = null;
    quizBest = 0; searchHistory = []; p.clear(); onboarded = true; _save();
  }
}

late AppState S;

/// Arabic / English inline helper. Other languages fall back to English.
String tr(String ar, String en) => S.ar ? ar : en;
String core(String k) => _core[k]?[S.lang] ?? _core[k]?['en'] ?? k;

// ---------- data ----------
class Gov {
  final String id, ar, en;
  const Gov(this.id, this.ar, this.en);
  String get name => S.ar ? ar : en;
}

const govs = <Gov>[
  Gov('cairo', 'القاهرة', 'Cairo'), Gov('giza', 'الجيزة', 'Giza'), Gov('alexandria', 'الإسكندرية', 'Alexandria'),
  Gov('qalyubia', 'القليوبية', 'Qalyubia'), Gov('port-said', 'بورسعيد', 'Port Said'), Gov('suez', 'السويس', 'Suez'),
  Gov('damietta', 'دمياط', 'Damietta'), Gov('dakahlia', 'الدقهلية', 'Dakahlia'), Gov('sharqia', 'الشرقية', 'Sharqia'),
  Gov('gharbia', 'الغربية', 'Gharbia'), Gov('monufia', 'المنوفية', 'Monufia'), Gov('kafr-el-sheikh', 'كفر الشيخ', 'Kafr El Sheikh'),
  Gov('beheira', 'البحيرة', 'Beheira'), Gov('ismailia', 'الإسماعيلية', 'Ismailia'), Gov('faiyum', 'الفيوم', 'Faiyum'),
  Gov('beni-suef', 'بني سويف', 'Beni Suef'), Gov('minya', 'المنيا', 'Minya'), Gov('asyut', 'أسيوط', 'Asyut'),
  Gov('sohag', 'سوهاج', 'Sohag'), Gov('qena', 'قنا', 'Qena'), Gov('luxor', 'الأقصر', 'Luxor'), Gov('aswan', 'أسوان', 'Aswan'),
  Gov('red-sea', 'البحر الأحمر', 'Red Sea'), Gov('new-valley', 'الوادي الجديد', 'New Valley'), Gov('matrouh', 'مطروح', 'Matrouh'),
  Gov('north-sinai', 'شمال سيناء', 'North Sinai'), Gov('south-sinai', 'جنوب سيناء', 'South Sinai'),
];
Gov govOf(String id) => govs.firstWhere((g) => g.id == id, orElse: () => govs.first);

class Cat {
  final String id, ar, en;
  final IconData icon;
  const Cat(this.id, this.ar, this.en, this.icon);
  String get name => S.ar ? ar : en;
}

const cats = <Cat>[
  Cat('historic', 'آثار وتاريخ', 'Historic sites', Icons.account_balance),
  Cat('museum', 'متاحف', 'Museums', Icons.museum),
  Cat('religious', 'دينية', 'Religious', Icons.mosque),
  Cat('nature', 'طبيعة وصحراء', 'Nature & desert', Icons.terrain),
  Cat('beach', 'شواطئ وجزر', 'Beaches & islands', Icons.beach_access),
  Cat('resort', 'منتجعات', 'Resorts', Icons.hotel),
  Cat('market', 'أسواق', 'Markets', Icons.storefront),
  Cat('culture', 'ثقافة', 'Culture', Icons.theater_comedy),
  Cat('landmark', 'معالم', 'Landmarks', Icons.location_city),
  Cat('entertainment', 'ترفيه', 'Entertainment', Icons.park),
  Cat('city', 'مدن', 'Cities', Icons.apartment),
];
Cat catOf(String id) => cats.firstWhere((c) => c.id == id, orElse: () => cats.first);

class Place {
  final String id, en, gov, cat;
  final String? ar, sEn, sAr, dEn, dAr, img, uEn, uAr;
  final double? lat, lon;
  Place(Map j)
      : id = j['id'], en = j['en'], ar = j['ar'], gov = j['gov'], cat = j['cat'],
        lat = (j['lat'] as num?)?.toDouble(), lon = (j['lon'] as num?)?.toDouble(),
        dEn = j['dEn'], dAr = j['dAr'], sEn = j['sEn'], sAr = j['sAr'], img = j['img'], uEn = j['uEn'], uAr = j['uAr'];
  String get name => S.ar ? (ar ?? en) : en;
  String get altName => S.ar ? en : (ar ?? '');
  String get desc => S.ar ? (dAr ?? dEn ?? '') : (dEn ?? dAr ?? '');
  String get short => S.ar ? (sAr ?? sEn ?? '') : (sEn ?? sAr ?? '');
  String get url => S.ar ? (uAr ?? uEn ?? '') : (uEn ?? uAr ?? '');
  bool get hasCoords => lat != null && lon != null;
}

class Entry {
  final String id, en, kind;
  final String? ar, dEn, dAr, img, uEn, uAr;
  Entry(Map j)
      : id = j['id'], en = j['en'], ar = j['ar'], kind = j['kind'], dEn = j['dEn'], dAr = j['dAr'],
        img = j['img'], uEn = j['uEn'], uAr = j['uAr'];
  String get name => S.ar ? (ar ?? en) : en;
  String get desc => S.ar ? (dAr ?? dEn ?? '') : (dEn ?? dAr ?? '');
  String get url => S.ar ? (uAr ?? uEn ?? '') : (uEn ?? uAr ?? '');
}

List<Place> places = [];
List<Entry> culture = [];
const dataDate = '2026-11-27';

Future<void> loadData() async {
  final a = jsonDecode(await rootBundle.loadString('assets/data/places.json')) as List;
  places = a.map((e) => Place(e as Map)).toList();
  final b = jsonDecode(await rootBundle.loadString('assets/data/culture.json')) as List;
  culture = b.map((e) => Entry(e as Map)).toList();
}

Place? placeById(String id) {
  for (final p in places) { if (p.id == id) return p; }
  return null;
}

// ---------- utils ----------
double km(double a, double b, double c, double d) => Geolocator.distanceBetween(a, b, c, d) / 1000;

String normalize(String s) {
  var t = s.toLowerCase();
  t = t.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
  t = t.replaceAll(RegExp('[أإآٱ]'), 'ا').replaceAll('ى', 'ي').replaceAll('ة', 'ه');
  t = t.replaceAll(RegExp(r"[^a-z0-9\u0600-\u06FF ]"), ' ');
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

int _lev(String a, String b) {
  if ((a.length - b.length).abs() > 2) return 9;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = <int>[i];
    for (var j = 1; j <= b.length; j++) {
      cur.add(math.min(math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)));
    }
    prev = cur;
  }
  return prev.last;
}

/// Ranked search over places: exact, prefix, substring, then typo-tolerant.
List<Place> searchPlaces(String q, {String? gov, String? cat}) {
  final nq = normalize(q);
  var base = places.where((p) => (gov == null || p.gov == gov) && (cat == null || p.cat == cat));
  if (nq.isEmpty) return base.toList();
  final toks = nq.split(' ');
  final scored = <MapEntry<Place, double>>[];
  for (final p in base) {
    final names = [normalize(p.en), normalize(p.ar ?? ''), normalize(govOf(p.gov).en), normalize(govOf(p.gov).ar), normalize(catOf(p.cat).en), normalize(catOf(p.cat).ar)];
    final desc = normalize((p.dEn ?? '') + ' ' + (p.dAr ?? ''));
    double sc = 0;
    for (final t in toks) {
      double best = 0;
      for (var i = 0; i < names.length; i++) {
        final n = names[i];
        if (n.isEmpty) continue;
        final w = i < 2 ? 1.0 : 0.5;
        if (n == nq) best = math.max(best, 10 * w);
        else if (n.startsWith(t)) best = math.max(best, 6 * w);
        else if (n.contains(t)) best = math.max(best, 4 * w);
        else if (t.length > 3) {
          for (final nt in n.split(' ')) {
            if (_lev(t, nt) <= (t.length > 6 ? 2 : 1)) best = math.max(best, 2.5 * w);
          }
        }
      }
      if (best == 0 && t.length > 3 && desc.contains(t)) best = 1;
      sc += best;
    }
    if (sc > 0) scored.add(MapEntry(p, sc));
  }
  scored.sort((a, b) => b.value.compareTo(a.value));
  return scored.map((e) => e.key).toList();
}

// ---------- modes ----------
class Mode {
  final String id, ar, en;
  final List<String> cats;
  const Mode(this.id, this.ar, this.en, this.cats);
  String get name => S.ar ? ar : en;
}

const modes = <Mode>[
  Mode('family', 'سياحة عائلية', 'Family tourism', ['entertainment', 'beach', 'museum', 'nature']),
  Mode('student', 'سياحة الطلاب', 'Student tourism', ['museum', 'historic', 'culture']),
  Mode('historical', 'مستكشف التاريخ', 'Historical explorer', ['historic', 'museum']),
  Mode('adventure', 'مغامرات', 'Adventure explorer', ['nature', 'beach']),
  Mode('luxury', 'سياحة فاخرة', 'Luxury tourism', ['resort', 'beach', 'culture']),
  Mode('budget', 'مسافر اقتصادي', 'Budget traveler', ['historic', 'market', 'city']),
  Mode('religious', 'سياحة دينية', 'Religious tourism', ['religious']),
  Mode('access', 'سهولة الوصول', 'Accessibility mode', ['museum', 'culture', 'entertainment']),
  Mode('eco', 'سياحة بيئية', 'Eco-tourism', ['nature', 'beach']),
  Mode('photo', 'وضع التصوير', 'Photography mode', ['nature', 'historic', 'landmark']),
  Mode('food', 'مستكشف الطعام', 'Food explorer', ['market', 'city']),
  Mode('solo', 'مسافر منفرد', 'Solo traveler', ['museum', 'market', 'historic']),
  Mode('group', 'رحلات جماعية', 'Group travel', ['historic', 'resort', 'beach']),
  Mode('resident', 'مقيم في مصر', 'Egyptian resident', ['beach', 'resort', 'nature']),
  Mode('international', 'سائح دولي', 'International tourist', ['historic', 'museum', 'beach']),
];
Mode modeOf(String id) => modes.firstWhere((m) => m.id == id, orElse: () => modes.last);

// ---------- emergency (official numbers, same set verified for SOS Egypt) ----------
class Svc {
  final String number, ar, en;
  const Svc(this.number, this.ar, this.en);
}

const emergency = <Svc>[
  Svc('123', 'الإسعاف', 'Ambulance'),
  Svc('122', 'النجدة (الشرطة)', 'Police emergency'),
  Svc('180', 'المطافئ (الحماية المدنية)', 'Fire & Civil Protection'),
  Svc('126', 'شرطة السياحة', 'Tourist police'),
  Svc('128', 'شرطة المرور', 'Traffic police'),
  Svc('129', 'طوارئ الغاز الطبيعي', 'Natural gas emergency'),
  Svc('16000', 'نجدة الطفل', 'Child helpline'),
];
const emergencySources = [
  'https://kfs.gov.eg/directory',
  'https://www.giza.gov.eg/Services/Emergency%20services.aspx',
  'https://cpa.gov.eg/ar-eg/%D8%A3%D8%B1%D9%82%D8%A7%D9%85-%D8%AA%D9%87%D9%85%D9%83',
];

// ---------- OpenStreetMap services (Overpass, free) ----------
class Poi {
  final String name, kind;
  final double lat, lon, dist;
  final String? phone, website;
  Poi(this.name, this.kind, this.lat, this.lon, this.dist, this.phone, this.website);
}

const _osmFilters = <String, List<String>>{
  'hotel': ['nwr["tourism"~"hotel|resort|guest_house|hostel"]'],
  'restaurant': ['nwr["amenity"="restaurant"]', 'nwr["amenity"="cafe"]'],
  'hospital': ['nwr["amenity"="hospital"]'],
  'pharmacy': ['nwr["amenity"="pharmacy"]'],
  'police': ['nwr["amenity"="police"]'],
  'station': ['nwr["railway"="station"]', 'nwr["amenity"="bus_station"]'],
  'museum': ['nwr["tourism"="museum"]'],
  'beach': ['nwr["natural"="beach"]'],
};
const osmKinds = ['hotel', 'restaurant', 'hospital', 'pharmacy', 'police', 'station'];

Future<List<Poi>> fetchOsm(String kind, double lat, double lon, {int radius = 5000}) async {
  final f = _osmFilters[kind]!;
  final q = '[out:json][timeout:20];(${f.map((x) => '$x(around:$radius,$lat,$lon);').join()});out center 60;';
  Object? err;
  for (final ep in const ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter']) {
    try {
      final r = await http.post(Uri.parse(ep), body: {'data': q}, headers: {'User-Agent': 'EgyptDiscover/1.0'}).timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) { err = 'HTTP ${r.statusCode}'; continue; }
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      final out = <Poi>[];
      for (final e in (j['elements'] as List)) {
        final t = (e['tags'] ?? {}) as Map;
        final la = (e['lat'] ?? e['center']?['lat']) as num?;
        final lo = (e['lon'] ?? e['center']?['lon']) as num?;
        final name = (t['name:ar'] != null && S.ar ? t['name:ar'] : (t['name:en'] ?? t['name']))?.toString() ?? '';
        if (la == null || lo == null || name.isEmpty) continue;
        out.add(Poi(name, kind, la.toDouble(), lo.toDouble(), km(lat, lon, la.toDouble(), lo.toDouble()),
            (t['phone'] ?? t['contact:phone'])?.toString(), (t['website'] ?? t['contact:website'])?.toString()));
      }
      out.sort((a, b) => a.dist.compareTo(b.dist));
      return out.take(40).toList();
    } catch (e) { err = e; }
  }
  throw Exception('$err');
}

Future<Position?> getPos() async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
    return await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium)).timeout(const Duration(seconds: 15));
  } catch (_) { return null; }
}

// ---------- itinerary ----------
class Stop {
  String id; bool done;
  Stop(this.id, [this.done = false]);
}

/// Builds day plans from real coordinates: picks places in chosen governorates
/// that match interests, then orders each day by nearest neighbour.
List<List<String>> buildItinerary({required List<String> govIds, required List<String> interests, required int days, int perDay = 3}) {
  var pool = places.where((p) => p.hasCoords && p.cat != 'city' && govIds.contains(p.gov)).toList();
  if (pool.isEmpty) return [];
  int score(Place p) => (interests.contains(p.cat) ? 2 : 0) + (p.img != null ? 1 : 0);
  pool.sort((a, b) => score(b).compareTo(score(a)));
  final need = days * perDay;
  final chosen = pool.take(need).toList();
  final plan = <List<String>>[];
  final left = List<Place>.from(chosen);
  for (var d = 0; d < days && left.isNotEmpty; d++) {
    final day = <Place>[left.removeAt(0)];
    while (day.length < perDay && left.isNotEmpty) {
      final last = day.last;
      left.sort((a, b) => km(last.lat!, last.lon!, a.lat!, a.lon!).compareTo(km(last.lat!, last.lon!, b.lat!, b.lon!)));
      day.add(left.removeAt(0));
    }
    plan.add(day.map((e) => e.id).toList());
  }
  return plan;
}

String shortText(String s, int sentences) {
  final parts = s.split(RegExp(r'(?<=[.!؟?])\s+'));
  return parts.take(sentences).join(' ');
}
