import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:image_picker/image_picker.dart';
import 'core.dart';
import 'screens.dart';

const _tl = <String, TranslateLanguage>{
  'en': TranslateLanguage.english, 'ar': TranslateLanguage.arabic, 'fr': TranslateLanguage.french, 'de': TranslateLanguage.german,
  'es': TranslateLanguage.spanish, 'it': TranslateLanguage.italian, 'ru': TranslateLanguage.russian, 'zh': TranslateLanguage.chinese,
};

/// Keywords an on-device label may contain, mapped to places in our database.
const _hints = <String, List<String>>{
  'pyramid': ['giza-pyramid-complex', 'pyramid-of-djoser', 'great-pyramid-of-giza'],
  'sphinx': ['great-sphinx-of-giza'],
  'mosque': ['al-azhar-mosque', 'mosque-of-ibn-tulun', 'al-hakim-mosque'],
  'temple': ['karnak', 'luxor-temple', 'philae', 'abu-simbel-temples'],
  'obelisk': ['unfinished-obelisk', 'karnak'],
  'beach': ['giftun-islands', 'mersa-matruh'],
  'coral': ['ras-muhammad-national-park', 'blue-hole-red-sea'],
  'desert': ['white-desert-national-park', 'siwa-oasis'],
  'museum': ['egyptian-museum', 'grand-egyptian-museum'],
  'castle': ['cairo-citadel', 'citadel-of-qaitbay'],
  'fortification': ['cairo-citadel', 'citadel-of-qaitbay'],
  'church': ['hanging-church', 'coptic-cairo'],
  'monastery': ['saint-catherine-s-monastery'],
  'tomb': ['valley-of-the-kings'],
  'statue': ['colossi-of-memnon'],
  'sculpture': ['colossi-of-memnon'],
  'ruins': ['karnak', 'memphis-egypt'],
  'lighthouse': ['port-said-lighthouse'],
  'tower': ['cairo-tower'],
  'bridge': ['stanley-bridge'],
  'dam': ['aswan-high-dam'],
};

class AiToolsScreen extends StatelessWidget {
  const AiToolsScreen({super.key});
  @override
  Widget build(BuildContext c) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(title: Text(tr('أدوات ذكية على الجهاز', 'On-device smart tools')), bottom: TabBar(indicatorColor: kGold, labelColor: kGold2, unselectedLabelColor: Colors.white70, tabs: [Tab(icon: const Icon(Icons.photo_camera), text: tr('تعرّف بالكاميرا', 'Camera')), Tab(icon: const Icon(Icons.translate), text: tr('ترجمة', 'Translate'))])),
          body: const TabBarView(children: [RecognizeTab(), TranslateTab()]),
        ),
      );
}

class RecognizeTab extends StatefulWidget {
  const RecognizeTab({super.key});
  @override
  State<RecognizeTab> createState() => _RecState();
}

class _RecState extends State<RecognizeTab> {
  File? img;
  List<ImageLabel>? labels;
  String? ocr;
  String? ocrTr;
  bool busy = false;
  String? err;
  Future<void> _pick(ImageSource s) async {
    try {
      final x = await ImagePicker().pickImage(source: s, maxWidth: 1600);
      if (x == null) return;
      setState(() { img = File(x.path); busy = true; labels = null; ocr = null; ocrTr = null; err = null; });
      final inp = InputImage.fromFilePath(x.path);
      final lb = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.45));
      final l = await lb.processImage(inp);
      await lb.close();
      final tr0 = TextRecognizer(script: TextRecognitionScript.latin);
      final t = await tr0.processImage(inp);
      await tr0.close();
      setState(() { labels = l; ocr = t.text.trim(); busy = false; });
    } catch (e) { setState(() { busy = false; err = '$e'; }); }
  }
  Future<void> _translateOcr() async {
    if (ocr == null || ocr!.isEmpty) return;
    setState(() => busy = true);
    try {
      final id = LanguageIdentifier(confidenceThreshold: 0.4);
      final code = await id.identifyLanguage(ocr!);
      await id.close();
      final src = _tl[code] ?? TranslateLanguage.english;
      final tgt = _tl[S.lang] ?? TranslateLanguage.english;
      final mm = OnDeviceTranslatorModelManager();
      await mm.downloadModel(src.bcpCode); await mm.downloadModel(tgt.bcpCode);
      final tl = OnDeviceTranslator(sourceLanguage: src, targetLanguage: tgt);
      final r = await tl.translateText(ocr!);
      await tl.close();
      setState(() { ocrTr = r; busy = false; });
    } catch (e) { setState(() { busy = false; err = tr('تعذرت الترجمة (أول مرة تحتاج إنترنت لتحميل النموذج)', 'Translation failed (the first time needs internet to download the model)'); }); }
  }
  @override
  Widget build(BuildContext c) {
    final matches = <Place>[];
    for (final l in labels ?? <ImageLabel>[]) {
      final k = l.label.toLowerCase();
      for (final h in _hints.entries) {
        if (k.contains(h.key)) { for (final id in h.value) { final p = placeById(id); if (p != null && !matches.contains(p)) matches.add(p); } }
      }
    }
    return ListView(padding: const EdgeInsets.all(14), children: [
      note(tr('تعرّف على الجهاز (ML Kit) يصف محتوى الصورة بعلامات عامة مع نسبة ثقة. لا يتعرف على المعلم بالاسم بدقة، وقد يخطئ.', 'On-device recognition (ML Kit) describes the photo with general labels and a confidence value. It does not identify specific landmarks by name reliably and can be wrong.'), icon: Icons.photo_camera),
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: busy ? null : () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera), label: Text(tr('كاميرا', 'Camera')))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: busy ? null : () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library), label: Text(tr('المعرض', 'Gallery')))),
      ]),
      if (img != null) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(img!, height: 220, fit: BoxFit.cover))),
      if (busy) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: kGold))),
      if (err != null) Text(err!, style: const TextStyle(color: Colors.red)),
      if (labels != null) ...[
        sectionTitleInline(tr('ما يبدو في الصورة', 'What it looks like')),
        if (labels!.isEmpty) Text(tr('لم يتعرف على شيء بثقة كافية.', 'Nothing recognized with enough confidence.')),
        ...labels!.map((l) => ListTile(dense: true, title: Text(l.label), trailing: Text('${(l.confidence * 100).round()}%', style: const TextStyle(color: kGold, fontWeight: FontWeight.w800)))),
        if (matches.isNotEmpty) ...[sectionTitleInline(tr('أماكن قد تكون مرتبطة (تخمين)', 'Possibly related places (a guess)')), ...matches.take(5).map((p) => PlaceTile(p))],
        if (ocr != null && ocr!.isNotEmpty) ...[
          sectionTitleInline(tr('نص مقروء (لاتيني فقط)', 'Text found (Latin script only)')),
          Text(ocr!),
          OutlinedButton.icon(onPressed: busy ? null : _translateOcr, icon: const Icon(Icons.translate), label: Text(tr('ترجم النص للغتي', 'Translate this text to my language'))),
          if (ocrTr != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(ocrTr!, style: const TextStyle(fontWeight: FontWeight.w700, color: kNavy2))),
        ],
      ],
    ]);
  }
}

class TranslateTab extends StatefulWidget {
  const TranslateTab({super.key});
  @override
  State<TranslateTab> createState() => _TrState();
}

class _TrState extends State<TranslateTab> {
  String from = 'en', to = 'ar';
  final ctl = TextEditingController();
  String? out;
  bool busy = false;
  String? err;
  Future<void> _go() async {
    if (ctl.text.trim().isEmpty) return;
    setState(() { busy = true; err = null; });
    try {
      final mm = OnDeviceTranslatorModelManager();
      await mm.downloadModel(_tl[from]!.bcpCode); await mm.downloadModel(_tl[to]!.bcpCode);
      final t = OnDeviceTranslator(sourceLanguage: _tl[from]!, targetLanguage: _tl[to]!);
      out = await t.translateText(ctl.text);
      await t.close();
    } catch (e) { err = tr('تعذرت الترجمة. أول استخدام يحتاج إنترنت لتحميل نموذج اللغة (مجاني).', 'Translation failed. First use needs internet to download the language model (free).'); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext c) => ListView(padding: const EdgeInsets.all(14), children: [
        note(tr('ترجمة على الجهاز (ML Kit). تُحمّل نماذج اللغات مرة واحدة ثم تعمل بدون إنترنت.', 'On-device translation (ML Kit). Language models download once, then work offline.')),
        Row(children: [
          Expanded(child: DropdownButton<String>(isExpanded: true, value: from, items: langs.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(), onChanged: (v) => setState(() => from = v!))),
          IconButton(icon: const Icon(Icons.swap_horiz), onPressed: () => setState(() { final t = from; from = to; to = t; })),
          Expanded(child: DropdownButton<String>(isExpanded: true, value: to, items: langs.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(), onChanged: (v) => setState(() => to = v!))),
        ]),
        TextField(controller: ctl, maxLines: 4, decoration: InputDecoration(border: const OutlineInputBorder(), hintText: tr('اكتب النص…', 'Type text…'))),
        const SizedBox(height: 8),
        FilledButton.icon(onPressed: busy ? null : _go, icon: const Icon(Icons.translate), label: Text(tr('ترجم', 'Translate'))),
        if (busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: kGold))),
        if (err != null) Text(err!, style: const TextStyle(color: Colors.red)),
        if (out != null) Container(margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kSand, borderRadius: BorderRadius.circular(14)), child: SelectableText(out!, style: const TextStyle(fontSize: 18, height: 1.5))),
      ]);
}
