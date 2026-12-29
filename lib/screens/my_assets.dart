/* (3.258.0 – his words of 26-12-2026 for the employees' assets – laptop, mobile, SIM, bike …; his picture 8, final) MY ASSETS – what the company has given him. Menu › My assets.
 *   MyAssetsScreen – a new thing on top: its details and "Have you received it?" – Yes, received / No (the HR office is told); then what is with him, its value; what he gave back before.
 *   one thing      – its photo, every detail (an insurance that ends is red), the bill and the papers inside the app, "Lost or damaged? Inform HR".
 * rcl-hr lib/act_assets.js: myAssets · myAssetAnswer · myAssetTellSave · myAssetFile. Nothing of it is kept on the phone. */
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart' show popDialog;
import '../ui/scope.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'leave.dart' show leaveHero;
import 'my_docs.dart' show FileViewer, ViewFile;
import 'messages.dart' show FileHold, FilesRow;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(Object? v) {
  final d = '${v ?? ''}';
  return d.length >= 10 ? '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}' : d;
}

Color get _red => sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E);

/// ₹ 1,67,500 – the Indian way; paise only when there are any
String rupees(num v) {
  final neg = v < 0, x = v.abs(), whole = x.floor(), p = ((x - whole) * 100).round();
  var s = '$whole';
  if (s.length > 3) {
    final tail = s.substring(s.length - 3);
    var head = s.substring(0, s.length - 3);
    final out = <String>[];
    while (head.length > 2) {
      out.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) out.insert(0, head);
    s = '${out.join(',')},$tail';
  }
  return '${neg ? '− ' : ''}₹ $s${p > 0 ? '.${'$p'.padLeft(2, '0')}' : ''}';
}

String _worth(Map a) => a['rent'] != null ? '${rupees(a['rent'] as num)} ${_t('a month', 'महिना')}' : a['value'] != null ? rupees(a['value'] as num) : '';

// the details' names in Marathi – by their key (a key it does not know: as the server says it)
const _names = {
  'serial': 'Serial number', 'ram': 'RAM', 'disk': 'Disk', 'charger': 'Charger दिला', 'bag': 'Bag दिली', 'warranty': 'Warranty कधीपर्यंत', 'imei1': 'IMEI 1', 'imei2': 'IMEI 2', 'number': 'Mobile number', 'simno': 'SIM number', 'plan': 'Plan',
  'vehicle': 'गाडी नंबर', 'chassis': 'Chassis number', 'engine': 'Engine number', 'insurance': 'Insurance कधीपर्यंत', 'puc': 'PUC कधीपर्यंत', 'note': 'माहिती',
};
String _name(Map l) => _t('${l['n']}', _names['${l['k']}'] ?? '${l['n']}');
String _value(Map l) => '${l['v']}' == 'Yes' ? _t('Yes', 'हो') : '${l['v']}' == 'No' ? _t('No', 'नाही') : '${l['v']}';

/// the sign of a kind of thing: icon, soft colour, ink (salary_cost.dart shows the same)
(IconData, Color, Color) assetLook(String type) => switch (type) {
      'laptop' => (Icons.laptop_mac_rounded, const Color(0xFFE0E9FC), const Color(0xFF1F55C4)),
      'macbook' => (Icons.laptop_mac_rounded, const Color(0xFFE6E8EE), const Color(0xFF3A4356)),
      'mobile' => (Icons.smartphone_rounded, const Color(0xFFDDE3F3), const Color(0xFF13214A)),
      'sim' => (Icons.sim_card_outlined, const Color(0xFFFFF0CC), const Color(0xFF8A5A00)),
      'bike' => (Icons.two_wheeler_rounded, const Color(0xFFFDE2E0), const Color(0xFFB4231A)),
      'car' => (Icons.directions_car_rounded, const Color(0xFFFFF0CC), const Color(0xFF8A5A00)),      // (3.262.0) the type "Car" of rcl-hr step 45
      _ => (Icons.devices_other_rounded, const Color(0xFFE4EEF7), const Color(0xFF3F74A0)),
    };

(IconData, Color, Color) _look(String type) {
  final (i, bg, ink) = assetLook(type);
  return sk.dark ? (i, Color.alphaBlend(bg.withValues(alpha: .16), sk.card), Color.lerp(ink, Colors.white, .55)!) : (i, bg, ink);
}

Widget _sign(String type, {double size = 46}) {
  final (i, bg, ink) = _look(type);
  return Container(width: size, height: size, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * .28)), child: Icon(i, size: size * .54, color: ink));
}

Widget _chip(String text, Color bg, Color ink, {Key? key}) => Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: sk.dark ? ink.withValues(alpha: .22) : bg, borderRadius: BorderRadius.circular(99)),
    child: m.Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sk.dark ? Color.lerp(ink, Colors.white, .6) : ink)));

/// what is said under one thing: he said something · it waits for him · its paper ends · received
Widget? _state(Map a) {
  final told = a['told'] as Map?, k = '${a['answer'] ?? ''}', id = a['give'];
  if (told != null) return _chip('${told['kind']}' == 'lost' ? _t('Lost. HR has been informed.', 'हरवली – HR ला कळवले') : _t('Damaged. HR has been informed.', 'बिघडली – HR ला कळवले'), const Color(0xFFFDE2E0), const Color(0xFFA3211A), key: Key('ma-st-$id'));
  if (k == 'no') return _chip(_t('Not received. HR has been informed.', 'मिळाली नाही – HR ला कळवले'), const Color(0xFFFDE2E0), const Color(0xFFA3211A), key: Key('ma-st-$id'));
  if (k.isEmpty) return _chip(_t('Confirm', 'Confirm करा'), const Color(0xFFFFF0CC), const Color(0xFF7A5200), key: Key('ma-st-$id'));
  if ('${a['ends'] ?? ''}'.isNotEmpty) return _chip(_endsText(a), const Color(0xFFFDE2E0), const Color(0xFFA3211A), key: Key('ma-st-$id'));
  return null;
}

// "Insurance ends 09-01-2027" / "ended" – the server's words; in Marathi by the same parts
String _endsText(Map a) {
  final s = '${a['ends'] ?? ''}', x = RegExp(r'^(\w+) (ends|ended) (\d\d-\d\d-\d{4})$').firstMatch(s);
  return x == null ? s : _t(s, x.group(2) == 'ends' ? '${x.group(1)} ${x.group(3)} ला संपते' : '${x.group(1)} ${x.group(3)} ला संपला');
}

class MyAssetsScreen extends StatefulWidget {
  const MyAssetsScreen({super.key, required this.ask, this.openGive = ''});
  final HrAsk ask;

  /// opened from its notification: this one stands on top
  final String openGive;
  @override
  State<MyAssetsScreen> createState() => _MyAssetsScreenState();
}

class _MyAssetsScreenState extends State<MyAssetsScreen> {
  Map<String, dynamic>? j;
  String err = '';
  Object? busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'myAssets'});
      if (mounted) _put(r);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  void _put(Map<String, dynamic> r) => setState(() {
        j = r;
        err = '';
      });

  List<Map> _list(String k) => (j?[k] as List? ?? const []).whereType<Map>().toList();

  Future<void> _answer(Map a, bool ok) async {
    var note = '';
    if (!ok) {
      final said = await _askText(context, title: _t('Not received?', 'मिळाली नाही?'), body: _t('HR will be informed that ${a['name']} has not reached you.', '${a['name']} तुमच्यापर्यंत पोहोचली नाही असे HR ला कळवले जाईल.'), hint: _t('Remarks (optional)', 'काही सांगायचे असल्यास (optional)'), must: false, yes: _t('Tell HR', 'HR ला कळवा'));
      if (said == null) return;
      note = said;
    }
    if (!mounted) return;
    setState(() => busy = a['give']);
    try {
      final r = await widget.ask({'action': 'myAssetAnswer', 'give': a['give'], 'ok': ok, 'note': note});
      if (!mounted) return;
      _put(r);
      donePop(context, ok ? _t('Received', 'मिळाली') : _t('HR informed', 'HR ला कळवले'), detail: '${a['name']}');
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = null);
  }

  Future<void> _open(Map a) async {
    final r = await Navigator.of(context).push(hrRoute<Map<String, dynamic>>(MyAssetScreen(ask: widget.ask, a: a)));
    if (!mounted) return;
    if (r != null) {
      _put(r);
    } else {
      _load();
    }
  }

  // a thing he has not answered for yet – its details and the question
  Widget _waits(Map a) {
    final on = busy == a['give'], worth = _worth(a);
    return Container(
      key: Key('ma-wait-${a['give']}'),
      margin: const EdgeInsets.only(bottom: DS.s3),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: sk.dark ? const Color(0xFF2A2519) : const Color(0xFFFFFBEF), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFDDAD40), width: 1.2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => _open(a),
          child: Row(children: [
            _sign('${a['type']}', size: 52),
            const SizedBox(width: 12),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text('${a['name']}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: sk.ink)),
              m.Text(_t('Given to you on ${_dmy(a['since'])}', '${_dmy(a['since'])} ला तुम्हाला दिली'), style: TextStyle(fontSize: 13.5, color: sk.muted)),
            ])),
          ]),
        ),
        Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1, color: sk.hair)),
        for (final l in (a['lines'] as List? ?? const []).whereType<Map>().take(6)) _line(_name(l), _value(l), red: l['end'] == true),
        if (worth.isNotEmpty) _line(a['rent'] != null ? _t('Rent', 'भाडे') : _t('Value', 'किंमत'), worth),
        const SizedBox(height: 6),
        Text('Have you received it?', mr: 'तुम्हाला मिळाली का?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(flex: 3, child: hrButton('Yes, received', 'हो, मिळाली', key: Key('ma-yes-${a['give']}'), busy: on, onTap: busy != null ? null : () => _answer(a, true))),
          const SizedBox(width: 10),
          Expanded(
              flex: 2,
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                    key: Key('ma-no-${a['give']}'),
                    style: OutlinedButton.styleFrom(backgroundColor: sk.card, side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: busy != null ? null : () => _answer(a, false),
                    child: Text('No', mr: 'नाही', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _red))),
              )),
        ]),
      ]),
    );
  }

  Widget _row(Map a) {
    final st = _state(a), worth = _worth(a);
    return Padding(
      padding: const EdgeInsets.only(bottom: DS.s3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('ma-row-${a['give']}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => _open(a),
          child: Ink(
            decoration: sk.box(),
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              _sign('${a['type']}'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: double.infinity, // the value stands at the right end
                    child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, runSpacing: 2, children: [
                      m.Text('${a['name']}', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink)),
                      if (worth.isNotEmpty) m.Text(worth, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink)),
                    ]),
                  ),
                  m.Text('${a['short'] ?? ''}'.isNotEmpty ? '${a['short']}' : _t('Since ${_dmy(a['since'])}', '${_dmy(a['since'])} पासून'), style: TextStyle(fontSize: 13.5, color: sk.muted)),
                  if (st != null) Padding(padding: const EdgeInsets.only(top: 7), child: st),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), rows = _list('rows'), before = _list('before');
    final waits = rows.where((a) => '${a['answer'] ?? ''}'.isEmpty && a['told'] == null).toList()..sort((a, b) => '${a['give']}' == widget.openGive ? -1 : '${b['give']}' == widget.openGive ? 1 : 0);
    final top = waits.isEmpty ? null : waits.first, rest = rows.where((a) => !identical(a, top)).toList(), total = (j?['value'] as num?) ?? 0;
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'My assets', mr: 'माझ्या वस्तू', height: 64),
      body: j == null && err.isEmpty
          ? const SkeletonList(tiles: 1, rows: 4)
          : RefreshIndicator(
              onRefresh: _load,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(key: const Key('ma-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, 8, pad, 28), children: [
                    if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('ma-err')),
                    if (j != null && rows.isEmpty) hrCard([Text('No company asset is with you now.', mr: 'सध्या कंपनीची कोणतीही वस्तू तुमच्याकडे नाही.', key: const Key('ma-none'), style: TextStyle(fontSize: 15, height: 1.4, color: sk.ink))]),
                    if (top != null) _waits(top),
                    if (top == null && rows.isNotEmpty) ...[
                      leaveHero(
                        key: const Key('ma-total'),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('With you now', mr: 'तुमच्याकडे सध्या', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EA))),
                            m.Text('${rows.length}', key: const Key('ma-n'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFFF2CC62))),
                          ])),
                          if (total > 0)
                            Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              const Text('Total value', mr: 'एकूण किंमत', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFFC9D3EA))),
                              FittedBox(fit: BoxFit.scaleDown, child: m.Text(rupees(total), key: const Key('ma-value'), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white))),
                            ])),
                        ]),
                      ),
                      const SizedBox(height: DS.s4),
                    ],
                    for (final a in rest) _row(a),
                    if (before.isNotEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                            key: const Key('ma-before'),
                            style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: sk.link),
                            onPressed: () => Navigator.of(context).push(hrRoute<void>(_BeforeScreen(rows: before))),
                            child: m.Text(_t('Returned before: ${before.length} · see history', 'आधी परत दिलेल्या: ${before.length} · इतिहास बघा'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                      ),
                  ]),
                ),
              ),
            ),
    );
  }
}

Widget _line(String name, String v, {bool red = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: m.Text(name, style: TextStyle(fontSize: 14.5, color: sk.muted))),
        const SizedBox(width: 10),
        Expanded(flex: 6, child: m.Text(v, textAlign: TextAlign.end, style: TextStyle(fontSize: 14.5, height: 1.3, fontWeight: FontWeight.w700, color: red ? _red : sk.ink))),
      ]),
    );

/// a question with a box; null – not sent
Future<String?> _askText(BuildContext context, {required String title, required String body, required String hint, required bool must, required String yes, FileHold? files}) async {
  final t = TextEditingController();
  final ok = await popDialog<bool>(
    context: context,
    builder: (_) => HrLook(child: StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: m.Text(title),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text(body, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 14),
          TextField(key: const Key('ma-text'), controller: t, maxLength: 300, minLines: 2, maxLines: 5, onChanged: (_) => set(() {}), decoration: InputDecoration(hintText: hint, border: const OutlineInputBorder())),
          if (files != null) FilesRow(files, button: true),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Cancel', mr: 'नको')),
          ListenableBuilder(listenable: files ?? t, builder: (_, __) => FilledButton(key: const Key('ma-send'), onPressed: must && t.text.trim().length < 3 || files?.busy == true ? null : () => Navigator.pop(c, true), child: m.Text(yes))),
        ],
      ),
    )),
  );
  return ok == true ? t.text.trim() : null;
}

/// ONE THING: its photo, its details, the bill and the papers, "Lost or damaged? Inform HR". Closed with the list as it is now (what he said).
class MyAssetScreen extends StatefulWidget {
  const MyAssetScreen({super.key, required this.ask, required this.a});
  final HrAsk ask;
  final Map a;
  @override
  State<MyAssetScreen> createState() => _MyAssetScreenState();
}

class _MyAssetScreenState extends State<MyAssetScreen> {
  late Map a = widget.a;
  Map<String, dynamic>? now;
  Uint8List? pic;
  bool busy = false;

  List<Map> get _files => (a['files'] as List? ?? const []).whereType<Map>().toList();
  Map? get _photo => _files.where((f) => '${f['k']}' == 'photo' && !'${f['mime'] ?? ''}'.contains('pdf')).firstOrNull;

  @override
  void initState() {
    super.initState();
    if (_photo != null) _picture();
  }

  Future<String> _link(Map f) async => '${(await widget.ask({'action': 'myAssetFile', 'give': a['give'], 'file': f['id']}))['url']}';

  Future<void> _picture() async {
    try {
      final u = await _link(_photo!);
      if (!mounted) return;
      final b = await SessionScope.read(context).api.fileBytes(u);
      if (mounted) setState(() => pic = b);
    } catch (_) {/* its sign stays */}
  }

  void _view(List<Map> l, int at) => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => FileViewer(title: '${a['name']}', start: at, files: [for (final f in l) ViewFile(name: _paper(f), mime: '${f['mime'] ?? ''}', sub: '', link: () => _link(f))])));
  String _paper(Map f) => switch ('${f['k']}') { 'photo' => 'Photo', 'bill' => 'Bill', 'insurance' => _t('Insurance document', 'Insurance चा कागद'), _ => '${f['n']}' };

  Future<void> _tell() async {
    final kind = await showSheet<String>(
      context: context,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => HrLook(child: Builder(builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text('${a['name']}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: sk.ink)),
          const SizedBox(height: 14),
          for (final (k, en, mr, i) in [('lost', 'It is lost', 'हरवली आहे', Icons.search_off_rounded), ('damaged', 'It is damaged', 'बिघडली आहे', Icons.build_circle_outlined)])
            ListTile(key: Key('ma-$k'), contentPadding: EdgeInsets.zero, minTileHeight: 54, leading: Icon(i, color: _red), title: Text(en, mr: mr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)), onTap: () => Navigator.pop(c, k)),
        ]),
      ))),
    );
    if (kind == null || !mounted) return;
    final hold = FileHold(widget.ask, (a, b, c) => SessionScope.read(context).api.hrFile(a, b, c)); // (3.267.0) photos or a PDF of it
    final text = await _askText(context, title: kind == 'lost' ? _t('Report loss to HR', 'हरवली – HR ला कळवा') : _t('Report damage to HR', 'बिघडली – HR ला कळवा'), body: kind == 'lost' ? _t('Write what happened. HR and your reporting manager are informed immediately. If stolen, file a police complaint first and write its number here (Asset Policy).', 'काय झाले ते लिहा. HR आणि तुमच्या reporting manager ला लगेच कळते. चोरी झाली असेल तर आधी police complaint करा आणि तिचा नंबर इथे लिहा (Asset Policy).') : _t('Write what happened. HR and your reporting manager are informed immediately.', 'काय झाले ते लिहा. HR आणि तुमच्या reporting manager ला लगेच कळते.'), hint: _t('When, where, how', 'कधी, कुठे, कसे'), must: true, yes: _t('Tell HR', 'HR ला कळवा'), files: hold);
    if (text == null || !mounted) return;
    setState(() => busy = true);
    try {
      final r = await widget.ask({'action': 'myAssetTellSave', 'give': a['give'], 'kind': kind, 'text': text, if (hold.files.isNotEmpty) 'files': hold.body});
      if (!mounted) return;
      setState(() {
        now = r;
        a = (r['rows'] as List? ?? const []).whereType<Map>().where((x) => x['give'] == a['give']).firstOrNull ?? a;
      });
      donePop(context, _t('HR informed', 'HR ला कळवले'), detail: '${a['name']}');
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), files = _files, papers = files.where((f) => '${f['k']}' != 'photo').toList(), st = _state(a), worth = _worth(a), told = a['told'] as Map?, icon = _look('${a['type']}').$1;
    return PopScope(
      canPop: now == null,
      onPopInvokedWithResult: (did, _) {
        if (!did) Navigator.of(context).pop(now);
      },
      child: Scaffold(
        appBar: hrHead(context, sky: kAskSky, title: '${a['name']}', mr: '${a['name']}', height: 64),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                  key: const Key('ma-tell'),
                  style: OutlinedButton.styleFrom(backgroundColor: sk.card, side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  onPressed: busy ? null : _tell,
                  child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4)) : FittedBox(fit: BoxFit.scaleDown, child: Text('Lost or damaged? Inform HR', mr: 'हरवली किंवा बिघडली? HR ला कळवा', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _red)))),
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(key: const Key('ma-one'), padding: EdgeInsets.fromLTRB(pad, 8, pad, 24), children: [
              GestureDetector(
                key: const Key('ma-photo'),
                onTap: _photo == null ? null : () => _view([_photo!], 0),
                child: Container(
                    height: 168,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(18), border: Border.all(color: sk.line)),
                    child: pic != null ? SizedBox.expand(child: Image.memory(pic!, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, __, ___) => Icon(icon, size: 76, color: sk.faint))) : Icon(icon, size: 76, color: sk.faint)),
              ),
              const SizedBox(height: DS.s3),
              hrCard([
                if (st != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: st),
                for (final l in (a['lines'] as List? ?? const []).whereType<Map>()) _line(_name(l), _value(l), red: l['end'] == true),
                if (worth.isNotEmpty) _line(a['rent'] != null ? _t('Rent', 'भाडे') : _t('Value', 'किंमत'), worth),
                _line(_t('With you since', 'तुमच्याकडे कधीपासून'), _dmy(a['since'])),
                _line('Asset', '${a['code'] ?? ''}'),
              ]),
              if (told != null) ...[const SizedBox(height: DS.s3), hrNote('${told['text'] ?? ''}', key: const Key('ma-told'))],
              if (papers.isNotEmpty) ...[
                const SizedBox(height: DS.s3),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('ma-papers'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _view(papers, 0),
                    child: Ink(
                      decoration: sk.box(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      child: Row(children: [Expanded(child: m.Text(papers.map(_paper).toSet().join(' · '), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink))), Icon(Icons.chevron_right_rounded, color: sk.faint)]),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// what he gave back before
class _BeforeScreen extends StatelessWidget {
  const _BeforeScreen({required this.rows});
  final List<Map> rows;
  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width);
    String how(Map a) => switch ('${a['back_state'] ?? ''}') { 'damaged' => _t('damaged', 'बिघडलेली'), 'lost' => _t('lost', 'हरवली'), _ => _t('in order', 'व्यवस्थित') };
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Returned before', mr: 'आधी परत दिलेल्या', height: 64),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(key: const Key('ma-before-page'), padding: EdgeInsets.fromLTRB(pad, 8, pad, 24), children: [
            for (final a in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: DS.s3),
                child: Container(
                  decoration: sk.box(),
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Opacity(opacity: .7, child: _sign('${a['type']}')),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      m.Text('${a['name']}', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: sk.ink)),
                      if ('${a['short'] ?? ''}'.isNotEmpty) m.Text('${a['short']}', style: TextStyle(fontSize: 13.5, color: sk.muted)),
                      m.Text('${_dmy(a['since'])} – ${_dmy(a['back_on'])}, ${how(a)}', style: TextStyle(fontSize: 13.5, color: sk.muted)),
                    ])),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
