/// (3.262.0 – his words of 28-12-2026: "my sir requested leave for 11 days. That is not possible. So I should have the right to change the number of days
/// to give the leaves … I should be able to give the leave from 1st till 6th. That option should be available with the manager"; his approved picture 2)
/// APPROVE A LEAVE WITH OTHER DAYS (rcl-hr `lib/leavegive.js`):
///  · [giveButton] – "Change days & approve", only where the server says the days of this waiting leave may be changed ([mayGive]);
///  · [LeaveGiveScreen] – the days asked on a calendar (yellow); the first and the last day he gives pressed on it (navy); what is given / not given, the
///    balance, the day back at work – counted by the server (`leaveGiveTry`, it writes nothing); why (he reads it); "Approve n days" = the page's own
///    Approve with `from`, `to`;
///  · [GivenCard] – on the employee's own request (and for the next approver): given, not given, back to work, what was written.
/// An HR server of before says none of it: every page is as it was.
library;

import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/royal.dart';
import '../ui/royal_kit.dart';
import '../ui/t.dart';
import '../ui/blue.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;

String _t(String en, String mr) => Lang.i.pair(en, mr);
String _dmy(Object? v) => '${v ?? ''}'.length >= 10 ? '${'$v'.substring(8, 10)}-${'$v'.substring(5, 7)}-${'$v'.substring(0, 4)}' : '${v ?? ''}';
String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _day(String ymd) => DateTime.parse('${ymd}T00:00:00Z');
num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _num(num v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
String _span(Object? a, Object? b) => '$b'.isEmpty || '$a' == '$b' ? _dmy(a) : '${_dmy(a)} – ${_dmy(b)}';
String _spans(Object? l) => [for (final r in (l as List? ?? const []).whereType<Map>()) _span(r['from'], r['to'])].join(', ');
const _wdEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], _wdMr = ['सोम', 'मंगळ', 'बुध', 'गुरु', 'शुक्र', 'शनि', 'रवि'];
String _wd(Object? ymd) => '${ymd ?? ''}'.length < 10 ? '' : _t(_wdEn[_day('$ymd').weekday - 1], _wdMr[_day('$ymd').weekday - 1]);
const _mon = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/// the server said the days of this waiting leave may be changed by who sees this row
bool mayGive(Map q) => q['give'] == true;

/// The way he approves here – the page's own action with the days he gives; true = done (it left his list)
typedef GiveSend = Future<bool> Function(String from, String to, String why);

/// "Change days & approve" under Refuse / Approve of a waiting leave.
Widget giveButton(BuildContext context, {required Key key, required HrAsk ask, required Object? id, required String name, String code = '', required GiveSend send, bool busy = false, bool quiet = false, bool special = false, VoidCallback? done}) => Padding(
      padding: const EdgeInsets.only(top: DS.s2),
      child: DecoratedBox(
        // [quiet]: beside a page's own gold Approve – a gold edge, so the two are never taken for each other
        decoration: BoxDecoration(gradient: quiet ? null : sk.fill, borderRadius: BorderRadius.circular(14), border: quiet ? Border.all(color: const Color(0xFFDDAD40), width: 1.4) : null),
        child: FilledButton.icon(
          key: key,
          onPressed: busy
              ? null
              : () async {
                  final ok = await Navigator.of(context).push<bool>(hrRoute<bool>(LeaveGiveScreen(ask: ask, id: id, name: name, code: code, send: send, special: special)));
                  if (ok == true) done?.call();
                },
          style: FilledButton.styleFrom(minimumSize: Size.fromHeight(DS.ctl()), elevation: 0, backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: quiet ? (sk.dark ? const Color(0xFFF1D79B) : const Color(0xFF6B4500)) : Sk.goldInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.edit_calendar_rounded, size: 18),
          label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Change Days', mr: 'दिवस बदला', maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
        ),
      ),
    );

class LeaveGiveScreen extends StatefulWidget {
  const LeaveGiveScreen({super.key, required this.ask, required this.id, required this.name, this.code = '', required this.send, this.special = false});
  final HrAsk ask;
  final Object? id;
  final String name, code;
  final GiveSend send;

  /// (3.270.0 – his words: "emergency leave madhe pn … days change krta aywet") an emergency leave: rcl-hr counts it by its own action
  final bool special;
  @override
  State<LeaveGiveScreen> createState() => _LeaveGiveScreenState();
}

class _LeaveGiveScreenState extends State<LeaveGiveScreen> {
  Map asked = const {}, r = const {};
  num? balance;
  bool can = false, loading = true, busy = false, picking = false;
  String from = '', to = '', err = '';
  int _run = 0;
  Timer? _wait;
  final why = TextEditingController();

  @override
  void initState() {
    super.initState();
    _first();
  }

  @override
  void dispose() {
    _wait?.cancel();
    why.dispose();
    super.dispose();
  }

  Future<Map> _try([Map<String, dynamic> days = const {}]) => widget.ask({'action': widget.special ? 'spGiveTry' : 'leaveGiveTry', 'id': widget.id, ...days});

  Future<void> _first() async {
    setState(() {
      loading = true;
      err = '';
    });
    try {
      final j = await _try();
      if (!mounted) return;
      setState(() {
        loading = false;
        can = j['can'] == true;
        asked = (j['asked'] as Map?) ?? const {};
        final b = j['balance'] as Map?;
        balance = j['free'] is num ? j['free'] as num : b == null ? null : _n(b['paid']) + _n(b['comp']);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          err = errText(e);
        });
      }
    }
  }

  void _press(String d) {
    setState(() {
      if (picking && d.compareTo(from) >= 0) {
        to = d;
        picking = false;
      } else {
        from = d;
        to = d;
        picking = true;
      }
      r = const {};
      err = '';
    });
    _count();
  }

  // the server counts the choice (a short wait, so that the first and the last day pressed one after the other ask once)
  void _count() {
    _wait?.cancel();
    final n = ++_run, f = from, t = to;
    _wait = Timer(const Duration(milliseconds: 160), () async {
      try {
        final j = await _try({'from': f, 'to': t});
        if (mounted && n == _run) setState(() => r = j);
      } catch (e) {
        if (mounted && n == _run) setState(() => err = errText(e));
      }
    });
  }

  bool get _all => from == '${asked['from']}' && to == '${asked['to']}';

  Future<void> _send() async {
    final w = why.text.trim();
    if (w.length < 3) {
      setState(() => err = _t('Write why the days are changed – he will read it.', 'दिवस का बदलले ते लिहा – तो वाचेल.'));
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final ok = await widget.send(from, to, w);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => busy = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  Widget _month(DateTime mo) {
    final lead = mo.weekday - 1, days = DateTime.utc(mo.year, mo.month + 1, 0).day, a = '${asked['from']}', z = '${asked['to']}';
    bool inA(String d) => d.compareTo(a) >= 0 && d.compareTo(z) <= 0;
    bool on(String d) => from.isNotEmpty && d.compareTo(from) >= 0 && d.compareTo(to) <= 0;
    Widget cell(int n) {
      if (n < 1 || n > days) return const SizedBox(height: 46);
      final d = _ymd(DateTime.utc(mo.year, mo.month, n)), asks = inA(d), given = asks && on(d);
      final box = Container(
        height: 44,
        margin: const EdgeInsets.all(2.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: given ? sk.fill : null,
          color: given || !asks ? null : (sk.dark ? const Color(0xFF232936) : const Color(0xFFEDF1FB)),
          borderRadius: BorderRadius.circular(13),
          border: asks && !given ? Border.all(color: sk.dark ? const Color(0xFF4A5674) : const Color(0xFFB9C5E4), width: 1.2) : null,
        ),
        child: m.Text('$n', style: TextStyle(fontFamily: asks ? 'Montserrat' : null, fontSize: 15.5, fontWeight: asks ? FontWeight.w800 : FontWeight.w500, color: given ? Sk.goldInk : asks ? (sk.dark ? const Color(0xFFB9C7EE) : const Color(0xFF16296B)) : sk.faint)),
      );
      if (!asks) return box;
      return Semantics(
        button: true,
        selected: given,
        label: '${_dmy(d)} – ${given ? _t('given', 'दिला') : _t('asked', 'मागितला')}',
        excludeSemantics: true,
        child: GestureDetector(key: Key('lg-$d'), behavior: HitTestBehavior.opaque, onTap: busy ? null : () => _press(d), child: box),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.only(top: DS.s2, bottom: DS.s1), child: m.Text('${_mon[mo.month - 1]} ${mo.year}', style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink))),
      Row(children: [for (var i = 0; i < 7; i++) Expanded(child: m.Text(_t(_wdEn[i], _wdMr[i]), maxLines: 1, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sk.muted)))]),
      // only the weeks he asked days in – what is counted below stays on the screen
      for (var k = 0; k * 7 < lead + days; k++)
        if ([for (var c = 0; c < 7; c++) k * 7 + c - lead + 1].any((n) => n >= 1 && n <= days && inA(_ymd(DateTime.utc(mo.year, mo.month, n))))) Row(children: [for (var c = 0; c < 7; c++) Expanded(child: cell(k * 7 + c - lead + 1))]),
    ]);
  }

  Widget _fact(String key, String en, String mr, String v, {Color? color, bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: sk.hair))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(en, mr: mr, style: TextStyle(fontSize: 13.5, color: sk.muted)),
          const SizedBox(width: DS.s3),
          Expanded(child: m.Text(v, key: Key(key), textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color ?? sk.ink, height: 1.3))),
        ]),
      );

  Widget _page() {
    final a = _day('${asked['from']}'), z = _day('${asked['to']}'), ready = r.isNotEmpty, given = _n(r['days']), red = sk.dark ? const Color(0xFFFF8A80) : const Color(0xFFA3132B);
    final months = [for (var x = DateTime.utc(a.year, a.month); !x.isAfter(z); x = DateTime.utc(x.year, x.month + 1)) x];
    final b = balance, short = b != null && ready && b < given, nots = _spans(r['not']);
    Widget big(String k, String v, String t) => Expanded(
          child: Column(children: [
            m.Text(v, key: Key(k), style: const TextStyle(fontFamily: 'Montserrat', fontSize: 26, fontWeight: FontWeight.w800, color: Royal.gold, height: 1.2)),
            m.Text(t, style: const TextStyle(fontSize: 13, color: Colors.white)),
          ]),
        );
    String days(num n) => _t('${_num(n)} day${n == 1 ? '' : 's'}', '${_num(n)} दिवस');
    Widget key(Color c, String en, String mr) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 14, height: 14, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(0x55A98320)))),
          const SizedBox(width: 6),
          Text(en, mr: mr, style: TextStyle(fontSize: 12.5, color: sk.muted)),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      hrCard(key: const Key('lg-cal'), padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2, DS.s3, DS.s3), [
        for (final mo in months) _month(mo),
        const SizedBox(height: DS.s2),
        Wrap(spacing: DS.s4, runSpacing: DS.s1, children: [key(const Color(0xFFE0B54A), 'You give', 'तुम्ही देता'), key(sk.dark ? const Color(0xFF232936) : const Color(0xFFEDF1FB), 'Asked, not given', 'मागितले, दिले नाही')]),
        if (from.isEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(_t('Press the first day you give, then the last day.', 'पहिला दिवस दाबा, मग शेवटचा दिवस दाबा.'), key: const Key('lg-hint'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: sk.ink))),
      ]),
      const SizedBox(height: DS.s3),
      Container(
        padding: const EdgeInsets.all(DS.s4),
        decoration: BoxDecoration(gradient: sk.dark ? Royal.graphite : Royal.blue, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFD9A93F), width: 1.2)),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            big('lg-asked', _num(_n(asked['days'])), _t('Asked', 'मागितले')),
            const Icon(Icons.arrow_forward_rounded, size: 26, color: Royal.gold),
            big('lg-given', from.isEmpty ? '–' : ready ? _num(given) : '…', _t('You give', 'तुम्ही देता')),
          ]),
          const SizedBox(height: DS.s2),
          m.Text(from.isEmpty ? _span(asked['from'], asked['to']) : _span(from, to), key: const Key('lg-span'), style: const TextStyle(fontSize: 14, color: Colors.white)),
        ]),
      ),
      const SizedBox(height: DS.s3),
      if (ready || b != null) hrCard(key: const Key('lg-facts'), padding: const EdgeInsets.symmetric(horizontal: DS.s4, vertical: DS.s1), [
        if (ready) _fact('lg-not', 'Not given', 'दिले नाही', nots.isEmpty ? '–' : nots, color: nots.isEmpty ? null : red),
        if (ready && '${r['back'] ?? ''}'.isNotEmpty) _fact('lg-work', 'Back to work', 'कामावर परत', '${_wd(r['back'])} ${_dmy(r['back'])}'),
        if (b != null) _fact('lg-bal', 'Leave balance today', 'आजची रजा शिल्लक', !ready ? _num(b) : short ? _t('${_num(b < 0 ? 0 : b)} – ${days(given - (b < 0 ? 0 : b))} without balance', '${_num(b < 0 ? 0 : b)} – ${days(given - (b < 0 ? 0 : b))} balance शिवाय') : '${_num(b)} → ${_num(b - given)}', color: short ? red : null, last: true),
      ]),
      const SizedBox(height: DS.s3),
      hrField('Why (he will see it)', 'कारण (त्याला दिसेल)', TextField(key: const Key('lg-why'), controller: why, maxLength: 200, minLines: 1, maxLines: 3, enabled: !busy, style: TextStyle(fontSize: 15, color: sk.ink), decoration: hrInput(hint: _t('e.g. 11 days are not possible, work is on', 'उदा. 11 दिवस शक्य नाही, काम चालू आहे')).copyWith(counterText: ''))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final pad = DS.page(MediaQuery.sizeOf(context).width), go = can && from.isNotEmpty && r.isNotEmpty && !_all, n = _num(_n(r['days']));
    return Scaffold(
      backgroundColor: sk.bg,
      appBar: RoyalHead(title: _t('Change Days', 'दिवस बदला'), sub: [widget.name, widget.special ? _t('emergency leave', 'तातडीची रजा') : widget.code].where((x) => x.isNotEmpty).join(', ')),
      bottomNavigationBar: loading || !can
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, DS.s2, pad, DS.s3 + MediaQuery.viewInsetsOf(context).bottom),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: m.Text(err, key: const Key('lg-err'), style: TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600, color: sk.dark ? const Color(0xFFFF8A80) : C.red))),
                  if (_all && from.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s2), child: m.Text(_t('These are all the days he asked – go back and press Approve.', 'हे त्याने मागितलेले सर्व दिवस आहेत – मागे जाऊन Approve दाबा.'), style: TextStyle(fontSize: 13.5, height: 1.35, color: sk.muted))),
                  Opacity(opacity: go || busy ? 1 : .5, child: hrButton(go ? 'Approve $n day${n == '1' ? '' : 's'}' : 'Approve', go ? '$n दिवस मंजूर करा' : 'मंजूर करा', key: const Key('lg-go'), onTap: go ? _send : null, busy: busy)),
                ]),
              ),
            ),
      body: loading
          ? const SkeletonList(tiles: 0, rows: 4)
          : ListView(key: const Key('lg-page'), padding: EdgeInsets.fromLTRB(pad, DS.s3, pad, DS.s6), children: [
              if (can) _page() else InfoLine(err.isNotEmpty ? err : _t('The days of this leave cannot be changed. Please approve or reject it as it is.', 'या रजेचे दिवस बदलता येत नाहीत – आहे तशी मंजूर करा किंवा नाकारा.'), bad: err.isNotEmpty, help: false, key: const Key('lg-err')),
            ]),
    );
  }
}

/// "Given – 6 of 11 days" (or, while the next step has not decided yet, "Days changed – 6 of 11 days").
String givenLine(Object? given, {bool waiting = false}) {
  final g = given is Map ? given : const {}, n = _num(_n(g['days'])), of = _num(_n((g['asked'] as Map?)?['days']));
  return waiting ? _t('Days changed – $n of $of days', 'दिवस बदलले – $of पैकी $n दिवस') : _t('Given – $n of $of days', 'दिले – $of पैकी $n दिवस');
}

/// What was asked and what was given – the employee's own request ([mine]) or, for the next approver, what a step before gave.
class GivenCard extends StatelessWidget {
  const GivenCard({super.key, required this.given, this.waiting = false});
  final Object? given;

  /// it still waits for its next step (nothing is approved yet)
  final bool waiting;

  static bool of(Map q) => q['given'] is Map;

  @override
  Widget build(BuildContext context) {
    final g = given is Map ? given as Map : const {}, a = (g['asked'] as Map?) ?? const {}, dark = sk.dark;
    final (bg, line, ink) = waiting
        ? (dark ? const Color(0xFF2A2418) : const Color(0xFFFFF8E6), dark ? const Color(0xFF5A4A26) : const Color(0xFFF1D9A6), dark ? const Color(0xFFF1D79B) : const Color(0xFF6B4500))
        : (dark ? const Color(0xFF171C28) : const Color(0xFFE9EDF7), dark ? const Color(0xFF222C47) : const Color(0xFFC6CFE7), dark ? const Color(0xFF7F98DD) : const Color(0xFF101D42));
    Widget row(String key, String en, String mr, String v, {Color? color}) => Padding(
          padding: const EdgeInsets.only(top: DS.s2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(en, mr: mr, style: TextStyle(fontSize: 13, color: sk.muted)),
            const SizedBox(width: DS.s3),
            Expanded(child: m.Text(v, key: Key(key), textAlign: TextAlign.right, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color ?? sk.ink, height: 1.3))),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(top: DS.s2 + 2),
      padding: const EdgeInsets.fromLTRB(DS.s3 + 2, DS.s3 - 2, DS.s3 + 2, DS.s3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), border: Border.all(color: line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        m.Text(givenLine(given, waiting: waiting), key: const Key('lg-n'), style: TextStyle(fontFamily: 'Montserrat', fontSize: 14.5, fontWeight: FontWeight.w800, color: ink)),
        row('lg-c-asked', 'Asked', 'मागितले', _span(a['from'], a['to'])),
        row('lg-c-not', 'Not given', 'दिले नाही', _spans(g['not']), color: dark ? const Color(0xFFFF8A80) : const Color(0xFFA3132B)),
        if ('${g['back'] ?? ''}'.isNotEmpty) row('lg-c-back', 'Back to work', 'कामावर परत', '${_wd(g['back'])} ${_dmy(g['back'])}'),
        if ('${g['note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: m.Text(_t('${g['by'] ?? 'HR'} wrote: “${g['note']}”', '${g['by'] ?? 'HR'} यांनी लिहिले: “${g['note']}”'), key: const Key('lg-c-note'), style: TextStyle(fontSize: 13, color: sk.ink, height: 1.4))),
      ]),
    );
  }
}
