/* LION'S LOOK AT HIS TEAM (3.265.0, 28-12-2026 – his approved picture 4; rcl-hr lib/act_insight.js `teamInsight`): always on time · often late · many days off · many half days, from the month's kept count – no rule and no number is in the app.
 * A person pressed: the message to him; on time: "Well done". Opened from My team (his own people; the HR office's sites with their scope). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../core/net.dart' show w3;
import '../ui/design.dart' show SkeletonList;
import '../ui/done_pop.dart';
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'hr_me.dart' show hrFace;
import 'messages.dart' show openChat;

String _s(Object? v) => '${v ?? ''}';
int _i(Object? v) => v is num ? v.round() : 0;

class TeamInsightScreen extends StatefulWidget {
  const TeamInsightScreen({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<TeamInsightScreen> createState() => _TeamInsightScreenState();
}

class _TeamInsightScreenState extends State<TeamInsightScreen> {
  Map? j;
  String err = '', month = '', part = 'late';
  int span = 1, _no = 0;
  bool _first = true;
  final _praised = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final no = ++_no;
    try {
      final r = await widget.ask({'action': 'teamInsight', if (month.isNotEmpty) 'month': month, 'span': span});
      if (!mounted || no != _no) return;
      setState(() {
        j = r;
        err = '';
        if (_first) {
          _first = false;
          final n = r['n'] as Map? ?? const {};
          part = ['late', 'off', 'half', 'ontime'].firstWhere((k) => _i(n[k]) > 0, orElse: () => 'ontime');
        }
      });
    } catch (e) {
      if (mounted && no == _no) setState(() => err = errText(e));
    }
  }

  void _pick(String mo, int sp) {
    setState(() {
      month = mo;
      span = sp;
      j = null;
    });
    _load();
  }

  static (IconData, String, String, String) look(String k) => switch (k) {
        'ontime' => (Icons.workspace_premium_rounded, w3('Always on time', 'नेहमी वेळेवर', 'हमेशा समय पर'), w3('Never late, absent or on a half day', 'कधीही उशिरा, absent किंवा half day नाही', 'कभी देर, absent या half day नहीं'), 'g'),
        'late' => (Icons.schedule_rounded, w3('Often late', 'वारंवार उशिरा', 'अक्सर देर'), w3('3 or more late days in a month', 'महिन्यात 3 किंवा जास्त वेळा उशीर', 'महीने में 3 या ज़्यादा बार देर'), 'b'),
        'off' => (Icons.event_busy_rounded, w3('Many days off', 'जास्त सुट्ट्या', 'ज़्यादा छुट्टियाँ'), w3('Leave and absent, 4 or more days in a month', 'Leave आणि absent मिळून महिन्यात 4 किंवा जास्त दिवस', 'Leave और absent मिलाकर महीने में 4 या ज़्यादा दिन'), 'b'),
        _ => (Icons.timelapse_rounded, w3('Many half days', 'जास्त half day', 'ज़्यादा half day'), w3('2 or more half days in a month', 'महिन्यात 2 किंवा जास्त half day', 'महीने में 2 या ज़्यादा half day'), 'b'),
      };

  String _line(Map p) => switch (part) {
        'ontime' => w3('${_i(p['worked'])} days worked, all on time', '${_i(p['worked'])} दिवस काम, सगळे वेळेवर', '${_i(p['worked'])} दिन काम, सभी समय पर'),
        'late' => w3('Late ${_i(p['late'])} times, about ${_i(p['late_avg'])} min each', '${_i(p['late'])} वेळा उशिरा, सरासरी ${_i(p['late_avg'])} मिनिटे', '${_i(p['late'])} बार देर, औसत ${_i(p['late_avg'])} मिनट'),
        'off' => w3('Leave ${_n(p['leave'])}, absent ${_i(p['absent'])}', 'Leave ${_n(p['leave'])}, absent ${_i(p['absent'])}', 'Leave ${_n(p['leave'])}, absent ${_i(p['absent'])}'),
        _ => w3('${_i(p['half'])} half days', '${_i(p['half'])} half day', '${_i(p['half'])} half day'),
      };
  static String _n(Object? v) => v is num ? (v == v.roundToDouble() ? '${v.round()}' : '$v') : '0';

  Future<void> _praise(Map p) async {
    try {
      await widget.ask({'action': 'praise', 'id': p['id']});
      if (!mounted) return;
      setState(() => _praised.add(_s(p['id'])));
      donePop(context, w3('Well done sent', 'शाबासकी पाठवली', 'शाबाशी भेजी'), detail: _s(p['name']));
    } catch (e) {
      if (mounted) toast(context, errText(e), bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    LangScope.of(context);
    final months = [for (final x in (j?['months'] as List? ?? const [])) '$x'], n = j?['n'] as Map? ?? const {}, people = j?['people'] as Map? ?? const {}, list = [for (final id in ((j?['lists'] as Map?)?[part] as List? ?? const [])) if (people[id] is Map) people[id] as Map], cur = _s(j?['month']);
    Widget chip(String key, String t, bool on, VoidCallback go) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(key: Key(key), label: m.Text(t, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: on ? sk.onAccent : sk.ink)), selected: on, showCheckmark: false, selectedColor: sk.accent, backgroundColor: sk.card, side: BorderSide(color: on ? sk.accent : sk.line), shape: const StadiumBorder(), onSelected: (_) => go()));
    Widget tile(String k) {
      final on = part == k;
      final (icon, name, _, tone) = look(k);
      return GestureDetector(
        key: Key('ti-$k'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => part = k),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? const Color(0xFFDDAD40) : sk.line, width: on ? 2 : 1)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: tone == 'g' ? (sk.dark ? const Color(0x33C8A664) : const Color(0xFFFBF1D6)) : sk.blank, borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 21, color: tone == 'g' ? const Color(0xFFB98A20) : sk.link)),
              const Spacer(),
              m.Text(j == null ? '–' : '${_i(n[k])}', key: Key('ti-n-$k'), style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, color: sk.ink)),
            ]),
            const SizedBox(height: 9),
            m.Text(name, maxLines: 2, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: sk.ink)),
          ]),
        ),
      );
    }

    final (_, name, how, _) = look(part);
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: hrHead(context, sky: Sk.goldFill, title: w3('Lion’s look', 'Lion चा आढावा', 'Lion की नज़र'), height: 64),
      body: RefreshIndicator(
        onRefresh: _load,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(key: const Key('insight-page'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s4, DS.s8), children: [
              SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
                chip('ti-m0', w3('This month', 'हा महिना', 'यह महीना'), span == 1 && (month.isEmpty || (months.isNotEmpty && month == months.first)), () => _pick('', 1)),
                if (months.length > 1) chip('ti-m1', w3('Last month', 'मागचा महिना', 'पिछला महीना'), span == 1 && month == months[1], () => _pick(months[1], 1)),
                chip('ti-3', w3('3 months', '3 महिने', '3 महीने'), span == 3, () => _pick('', 3)),
              ])),
              const SizedBox(height: DS.s3),
              LayoutBuilder(builder: (_, b) {
                final four = b.maxWidth > 560, w = (b.maxWidth - (four ? 30 : 10)) / (four ? 4 : 2);
                return Wrap(spacing: 10, runSpacing: 10, children: [for (final k in ['ontime', 'late', 'off', 'half']) SizedBox(width: w, child: tile(k))]);
              }),
              const SizedBox(height: DS.s4),
              if (err.isNotEmpty) InfoLine(err, bad: true, help: false, key: const Key('ti-err')),
              if (j == null && err.isEmpty) const SkeletonList(tiles: 0, rows: 4),
              if (j != null) ...[
                m.Text(name, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: sk.ink)),
                m.Text(how, style: TextStyle(fontSize: 13, color: sk.muted)),
                const SizedBox(height: DS.s2),
                if (list.isEmpty) InfoLine(w3('Nobody in $cur.', '$cur मध्ये कोणी नाही.', '$cur में कोई नहीं।'), help: false),
                for (final p in list)
                  Container(
                    key: Key('ti-p-${p['code']}'),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(13, 11, 6, 11),
                    decoration: sk.box(radius: 18),
                    child: Row(children: [
                      hrFace(_s(p['name']), _s(p['photo']), size: 44, radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          m.Text(_s(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: sk.ink)),
                          m.Text(_line(p), style: TextStyle(fontSize: 13, color: sk.muted)),
                          Padding(padding: const EdgeInsets.only(top: 7), child: Semantics(label: w3('His last days', 'शेवटचे दिवस', 'पिछले दिन'), child: Wrap(spacing: 4, runSpacing: 4, children: [for (final d in _s(p['dots']).split('')) Container(width: 12, height: 12, decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), color: switch (d) { 'o' => const Color(0xFF2A4DB5), 'l' => const Color(0xFFE0B24A), 'a' => const Color(0xFFD9443A), 'h' => const Color(0xFFA9BFF2), _ => sk.line }))]))),
                        ]),
                      ),
                      if (part == 'ontime')
                        IconButton(key: Key('ti-praise-${p['code']}'), tooltip: w3('Well done', 'शाबासकी', 'शाबाशी'), onPressed: _praised.contains(_s(p['id'])) ? null : () => _praise(p), icon: Icon(Icons.thumb_up_rounded, color: _praised.contains(_s(p['id'])) ? sk.faint : const Color(0xFFC08E27))),
                      IconButton(key: Key('ti-msg-${p['code']}'), tooltip: w3('Message', 'Message', 'Message'), onPressed: () => openChat(context, widget.ask, p), icon: Icon(Icons.chat_bubble_outline_rounded, color: sk.link)),
                    ]),
                  ),
                const SizedBox(height: DS.s2),
                if (part != 'ontime')
                  Wrap(spacing: 14, runSpacing: 6, children: [for (final (c, t) in [(const Color(0xFF2A4DB5), w3('On time', 'वेळेवर', 'समय पर')), (const Color(0xFFE0B24A), w3('Late', 'उशिरा', 'देर')), (const Color(0xFFA9BFF2), 'Half day'), (const Color(0xFFD9443A), 'Absent'), (sk.line, 'Leave')]) Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 11, height: 11, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))), const SizedBox(width: 5), m.Text(t, style: TextStyle(fontSize: 12.5, color: sk.muted))])]),
                Padding(padding: const EdgeInsets.only(top: DS.s3), child: m.Text(w3('Counted up to yesterday. A weekly off and a holiday are never counted against anybody.', 'कालपर्यंत मोजले आहे. Weekly off आणि holiday कोणाच्याही विरोधात मोजले जात नाही.', 'कल तक गिना है। Weekly off और holiday किसी के ख़िलाफ़ नहीं गिने जाते।'), style: TextStyle(fontSize: 12.5, color: sk.muted))),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
