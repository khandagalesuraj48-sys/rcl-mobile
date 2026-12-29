/* (3.226.0 – his words of 16-12-2026: "my team madhe 10 lok aahet ata mala watle suraj mazya team madeh nko aahe tr mi direct without approval
 * change reporting person krta yaw compy madehe all list asel search krel example mahesh ale drop down select kel ani mi tyacha reporting person
 * change kela tr lagech my team madhun kami hoil jyana mi asign kel tyala te name add hoil tyaal notification plus tya employee la notification";
 * his pictures Team_1 / Team_2 approved: "yess he asach haway") MY TEAM → ⋮ → CHANGE REPORTING PERSON:
 *   – the company's list (every site), searched as he types; who reports to that person is shown and cannot be chosen (no circle);
 *   – "From: Today – no approval needed"; Change → asked once, saying what happens → saved: he leaves My Team at once, the new person and he are
 *     told by the server.
 * rcl-hr `teamBossPick` { id, q } / `teamBossSet` { id, manager } – only the person he reports to now (the server checks it). */
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/motion.dart' show popDialog;
import '../ui/t.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'leave.dart' show roadFace;

String _t(String en, String mr) => Lang.i.pair(en, mr);

String _dmy(String d) => d.length >= 10 ? '${d.substring(8, 10)}-${d.substring(5, 7)}-${d.substring(0, 4)}' : d;

/// The sheet; returns the server's answer ({ emp, manager, from }) when it was changed, null when closed.
Future<Map?> changeReportingPerson(BuildContext context, {required HrAsk ask, required Map person}) => showSheet<Map>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => _BossPick(ask: ask, person: person),
    );

class _BossPick extends StatefulWidget {
  const _BossPick({required this.ask, required this.person});
  final HrAsk ask;
  final Map person;
  @override
  State<_BossPick> createState() => _BossPickState();
}

class _BossPickState extends State<_BossPick> {
  final q = TextEditingController();
  List<Map> rows = const [];
  Map now = const {}; // (3.266.0) whom he reports to now – you, or a manager under you (rcl-hr teamBossPick `now`; a server of before: you)
  Map? chosen;
  bool loading = true, busy = false;
  String err = '';
  Timer? wait;
  int seq = 0;

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void dispose() {
    wait?.cancel();
    q.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final my = ++seq;
    try {
      final r = await widget.ask({'action': 'teamBossPick', 'id': widget.person['id'], 'q': q.text.trim()});
      if (!mounted || my != seq) return;
      setState(() {
        rows = (r['rows'] as List? ?? const []).whereType<Map>().toList();
        if (r['now'] is Map) now = r['now'] as Map;
        loading = false;
        err = '';
        if (chosen != null && !rows.any((x) => x['id'] == chosen!['id'])) chosen = null;
      });
    } catch (e) {
      if (mounted && my == seq) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  bool get _mine => now.isEmpty || now['me'] == true;
  String get _nowName => _mine ? _t('You', 'तुम्ही') : '${now['name'] ?? ''}';
  String get _name => '${widget.person['name'] ?? ''}';
  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  Future<void> _change() async {
    final c = chosen;
    if (c == null) {
      setState(() => err = _t('Choose the new reporting person from the list.', 'यादीतून नवीन reporting person निवडा.'));
      return;
    }
    final me = c['me'] == true, to = me ? _t('you', 'तुम्ही') : '${c['name'] ?? ''}', first = _name.split(' ').first;
    final yes = await popDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            key: const Key('tb-sure'),
            backgroundColor: sk.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: m.Text(_t('Change $_name\'s reporting person?', '$_name चा reporting person बदलायचा?'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 18, fontWeight: FontWeight.w800, color: sk.ink)),
            scrollable: true,
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              m.Text.rich(TextSpan(style: TextStyle(fontSize: 14.5, height: 1.45, color: sk.ink), children: [
                TextSpan(text: _t('Now: ', 'आता: '), style: const TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: _nowName),
                WidgetSpan(alignment: PlaceholderAlignment.middle, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, size: 16, color: sk.ink))),
                TextSpan(text: _t('New: ', 'नवीन: '), style: const TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: to),
              ])),
              const SizedBox(height: 6),
              m.Text.rich(TextSpan(style: TextStyle(fontSize: 14.5, height: 1.45, color: sk.ink), children: [
                TextSpan(text: _t('From: ', 'कधीपासून: '), style: const TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: _t('today, ${_dmy(_today)}', 'आज, ${_dmy(_today)}')),
              ])),
              const SizedBox(height: 10),
              for (final (en, mr) in [
                if (_mine) ('$first does not report to you any more.', '$first आता तुम्हाला report करणार नाही.') else ('$first leaves $_nowName\'s team at once.', '$first लगेच $_nowName च्या टीममधून जाईल.'),
                if (me) ('$first reports to you directly at once.', '$first लगेच थेट तुम्हाला report करेल.') else ('He is in $to\'s My Team at once.', 'तो $to च्या My Team मध्ये लगेच दिसेल.'),
                if (me) ('His new leave and "set a day right" requests come to you.', 'त्याच्या नवीन leave आणि "set a day right" विनंत्या तुमच्याकडे येतील.') else ('His new leave and "set a day right" requests go to $to.', 'त्याच्या नवीन leave आणि "set a day right" विनंत्या $to कडे जातील.'),
                if (me) ('$first is told (app notification).', '$first ला कळवले जाईल (app notification).') else ('$to and $first are both told (app notification).', '$to आणि $first दोघांना कळवले जाईल (app notification).'),
                ('No approval is needed.', 'Approval लागत नाही.'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    m.Text('•  ', style: TextStyle(fontSize: 14, color: sk.ink)),
                    Expanded(child: m.Text(_t(en, mr), style: TextStyle(fontSize: 14, height: 1.4, color: sk.ink))),
                  ]),
                ),
            ]),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              Row(children: [
                Expanded(child: _ghost('tb-sure-no', 'Cancel', 'रद्द', () => Navigator.pop(d, false))),
                const SizedBox(width: 12),
                Expanded(child: hrButton('Change', 'बदला', key: const Key('tb-sure-yes'), onTap: () => Navigator.pop(d, true))),
              ]),
            ],
          ),
        ) ??
        false;
    if (!yes || !mounted) return;
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await widget.ask({'action': 'teamBossSet', 'id': widget.person['id'], 'manager': c['id']});
      if (mounted) Navigator.of(context).pop(r);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Widget _ghost(String key, String en, String mr, VoidCallback? onTap) => SizedBox(
        height: 52,
        child: OutlinedButton(
          key: Key(key),
          style: OutlinedButton.styleFrom(side: BorderSide(color: sk.line), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          onPressed: onTap,
          child: Text(en, mr: mr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: sk.ink)),
        ),
      );

  Widget _row(Map p) {
    final no = '${p['no'] ?? ''}', on = chosen != null && chosen!['id'] == p['id'];
    final line = ['${p['designation'] ?? ''}', '${p['code'] ?? ''}', '${p['site_name'] ?? p['site'] ?? ''}'].where((x) => x.isNotEmpty).join(' · ');
    return Opacity(
      opacity: no.isEmpty ? 1 : .55,
      child: InkWell(
        key: Key('tb-p-${p['code']}'),
        borderRadius: BorderRadius.circular(14),
        onTap: no.isNotEmpty || busy ? null : () => setState(() => chosen = p),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(color: on ? sk.link.withValues(alpha: .14) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            roadFace('${p['name'] ?? ''}', size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                m.Text('${p['name'] ?? ''}${p['me'] == true ? _t(' (you)', ' (तुम्ही)') : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink)),
                m.Text(no.isNotEmpty ? no : line, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: no.isNotEmpty ? C.red : sk.muted)),
              ]),
            ),
            if (no.isEmpty)
              Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, key: Key('tb-radio-${p['code']}'), size: 24, color: on ? sk.link : sk.blankInk),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person, line = ['${p['designation'] ?? ''}', '${p['code'] ?? ''}'].where((x) => x.isNotEmpty).join(' · ');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
        child: Column(key: const Key('tb-sheet'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0), // (the sheet's own handle is above it)
            child: Text('Change reporting person', mr: 'Reporting person बदला', style: TextStyle(fontFamily: 'Montserrat', fontSize: 19, fontWeight: FontWeight.w800, color: sk.ink)),
          ),
          Container(
            key: const Key('tb-who'),
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              roadFace(_name, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  m.Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: sk.ink)),
                  if (line.isNotEmpty) m.Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted)),
                  m.Text(_t('Reports to now: $_nowName', 'आता reporting: $_nowName'), key: const Key('tb-now'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sk.ink)),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Text('New reporting person – search every site of the company', mr: 'नवीन reporting person – कंपनीच्या सगळ्या site मधून शोधा',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: sk.muted)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('tb-q'),
              controller: q,
              enabled: !busy,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 16, color: sk.ink),
              decoration: InputDecoration(
                hintText: _t('Name, code, designation or site', 'नाव, code, पद किंवा site'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: q.text.isEmpty
                    ? null
                    : IconButton(
                        key: const Key('tb-q-x'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          q.clear();
                          setState(() {});
                          _find();
                        }),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: sk.link, width: 1.6)),
              ),
              onChanged: (_) {
                setState(() {});
                wait?.cancel();
                wait = Timer(const Duration(milliseconds: 300), _find);
              },
            ),
          ),
          const SizedBox(height: 6),
          Flexible(
            child: loading
                ? const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                : rows.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: m.Text(q.text.trim().isEmpty ? _t('Type a name to search.', 'शोधण्यासाठी नाव टाईप करा.') : _t('Nobody of the company is called "${q.text.trim()}".', '"${q.text.trim()}" नावाचं कोणी कंपनीत नाही.'),
                            key: const Key('tb-none'), textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, color: sk.faint)),
                      )
                    : ListView(key: const Key('tb-list'), shrinkWrap: true, padding: const EdgeInsets.symmetric(horizontal: 8), children: [for (final r in rows) _row(r)]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              key: const Key('tb-from'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(border: Border.all(color: sk.line), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('From', mr: 'कधीपासून', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sk.muted)),
                    FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: m.Text(_t('Today · ${_dmy(_today)}', 'आज · ${_dmy(_today)}'), maxLines: 1, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink))),
                  ]),
                ),
                const SizedBox(width: 8),
                Text('no approval needed', mr: 'approval लागत नाही', style: TextStyle(fontSize: 12, color: sk.muted)),
              ]),
            ),
          ),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: InfoLine(err, bad: true, help: false, key: const Key('tb-err'))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Row(children: [
              Expanded(child: _ghost('tb-cancel', 'Cancel', 'रद्द', busy ? null : () => Navigator.of(context).pop())),
              const SizedBox(width: 12),
              Expanded(child: hrButton('Change', 'बदला', key: const Key('tb-change'), busy: busy, onTap: chosen == null ? null : _change)),
            ]),
          ),
        ]),
      ),
    );
  }
}
