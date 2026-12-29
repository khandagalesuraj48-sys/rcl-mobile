/* (3.258.0 – his words of 26-12-2026: "small mobiles jyanch aahet te app madhe mark krta yawet"; "small mobile attendance reporting person, site hr and head office hr ya 3 madhle koni pn bharu shakel but he
 * pn work flow sarke setting asel"; his picture 3, final) SMALL MOBILE – THE PEOPLE WITHOUT THE APP. Menu › Small mobile, only for who may fill it (rcl-hr `myQuick` small: the person they report to, the site's
 * HR, the Head Office HR – a setting on the web):
 *   SmallMobileScreen – the day: Present / Absent / Not filled, P or A in one press, his name pressed = the times and the work place, "All the rest present", Save. The server checks each person again.
 *   SmallPeopleScreen – (the HR office) who has no app: "No punch in 14 days", ticks, "Mark n as small mobile"; "Marked" pressed = he has the app now.
 * rcl-hr lib/act_smallmob.js: smallDay · smallDaySave · smallPeople · smallMarkSave. */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart' show popDialog;
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk, hm12, pickHm;
import 'leave.dart' show roadFace;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(String d) => d.length >= 10 ? '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}' : d;
Color get _green => sk.dark ? const Color(0xFF7B95DC) : const Color(0xFF13224C);
Color get _red => sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E);
Color get _amber => sk.dark ? const Color(0xFFF3D98F) : const Color(0xFF704A00);

class SmallMobileScreen extends StatefulWidget {
  const SmallMobileScreen({super.key, required this.ask, this.canMark = false});
  final HrAsk ask;

  /// the HR office: he also chooses who has no app
  final bool canMark;
  @override
  State<SmallMobileScreen> createState() => _SmallMobileScreenState();
}

class _SmallMobileScreenState extends State<SmallMobileScreen> {
  Map<String, dynamic>? j;
  String err = '', day = '';
  bool saving = false;

  /// what he chose and has not saved yet: id → { mark, in_time, out_time, place }
  final Map<String, Map<String, dynamic>> w = {};
  final Map<String, String> why = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'smallDay', if (day.isNotEmpty) 'day': day});
      if (mounted) _put(r);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  void _put(Map<String, dynamic> r) => setState(() {
        j = r;
        day = '${r['day'] ?? day}';
        err = '';
        w.clear();
        why.clear();
        for (final f in (r['failed'] as List? ?? const []).whereType<Map>()) {
          why['${f['id']}'] = '${f['why']}';
        }
      });

  List<Map> get people => (j?['people'] as List? ?? const []).whereType<Map>().toList();
  List<String> _places(Map p) => ((j?['places'] as Map?)?['${p['site']}'] as List? ?? const []).map((x) => '$x').toList();
  bool get isToday => day == '${j?['today'] ?? ''}';

  /// P · A · '' (not filled) · self · off · holiday · leave · order – with what he chose just now
  String _state(Map p) => w['${p['id']}'] != null ? '${w['${p['id']}']!['mark']}' : p['no_out'] == true && !isToday ? '' : '${p['state'] ?? ''}';
  bool _can(Map p) => p['state'] != 'self' && p['state'] != 'order';

  Map<String, dynamic> _present(Map p) {
    final sh = p['shift'] as Map?, had = p['state'] == 'P', pl = _places(p);
    return {'mark': 'P', 'in_time': had ? '${p['in']}' : '${sh?['in'] ?? ''}', 'out_time': had && '${p['out'] ?? ''}'.isNotEmpty ? '${p['out']}' : '${sh?['out'] ?? ''}', 'place': '${p['place'] ?? ''}'.isNotEmpty ? '${p['place']}' : pl.length == 1 ? pl.first : ''};
  }

  void _press(Map p, String mark) {
    final id = '${p['id']}';
    if (mark == 'P' && p['shift'] == null && w[id] == null && p['state'] != 'P') {
      _one(p); // no shift: the times are asked
      return;
    }
    setState(() {
      why.remove(id);
      if (w[id]?['mark'] == mark) {
        w.remove(id);
      } else {
        w[id] = mark == 'A' ? {'mark': 'A'} : _present(p);
      }
    });
  }

  void _rest() => setState(() {
        for (final p in people) {
          if ('${p['state'] ?? ''}'.isEmpty && w['${p['id']}'] == null && p['shift'] != null) w['${p['id']}'] = _present(p);
        }
      });

  /// [only]: one person from his sheet – what is chosen for the others stays as it is, not saved yet
  Future<void> _save([String only = '']) async {
    final rest = <String, Map<String, dynamic>>{if (only.isNotEmpty) for (final e in w.entries) if (e.key != only) e.key: e.value};
    setState(() => saving = true);
    try {
      final r = await widget.ask({
        'action': 'smallDaySave',
        'day': day,
        'rows': [for (final e in w.entries) if (only.isEmpty || e.key == only) {'id': e.key, ...e.value}]
      });
      if (!mounted) return;
      _put(r);
      if (rest.isNotEmpty) setState(() => w.addAll(rest));
      final n = (r['saved'] as num?)?.toInt() ?? 0, bad = (r['failed'] as List? ?? const []).length;
      if (n > 0 || bad == 0) donePop(context, _t('Saved', 'Save झाले'), detail: bad > 0 ? _t('$n saved, $bad not – see under the name.', '$n saved, $bad नाही – नावाखाली कारण पहा.') : _t('$n filled', '$n जणांची हजेरी भरली'));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => saving = false);
  }

  Future<void> _pickDay() async {
    if (j == null) return;
    final today = DateTime.parse('${j!['today']}'), from = DateTime.parse('${j!['from']}');
    final d = await showDatePicker(context: context, initialDate: DateTime.parse(day), firstDate: from, lastDate: today);
    if (d == null || !mounted) return;
    setState(() {
      day = d.toIso8601String().substring(0, 10);
      j = null;
    });
    await _load();
  }

  Future<void> _choose() async {
    await Navigator.of(context).push(hrRoute<void>(SmallPeopleScreen(ask: widget.ask)));
    if (mounted) await _load();
  }

  /// one person: IN, OUT ("Later"), the work place, present or absent
  Future<void> _one(Map p) async {
    if (!_can(p)) return;
    final at = Map<String, dynamic>.from(w['${p['id']}']?['mark'] == 'P' ? w['${p['id']}']! : _present(p)), pl = _places(p);
    if (at['in_time'] == '') at['in_time'] = '08:00';
    final r = await showSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => HrLook(
        child: StatefulBuilder(builder: (c, set) {
          Widget time(String key, String en, String k, {bool later = false}) => Expanded(
                child: hrField(
                    en,
                    en,
                    InkWell(
                      key: Key(key),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final v = await pickHm(c, title: en, now: '${at[k] ?? ''}', start: k == 'in_time' ? '08:00' : '18:00');
                        if (v != null && (later || v.isNotEmpty)) set(() => at[k] = v);
                      },
                      child: InputDecorator(
                          decoration: hrInput(suffix: Icon(Icons.schedule_rounded, color: sk.muted)),
                          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text('${at[k] ?? ''}'.isEmpty ? _t('Later', 'नंतर') : hm12('${at[k]}'), maxLines: 1, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: '${at[k] ?? ''}'.isEmpty ? sk.faint : sk.ink)))),
                    )),
              );
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 16 + MediaQuery.viewInsetsOf(c).bottom),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  roadFace('${p['name']}', size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      m.Text('${p['name']}', maxLines: 2, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: sk.ink)),
                      m.Text(['${p['designation'] ?? ''}', _dmy(day)].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(fontSize: 13.5, color: sk.muted)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 16),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [time('sm-in', 'IN', 'in_time'), const SizedBox(width: 12), time('sm-out', 'OUT', 'out_time', later: true)]),
                if ('${at['out_time'] ?? ''}'.isEmpty) ...[const SizedBox(height: 10), hrNote(_t('OUT must be given later – without it the day does not count.', 'OUT नंतर द्यायलाच हवा – त्याशिवाय दिवस धरला जात नाही.'), key: const Key('sm-later'))],
                if (pl.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  hrField(
                    'Work place',
                    'कामाची जागा',
                    DropdownButtonFormField<String>(
                      key: const Key('sm-place'),
                      initialValue: pl.contains(at['place']) ? '${at['place']}' : null,
                      isExpanded: true,
                      dropdownColor: sk.card,
                      hint: m.Text(_t('Choose', 'निवडा'), style: TextStyle(color: sk.faint)),
                      style: DefaultTextStyle.of(c).style.merge(TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: sk.ink)),
                      decoration: hrInput(),
                      items: [for (final x in pl) DropdownMenuItem(value: x, child: m.Text(x, maxLines: 1, overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => at['place'] = v ?? '',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text('Filled by you. It is shown in the muster as "by hand".', mr: 'तुम्ही भरले असे दिसेल. Muster मध्ये "by hand" असे येते.', style: TextStyle(fontSize: 13.5, height: 1.35, color: sk.muted)),
                const SizedBox(height: 16),
                hrButton('Save as present', 'हजर म्हणून save करा', key: const Key('sm-present'), onTap: () => Navigator.pop(c, at)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    key: const Key('sm-absent'),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: () => Navigator.pop(c, <String, dynamic>{'mark': 'A'}),
                    child: Text('Absent', mr: 'गैरहजर', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _red)),
                  ),
                ),
              ]),
            ),
          );
        }),
      ),
    );
    if (r != null && mounted) {
      setState(() {
        why.remove('${p['id']}');
        w['${p['id']}'] = r;
      });
      await _save('${p['id']}');
    }
  }

  /// what stands under his name
  String _line(Map p) {
    final c = w['${p['id']}'], sh = p['shift'] as Map?;
    if (c != null) {
      if (c['mark'] == 'A') return _t('Absent', 'गैरहजर');
      final o = '${c['out_time'] ?? ''}';
      return '${hm12('${c['in_time']}')} – ${o.isEmpty ? _t('OUT later', 'OUT नंतर') : hm12(o)}${'${c['place'] ?? ''}'.isEmpty ? '' : ' · ${c['place']}'}';
    }
    final i = hm12('${p['in'] ?? ''}'), o = hm12('${p['out'] ?? ''}'), pl = '${p['place'] ?? ''}'.isEmpty ? '' : ' · ${p['place']}';
    return switch ('${p['state'] ?? ''}') {
      'P' when o.isEmpty => isToday ? '$i – ${_t('OUT later', 'OUT नंतर')}$pl' : '$i – ${_t('OUT not given', 'OUT दिला नाही')}',
      'P' => '$i – $o$pl',
      'A' => _t('Absent', 'गैरहजर'),
      'self' => _t('Marked by himself', 'स्वतः लावली आहे') + (i.isEmpty ? '' : ' · $i'),
      'order' => _t('Absent by order', 'आदेशाने गैरहजर'),
      'off' => _t('Weekly off', 'साप्ताहिक सुट्टी'),
      'holiday' => _t('Holiday', 'सुट्टी'),
      'leave' => _t('On leave', 'रजेवर'),
      _ => sh == null ? _t('Not filled · no shift', 'भरले नाही · shift नाही') : _t('Not filled', 'भरले नाही'),
    };
  }

  Widget _toggle(Map p) {
    final st = _state(p);
    Widget b(String k, Color on, bool left) => Semantics(
          button: true,
          selected: st == k,
          label: '${p['name']} ${k == 'P' ? _t('Present', 'हजर') : _t('Absent', 'गैरहजर')}',
          excludeSemantics: true,
          child: InkWell(
            key: Key('sm-$k-${p['code']}'),
            borderRadius: BorderRadius.horizontal(left: Radius.circular(left ? 13 : 0), right: Radius.circular(left ? 0 : 13)),
            onTap: saving ? null : () => _press(p, k),
            child: Container(
              width: 46,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: st == k ? on : null, borderRadius: BorderRadius.horizontal(left: Radius.circular(left ? 12 : 0), right: Radius.circular(left ? 0 : 12))),
              child: m.Text(k, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: st == k ? Colors.white : sk.muted)),
            ),
          ),
        );
    return Container(
        decoration: BoxDecoration(border: Border.all(color: sk.line, width: 1.3), borderRadius: BorderRadius.circular(14)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [b('P', const Color(0xFF182A5E), true), Container(width: 1, height: 44, color: sk.line), b('A', const Color(0xFFC22A1B), false)]));
  }

  Widget _row(Map p, bool last) => InkWell(
        key: Key('sm-row-${p['code']}'),
        onTap: saving ? null : () => _one(p),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
          child: Row(children: [
            roadFace('${p['name']}', size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                m.Text('${p['name']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
                m.Text(_line(p), key: Key('sm-line-${p['code']}'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.3, color: sk.muted)),
                if (w['${p['id']}'] == null && '${p['by'] ?? ''}'.isNotEmpty) m.Text(_t('Filled by ${p['by']}', '${p['by']} यांनी भरले'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: sk.faint)),
                if (why['${p['id']}'] != null) m.Text(why['${p['id']}']!, key: Key('sm-why-${p['code']}'), style: TextStyle(fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w600, color: _red)),
              ]),
            ),
            const SizedBox(width: 8),
            if (_can(p)) _toggle(p),
          ]),
        ),
      );

  Widget _figure(String key, int n, String en, String mr, Color c) => Expanded(
        child: Column(children: [
          m.Text('$n', key: Key(key), style: TextStyle(fontFamily: 'Montserrat', fontSize: 23, fontWeight: FontWeight.w800, color: c)),
          FittedBox(fit: BoxFit.scaleDown, child: Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 13.5, color: sk.muted))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width, pad = DS.page(width), l = people, sites = {for (final p in l) '${p['site']}'}.toList();
    var pN = 0, aN = 0, no = 0;
    for (final p in l) {
      final s = _state(p);
      if (s == 'P' || s == 'self') pN++;
      if (s == 'A' || s == 'order') aN++;
      if (s.isEmpty) no++;
    }
    final rest = l.any((p) => '${p['state'] ?? ''}'.isEmpty && w['${p['id']}'] == null && p['shift'] != null);
    return PopScope(
      canPop: w.isEmpty,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final go = await popDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(title: Text('Leave without saving?', mr: 'Save न करता जायचे?'), content: m.Text(_t('${w.length} not saved yet.', '${w.length} अजून save केले नाहीत.')), actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Stay', mr: 'थांबा')),
                  FilledButton(key: const Key('sm-leave'), onPressed: () => Navigator.pop(c, true), child: Text('Leave', mr: 'जा')),
                ]));
        if (go == true && context.mounted) {
          setState(w.clear);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.of(context).maybePop();
          });
        }
      },
      child: Scaffold(
        appBar: hrHead(context,
            sky: kAskSky,
            title: isToday || j == null ? "Today's attendance" : 'Attendance ${_dmy(day)}',
            mr: isToday || j == null ? 'आजची हजेरी' : 'हजेरी ${_dmy(day)}',
            height: 64,
            pill: widget.canMark ? hrIconBox(Icons.person_add_alt_1_outlined, key: const Key('sm-choose'), tooltip: _t('Who has no app', 'कोणाकडे app नाही'), onTap: _choose) : null),
        bottomNavigationBar: l.isEmpty
            ? null
            : SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(pad, 8, pad, 12), child: Opacity(opacity: w.isEmpty ? .55 : 1, child: hrButton(w.isEmpty ? 'Save' : 'Save (${w.length})', w.isEmpty ? 'Save करा' : 'Save करा (${w.length})', key: const Key('sm-save'), busy: saving, onTap: w.isEmpty ? null : _save)))),
        body: j == null && err.isEmpty
            ? const SkeletonList(tiles: 0, rows: 6)
            : RefreshIndicator(
                onRefresh: () async {
                  if (w.isEmpty) await _load(); // (what he chose is not thrown away)
                },
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ListView(key: const Key('sm-page'), physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.fromLTRB(pad, 8, pad, 24), children: [
                      if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('sm-err')),
                      if (j != null) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                              key: const Key('sm-day'),
                              style: TextButton.styleFrom(foregroundColor: sk.link, minimumSize: const Size(44, 44)),
                              onPressed: _pickDay,
                              icon: const Icon(Icons.calendar_month_rounded, size: 18),
                              label: m.Text('${_dmy(day)} · ${_t('another day', 'दुसरा दिवस')}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                        ),
                        if (l.isEmpty)
                          hrCard([
                            Text(widget.canMark ? 'Nobody is marked as "small mobile" yet.' : 'Nobody for you to fill on this day.', mr: widget.canMark ? 'अजून कोणालाही "small mobile" अशी खूण केलेली नाही.' : 'या दिवशी तुम्हाला भरायचे कोणी नाही.', key: const Key('sm-none'), style: TextStyle(fontSize: 15, height: 1.4, color: sk.ink)),
                            if (widget.canMark) ...[const SizedBox(height: 14), hrButton('Choose the people', 'लोक निवडा', key: const Key('sm-choose-first'), onTap: _choose), const SizedBox(height: 4)],
                          ])
                        else ...[
                          Container(padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), decoration: sk.box(), child: Row(children: [_figure('sm-n-p', pN, 'Present', 'हजर', _green), _figure('sm-n-a', aN, 'Absent', 'गैरहजर', _red), _figure('sm-n-0', no, 'Not filled', 'भरले नाही', _amber)])),
                          const SizedBox(height: 14),
                          for (final s in sites) ...[
                            if (sites.length > 1) Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 6), child: m.Text(s, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.muted))),
                            hrCard([
                              for (final (i, p) in l.where((x) => '${x['site']}' == s).indexed) _row(p, i == l.where((x) => '${x['site']}' == s).length - 1),
                            ], padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
                            const SizedBox(height: 14),
                          ],
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton(
                                key: const Key('sm-rest'),
                                style: OutlinedButton.styleFrom(backgroundColor: sk.card, side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                                onPressed: rest && !saving ? _rest : null,
                                child: Text('All the rest present', mr: 'बाकी सर्व हजर', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: rest ? sk.ink : sk.faint))),
                          ),
                        ],
                      ],
                    ]),
                  ),
                ),
              ),
      ),
    );
  }
}

/// WHO HAS NO APP (the HR office): one or many ticked and marked at once.
class SmallPeopleScreen extends StatefulWidget {
  const SmallPeopleScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<SmallPeopleScreen> createState() => _SmallPeopleScreenState();
}

class _SmallPeopleScreenState extends State<SmallPeopleScreen> {
  Map<String, dynamic>? j;
  String err = '';
  bool all = false, busy = false;
  final Set<String> tick = {};
  final q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await widget.ask({'action': 'smallPeople'});
      if (mounted) {
        setState(() {
          j = r;
          err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  Future<void> _mark(List<String> ids, bool on, String title, String body) async {
    final why = TextEditingController(text: on ? _t('Keypad phone', 'साधा फोन') : '');
    final ok = await popDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: m.Text(title),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          m.Text(body, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 14),
          TextField(key: const Key('sp-why'), controller: why, maxLength: 200, decoration: InputDecoration(labelText: _t('Reason', 'कारण'), border: const OutlineInputBorder())),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Cancel', mr: 'नको')),
          FilledButton(key: const Key('sp-yes'), onPressed: () => Navigator.pop(c, true), child: Text('Yes', mr: 'हो')),
        ],
      ),
    );
    final reason = why.text;
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    try {
      final r = await widget.ask({'action': 'smallMarkSave', 'ids': ids, 'on': on, 'reason': reason});
      if (!mounted) return;
      setState(() {
        j = r;
        tick.clear();
      });
      donePop(context, on ? _t('Marked', 'खूण केली') : _t('Taken away', 'खूण काढली'), detail: on ? _t('${r['done']} – small mobile, no app', '${r['done']} जण – small mobile') : _t('He marks IN / OUT in the app now.', 'आता तो app मध्ये IN / OUT लावेल.'));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width, pad = DS.page(width), l = (j?['people'] as List? ?? const []).whereType<Map>().toList(), days = j?['days'] ?? 14, f = q.text.trim().toLowerCase();
    bool quiet(Map p) => p['small'] == null && '${p['last'] ?? ''}'.isEmpty;
    final n = l.where(quiet).length, may = j?['may'] == true;
    final show = l.where((p) => (all || f.isNotEmpty || quiet(p) || p['small'] != null) && (f.isEmpty || '${p['name']} ${p['code']}'.toLowerCase().contains(f))).toList();
    Widget chip(String key, String text, bool on, VoidCallback go) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: InkWell(
            key: Key(key),
            borderRadius: BorderRadius.circular(22),
            onTap: go,
            child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: on ? (sk.dark ? sk.accent : const Color(0xFF0F1F3D)) : sk.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: on ? Colors.transparent : sk.line)),
                child: Center(widthFactor: 1, heightFactor: 1, child: m.Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? (sk.dark ? sk.onAccent : Colors.white) : sk.ink)))),
          ),
        );
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: 'Small mobile', mr: 'Small mobile', height: 64),
      bottomNavigationBar: !may || l.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
                child: SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('sp-mark'),
                    style: FilledButton.styleFrom(backgroundColor: sk.dark ? sk.accent : const Color(0xFF0F1F3D), foregroundColor: sk.dark ? sk.onAccent : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: busy || tick.isEmpty
                        ? null
                        : () => _mark(tick.toList(), true, _t('Small mobile – no app for these ${tick.length}?', 'या ${tick.length} जणांकडे app नाही?'),
                            _t('They are not asked to mark IN / OUT in the app and are not in "Not signed in". Their attendance is filled by hand.', 'त्यांना app मध्ये IN / OUT लावायला सांगितले जाणार नाही आणि ते "Not signed in" मध्ये दिसणार नाहीत. त्यांची हजेरी हाताने भरायची.')),
                    child: busy ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)) : m.Text(tick.isEmpty ? _t('Tick the people', 'लोकांवर खूण करा') : _t('Mark ${tick.length} as small mobile', '${tick.length} जणांना small mobile करा'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
      body: j == null && err.isEmpty
          ? const SkeletonList(tiles: 0, rows: 6)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(key: const Key('sp-page'), padding: EdgeInsets.fromLTRB(pad, 8, pad, 24), children: [
                  if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
                  if (j != null) ...[
                    TextField(key: const Key('sp-q'), controller: q, onChanged: (_) => setState(() {}), style: TextStyle(fontSize: 16, color: sk.ink), decoration: hrInput(hint: _t('Search name or code', 'नाव किंवा code शोधा'), suffix: Icon(Icons.search_rounded, color: sk.muted))),
                    const SizedBox(height: 12),
                    Wrap(runSpacing: 8, children: [chip('sp-quiet', _t('No punch in $days days', '$days दिवसांत punch नाही') + ' $n', !all, () => setState(() => all = false)), chip('sp-all', _t('All', 'सर्व') + ' ${l.length}', all, () => setState(() => all = true))]),
                    const SizedBox(height: 12),
                    if (show.isEmpty)
                      hrCard([Text('Nobody here.', mr: 'इथे कोणी नाही.', style: TextStyle(fontSize: 15, color: sk.muted))])
                    else
                      hrCard([for (final (i, p) in show.indexed) _row(p, i == show.length - 1, may)], padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
                  ],
                ]),
              ),
            ),
    );
  }

  Widget _row(Map p, bool last, bool may) {
    final id = '${p['id']}', small = p['small'] != null, on = tick.contains(id);
    return InkWell(
      key: Key('sp-row-${p['code']}'),
      onTap: !may || busy
          ? null
          : small
              ? () => _mark([id], false, _t('${p['name']} has the app now?', '${p['name']} कडे आता app आहे?'), _t('From today he marks IN / OUT in the app himself, as everybody.', 'आजपासून तो सर्वांसारखी app मध्ये IN / OUT लावेल.'))
              : () => setState(() => on ? tick.remove(id) : tick.add(id)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(children: [
          roadFace('${p['name']}', size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text('${p['name']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
              m.Text(['${p['designation'] ?? ''}', '${p['code'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: sk.muted)),
            ]),
          ),
          const SizedBox(width: 8),
          if (small)
            Container(
                key: Key('sp-is-${p['code']}'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: sk.dark ? const Color(0x33DDAD40) : const Color(0xFFFFEFC7), borderRadius: BorderRadius.circular(12)),
                child: Text('Marked', mr: 'खूण केली', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _amber)))
          else if (may)
            Semantics(
              checked: on,
              child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: on ? (sk.dark ? sk.accent : const Color(0xFF0F1F3D)) : null, borderRadius: BorderRadius.circular(8), border: Border.all(color: on ? Colors.transparent : sk.faint, width: 1.6)),
                  child: on ? Icon(Icons.check_rounded, size: 20, color: sk.dark ? sk.onAccent : Colors.white) : null),
            ),
        ]),
      ),
    );
  }
}
