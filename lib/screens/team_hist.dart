/* (3.216.0 – his words of 15-12-2026: "je je reporting manager asstat n tyana tyanche team che daily attendace baghta yaw ani jewa
 * employee leave apply krto regularize krto tya weli tya employee cha histery samjaw las 3 month 2 month 1 month … approval detana ek tya
 * employee chi histry bghta yeil") A PERSON OF HIS TEAM – HIS ATTENDANCE OF THE LAST 1, 2 OR 3 MONTHS:
 *   – opened from "My team" (a person tapped) and from a request that waits for him (leave / set a day right): the request on top, what
 *     it does to his balance or his month, and Reject / Approve at the bottom – the same decision as on the card;
 *   – the counts of the window (present, absent, late, half day, leave, set right), each month as a small calendar (the day's mark,
 *     a late day, the day(s) asked), his leave and his "set a day right" requests of the window, his leave balance today.
 * (later the same day – his words: "histry bghtana option thew last month current month or manual pn bghta yawi period wise") the period:
 * This month · Last month · 1 / 2 / 3 months · Choose dates (From – To, a year at most).
 * Read only: rcl-hr `teamHistory` { id, period, from, to } – the person he reports to, a person a request of his waits for, the site's HR office
 * (the server checks it). */
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;

import '../core/ds.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_look.dart';
import '../ui/hr_skin.dart';
import '../ui/t.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk, leaveDays;
import 'leave.dart' show leavePapersChip, roadFace;
import 'leave_give.dart' show GivenCard, giveButton, mayGive;      // (3.262.0) approve a leave with other days
import 'req_talk.dart' show TalkView, askOf, askSendBack, talkOf;

String _t(String en, String mr) => Lang.i.pair(en, mr);

/// (tests) the dates "Choose dates" gives, instead of Android's own picker
Future<DateTimeRange?> Function()? teamRangeForTest;

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _monMr = ['जानेवारी', 'फेब्रुवारी', 'मार्च', 'एप्रिल', 'मे', 'जून', 'जुलै', 'ऑगस्ट', 'सप्टेंबर', 'ऑक्टोबर', 'नोव्हेंबर', 'डिसेंबर'];

String _dm(String ymd) {
  final d = DateTime.tryParse('${ymd}T00:00:00Z');
  return d == null ? ymd : '${d.day} ${_mon[d.month - 1]}';
}

num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _num(Object? v) {
  final n = _n(v);
  return n == n.roundToDouble() ? '${n.round()}' : n.toStringAsFixed(1);
}

/// The colour of a day's mark (the muster's codes): present green, half amber, absent red, leave blue, off / holiday grey.
(Color, Color) dayTone(String code) => switch (code) {
      'P' || 'WOP' || 'HP' || 'IN' => sk.tint(C.greenDark, C.greenSoft),
      'HD' => sk.tint(C.amber, C.amberSoft),
      'A' || 'MIS' => sk.tint(C.red, C.redSoft),
      'L' => sk.tint(C.blue, C.blueSoft),
      'WO' || 'H' => sk.tint(C.slate, C.slateSoft),
      _ => (sk.faint, sk.blank),
    };

/// On a request's card (To approve): his last 3 months in one line, and the way to all of it.
/// [h] is what the server adds to the request (`h3`): present, absent, late (days), leave (days), regs (asked), regs_no (refused).
Widget teamStrip(Map? h, {required Key key, required VoidCallback onOpen, String period = '3'}) {
  if (h == null) return const SizedBox.shrink();
  Widget part(String v, String en, String mr, Color c) => Padding(
        padding: const EdgeInsets.only(right: DS.s3),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          m.Text(v, style: TextStyle(fontFamily: 'Montserrat', fontSize: 13.5, fontWeight: FontWeight.w800, color: c)),
          const SizedBox(width: 3),
          Text(en, mr: mr, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sk.muted)),
        ]),
      );
  return GestureDetector(
    key: key,
    behavior: HitTestBehavior.opaque,
    onTap: onOpen,
    child: Container(
      margin: const EdgeInsets.only(top: DS.s3 - 2),
      padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2 + 1, DS.s2, DS.s2 + 1),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: sk.line)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            // (3.241.0) the server says which period the line counts (h3p) – this month first
            period == 'this'
                ? Text('His attendance this month', mr: 'त्याची या महिन्याची हजेरी', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: sk.muted))
                : Text('His last 3 months', mr: 'त्याचे मागचे 3 महिने', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: sk.muted)),
            const SizedBox(height: 3),
            Wrap(runSpacing: 2, children: [
              part(_num(h['present']), 'present', 'हजर', sk.tint(C.greenDark, C.greenSoft).$1),
              part(_num(h['absent']), 'absent', 'गैरहजर', sk.tint(C.red, C.redSoft).$1),
              part(_num(h['late']), 'late', 'उशीर', sk.tint(C.amber, C.amberSoft).$1),
              part(_num(h['leave']), 'leave', 'रजा', sk.tint(C.blue, C.blueSoft).$1),
              part(_num(h['regs']), 'regularize', 'regularize', sk.ink),
            ]),
          ]),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text('History', mr: 'इतिहास', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: sk.link)),
          Icon(Icons.chevron_right_rounded, size: 19, color: sk.link),
        ]),
      ]),
    ),
  );
}

class TeamHistoryScreen extends StatefulWidget {
  const TeamHistoryScreen({super.key, required this.ask, required this.id, required this.name, this.code = '', this.request, this.leave = false, this.decide, this.sendBack, this.give});
  final HrAsk ask;
  final Object? id;
  final String name, code;

  /// opened from a request that waits for him: the request (a leave when [leave]) – and how he decides it (true = approve)
  final Map? request;
  final bool leave;
  final Future<bool> Function(bool yes)? decide;

  /// (3.218.0) Send back with a question – where the page that opened it can; true = it is done here (the page closes)
  final Future<bool> Function(String question)? sendBack;

  /// (3.262.0) approve the leave with other days (only where the server says `give` on the request); true = done
  final Future<bool> Function(String from, String to, String why)? give;

  @override
  State<TeamHistoryScreen> createState() => _TeamHistoryScreenState();
}

class _TeamHistoryScreenState extends State<TeamHistoryScreen> {
  /// 'this' · 'last' · '1' · '2' · '3' · 'custom' (with [from] – [to]). (3.241.0 – his words: "adhi by default current month war asel te dakhwel jr user la
  /// maghche bghaych assel last 3 month prynt bghu shakel") this month first
  String period = 'this', from = '', to = '';
  Map j = const {};
  bool loading = true, busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = j.isEmpty);
    try {
      final r = await widget.ask({'action': 'teamHistory', 'id': widget.id, 'period': period, if (period == 'custom') 'from': from, if (period == 'custom') 'to': to});
      if (!mounted) return;
      setState(() {
        j = r;
        loading = false;
        err = '';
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

  Future<void> _back() async {
    final b = widget.sendBack;
    if (b == null || busy) return;
    final note = await askSendBack(context, widget.name);
    if (note == null || !mounted) return;
    setState(() => busy = true);
    final done = await b(note);
    if (!mounted) return;
    setState(() => busy = false);
    if (done) Navigator.of(context).pop(true);
  }

  Future<void> _decide(bool yes) async {
    final d = widget.decide;
    if (d == null || busy) return;
    setState(() => busy = true);
    final done = await d(yes);
    if (!mounted) return;
    setState(() => busy = false);
    if (done) Navigator.of(context).pop(true);
  }

  // ---------------------------------------------------------------- the parts of the page
  Widget _who() {
    final e = (j['emp'] as Map?) ?? const {};
    return Container(
      key: const Key('th-who'),
      padding: const EdgeInsets.all(DS.s4 - 2),
      decoration: sk.box(radius: 22),
      child: Row(children: [
        roadFace('${e['name'] ?? widget.name}', size: 46),
        const SizedBox(width: DS.s3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text('${e['name'] ?? widget.name}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15.5, fontWeight: FontWeight.w800, color: sk.ink)),
            m.Text(['${e['code'] ?? widget.code}', '${e['designation'] ?? ''}', '${e['site_name'] ?? e['site'] ?? ''}'].where((x) => x.isNotEmpty).join(' · '),
                maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.3)),
          ]),
        ),
      ]),
    );
  }

  /// what he asks, and what it does – from the numbers of the page itself
  Widget _asks(Map q) {
    final bal = (j['balance'] as Map?) ?? const {}, regs = (j['regs'] as List? ?? const []).whereType<Map>().toList();
    final String what, fact;
    if (widget.leave) {
      what = '${_t('Leave', 'रजा')} · ${leaveDays(q)}';
      final b = _n(bal['paid']), days = _n(q['days']);
      fact = b >= days
          ? _t('Paid leave today: ${_num(b)} days – after this: ${_num(b - days)}.', 'आज Paid leave: ${_num(b)} दिवस – ही दिल्यावर: ${_num(b - days)}.')
          : _t('Paid leave today: ${_num(b)} days – ${_num(days - b)} of these days will be absent (no balance).', 'आज Paid leave: ${_num(b)} दिवस – यातले ${_num(days - b)} दिवस गैरहजर धरले जातील (balance नाही).');
    } else {
      final day = '${q['day'] ?? ''}', mo = day.length >= 7 ? day.substring(0, 7) : '';
      final inMonth = regs.where((x) => '${x['day'] ?? ''}'.startsWith(mo) && '${x['status']}' != 'cancelled').length;
      final times = [if ('${q['in_time'] ?? ''}'.isNotEmpty) 'IN ${q['in_time']}', if ('${q['out_time'] ?? ''}'.isNotEmpty) 'OUT ${q['out_time']}'].join(' · ');
      what = '${dayName(day, week: true)} · $times';
      final lim = _n(j['reg_limit']), nth = inMonth == 1 ? '1st' : inMonth == 2 ? '2nd' : inMonth == 3 ? '3rd' : '${inMonth}th';
      fact = _t('His $nth regularize request this month${lim > 0 ? ' (the limit is ${_num(lim)})' : ''}.', 'या महिन्यात त्याची $inMonth वी regularize विनंती${lim > 0 ? ' (मर्यादा ${_num(lim)})' : ''}.');
    }
    return Container(
      key: const Key('th-asks'),
      margin: const EdgeInsets.only(top: DS.s3),
      padding: const EdgeInsets.all(DS.s4 - 2),
      decoration: sk.box(radius: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('He asks', mr: 'त्याची विनंती', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: sk.muted)),
        const SizedBox(height: 3),
        m.Text(what, style: TextStyle(fontFamily: 'Montserrat', fontSize: 15, fontWeight: FontWeight.w800, color: sk.ink, height: 1.3)),
        if ('${q['reason'] ?? ''}'.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: DS.s2),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: DS.s2),
            decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)),
            child: m.Text('${q['reason']}', style: TextStyle(fontSize: 12.5, color: sk.muted, height: 1.3)),
          ),
        if (widget.leave && GivenCard.of(q)) GivenCard(given: q['given'], waiting: true),
        if (widget.leave) leavePapersChip(context, widget.ask, q, id: q['ref'] ?? q['id'], key: const Key('th-papers')),      // (3.235.0) his leave's papers – to look
        // (3.218.0) Send back: what was asked and answered
        if (talkOf(q).isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: TalkView(talk: talkOf(q), ask: askOf(q))),
        Container(
          key: const Key('th-fact'),
          margin: const EdgeInsets.only(top: DS.s2),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: DS.s2),
          decoration: BoxDecoration(color: sk.tint(C.amber, C.amberSoft).$2, borderRadius: BorderRadius.circular(12)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, size: 16, color: sk.tint(C.amber, C.amberSoft).$1),
            const SizedBox(width: DS.s2),
            Expanded(child: m.Text(fact, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.ink, height: 1.3))),
          ]),
        ),
      ]),
    );
  }

  Future<void> _choose() async {
    final today = DateTime.tryParse('${j['today'] ?? ''}') ?? DateTime.now(), a = DateTime.tryParse(from.isNotEmpty ? from : '${j['from'] ?? ''}'), b = DateTime.tryParse(to.isNotEmpty ? to : '${j['to'] ?? ''}');
    final r = teamRangeForTest != null
        ? await teamRangeForTest!()
        : await showDateRangePicker(
      context: context,
      firstDate: today.subtract(const Duration(days: 730)),
      lastDate: today,
      initialDateRange: a != null && b != null && !b.isAfter(today) && !a.isAfter(b) ? DateTimeRange(start: a, end: b) : null,
      helpText: _t('His attendance – from and to', 'त्याची हजेरी – पासून आणि पर्यंत'),
    );
    if (r == null || !mounted) return;
    String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    setState(() {
      period = 'custom';
      from = ymd(r.start);
      to = ymd(r.end);
    });
    _load();
  }

  Widget _months() {
    Widget one(String k, String en, String mr) {
      final on = period == k;
      return GestureDetector(
        key: Key('th-p-$k'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (k == 'custom') {
            _choose();
            return;
          }
          if (on) return;
          setState(() => period = k);
          _load();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: DS.ctlSmTouch,
          padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2),
          decoration: BoxDecoration(color: on ? sk.accent : sk.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? sk.accent : sk.line)),
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
            if (k == 'custom') Padding(padding: const EdgeInsets.only(right: 5), child: Icon(Icons.date_range_rounded, size: 16, color: on ? sk.onAccent : sk.link)),
            Text(en, mr: mr, maxLines: 1, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? sk.onAccent : sk.muted)),
          ]),
        ),
      );
    }

    final f = '${j['from'] ?? ''}', t = '${j['to'] ?? ''}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.only(top: DS.s4),
        // (3.241.0) opened from a request: this month · last month · 2 · 3 months – back 3 months at most; My Team keeps its own dates
        child: Wrap(key: const Key('th-periods'), spacing: DS.s2, runSpacing: DS.s2, children: [
          one('this', 'This month', 'हा महिना'),
          one('last', 'Last month', 'मागचा महिना'),
          if (widget.request == null) one('1', '1 month', '1 महिना'),
          one('2', '2 months', '2 महिने'),
          one('3', '3 months', '3 महिने'),
          if (widget.request == null) one('custom', 'Choose dates', 'तारखा निवडा'),
        ]),
      ),
      if (f.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: DS.s2, left: 2),
          child: m.Text('${_dm(f)} ${f.length >= 4 ? f.substring(0, 4) : ''} – ${_dm(t)} ${t.length >= 4 ? t.substring(0, 4) : ''}', key: const Key('th-span'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted)),
        ),
    ]);
  }

  Widget _tiles() {
    final t = (j['totals'] as Map?) ?? const {}, regs = (j['regs'] as List? ?? const []).whereType<Map>().toList();
    final regNo = regs.where((x) => '${x['status']}' == 'refused' || '${x['status']}' == 'rejected').length;
    Widget tile(String key, String v, String en, String mr, Color c, {String sub = ''}) => Container(
          key: Key('th-t-$key'),
          padding: const EdgeInsets.fromLTRB(DS.s3, DS.s3 - 2, DS.s2, DS.s3 - 2),
          decoration: sk.box(radius: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            m.Text(v, style: TextStyle(fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w800, color: c, height: 1.15)),
            Text(en, mr: mr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sk.muted)),
            if (sub.isNotEmpty) m.Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: sk.faint)),
          ]),
        );
    final list = [
      tile('present', _num(t['present']), 'Present', 'हजर', sk.tint(C.greenDark, C.greenSoft).$1, sub: _t('days', 'दिवस')),
      tile('absent', _num(t['absent']), 'Absent', 'गैरहजर', sk.tint(C.red, C.redSoft).$1, sub: _t('days', 'दिवस')),
      tile('late', _num(t['late']), 'Late', 'उशीर', sk.tint(C.amber, C.amberSoft).$1, sub: _t('days', 'दिवस')),
      tile('half', _num(t['half']), 'Half day', 'अर्धा दिवस', sk.tint(C.amber, C.amberSoft).$1, sub: _t('days', 'दिवस')),
      tile('leave', _num(t['leave']), 'Leave', 'रजा', sk.tint(C.blue, C.blueSoft).$1, sub: _n(t['leave_unpaid']) > 0 ? _t('${_num(t['leave_unpaid'])} unpaid', '${_num(t['leave_unpaid'])} बिनपगारी') : _t('days, paid', 'दिवस, पगारी')),
      tile('regs', '${regs.length}', 'Regularize', 'Regularize', sk.ink, sub: regNo > 0 ? _t('$regNo rejected', '$regNo नाकारल्या') : _t('asked', 'मागितल्या')),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: DS.s3),
      child: LayoutBuilder(builder: (c, box) {
        const gap = DS.s2;
        final w = (box.maxWidth - gap * 2) / 3;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final x in list) SizedBox(width: w, child: x)]);
      }),
    );
  }

  /// each month of the window as a small calendar: the day's mark, a late day (a gold dot), the day(s) he asks (a dark ring)
  Widget _calendars() {
    final cal = (j['cal'] as List? ?? const []).whereType<Map>().toList(), q = widget.request;
    final asked = <String>{};
    if (q != null) {
      if (widget.leave) {
        final a = DateTime.tryParse('${q['from'] ?? ''}T00:00:00Z'), b = DateTime.tryParse('${q['to'] ?? q['from'] ?? ''}T00:00:00Z');
        if (a != null && b != null) {
          for (var d = a; !d.isAfter(b); d = d.add(const Duration(days: 1))) {
            asked.add(d.toIso8601String().substring(0, 10));
          }
        }
      } else {
        asked.add('${q['day'] ?? ''}');
      }
    }
    final from = '${j['from'] ?? ''}', to = '${j['to'] ?? ''}';
    Widget month(Map mo) {
      final ym = '${mo['month']}', y = int.tryParse(ym.substring(0, 4)) ?? 2026, mm = int.tryParse(ym.substring(5, 7)) ?? 1;
      final byDay = {for (final d in (mo['days'] as List? ?? const []).whereType<Map>()) '${d['day']}': d};
      final first = DateTime.utc(y, mm, 1), n = DateTime.utc(y, mm + 1, 0).day, lead = first.weekday - 1;
      final t = (mo['totals'] as Map?) ?? const {};
      return Container(
        key: Key('th-cal-$ym'),
        padding: const EdgeInsets.fromLTRB(DS.s2 + 2, DS.s2 + 2, DS.s2 + 2, DS.s2),
        decoration: sk.box(radius: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(_monFull[mm - 1], mr: _monMr[mm - 1], style: TextStyle(fontFamily: 'Montserrat', fontSize: 12.5, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(height: DS.s1 + 2),
          Row(children: [for (final w in const ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Expanded(child: Center(child: m.Text(w, style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: sk.faint))))]),
          const SizedBox(height: 2),
          LayoutBuilder(builder: (c, box) {
            final cell = box.maxWidth / 7;
            return Wrap(children: [
              for (var i = 0; i < lead; i++) SizedBox(width: cell, height: cell),
              for (var dd = 1; dd <= n; dd++)
                () {
                  final day = '$ym-${dd.toString().padLeft(2, '0')}', d = byDay[day], inWin = day.compareTo(from) >= 0 && day.compareTo(to) <= 0;
                  final code = '${d?['code'] ?? ''}', tone = dayTone(code), late = _n(d?['late_min']) > 0, mine = asked.contains(day);
                  return SizedBox(
                    width: cell,
                    height: cell,
                    child: Padding(
                      padding: const EdgeInsets.all(1.2),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: inWin && code.isNotEmpty ? tone.$2 : Colors.transparent,
                          borderRadius: BorderRadius.circular(5),
                          border: mine ? Border.all(color: sk.ink, width: 1.6) : null,
                        ),
                        child: Stack(alignment: Alignment.center, children: [
                          Padding(
                            padding: EdgeInsets.only(bottom: late && inWin ? 3 : 0),
                            child: m.Text('$dd', style: TextStyle(fontSize: 8.5, fontWeight: inWin ? FontWeight.w700 : FontWeight.w500, color: inWin && code.isNotEmpty ? tone.$1 : sk.faint.withValues(alpha: .6))),
                          ),
                          if (late && inWin) Positioned(bottom: 1.5, child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: Color(0xFFD99E39), shape: BoxShape.circle))),
                        ]),
                      ),
                    ),
                  );
                }(),
            ]);
          }),
          const SizedBox(height: DS.s1),
          m.Text(
              [
                '${_num(t['present'])} ${_t('P', 'ह')}',
                if (_n(t['absent']) > 0) '${_num(t['absent'])} ${_t('A', 'ग')}',
                if (_n(t['leave']) > 0) '${_num(t['leave'])} ${_t('L', 'र')}',
                if (_n(t['late']) > 0) '${_num(t['late'])} ${_t('late', 'उशीर')}',
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: sk.muted)),
        ]),
      );
    }

    Widget legend(String code, String en, String mr) {
      final c = dayTone(code);
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 11, height: 11, decoration: BoxDecoration(color: c.$2, borderRadius: BorderRadius.circular(3), border: Border.all(color: c.$1.withValues(alpha: .35)))),
        const SizedBox(width: 4),
        Text(en, mr: mr, style: TextStyle(fontSize: 11, color: sk.muted)),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.fromLTRB(2, DS.s5, 2, DS.s2), child: hrTitle('Day by day', 'दिवसानुसार')),
      LayoutBuilder(builder: (c, box) {
        final cols = box.maxWidth >= 640 ? 4 : 2, w = (box.maxWidth - DS.s2 * (cols - 1)) / cols;
        return Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [for (final mo in cal.reversed) SizedBox(width: w, child: month(mo))]);
      }),
      Padding(
        padding: const EdgeInsets.only(top: DS.s2 + 2, left: 2),
        child: Wrap(spacing: DS.s3, runSpacing: DS.s1 + 2, children: [
          legend('P', 'Present', 'हजर'),
          legend('A', 'Absent', 'गैरहजर'),
          legend('HD', 'Half day', 'अर्धा दिवस'),
          legend('L', 'Leave', 'रजा'),
          legend('WO', 'Off / holiday', 'सुट्टी'),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFFD99E39), shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text('Late', mr: 'उशीर', style: TextStyle(fontSize: 11, color: sk.muted)),
          ]),
          if (widget.request != null)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 11, height: 11, decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), border: Border.all(color: sk.ink, width: 1.6))),
              const SizedBox(width: 4),
              Text('Asked now', mr: 'आता मागितले', style: TextStyle(fontSize: 11, color: sk.muted)),
            ]),
        ]),
      ),
    ]);
  }

  static const _st = {'approved': ('Approved', 'मंजूर', 'a'), 'pending': ('Waiting', 'प्रलंबित', 'w'), 'refused': ('Rejected', 'नाकारली', 'x'), 'rejected': ('Rejected', 'नाकारली', 'x'), 'cancelled': ('Taken back', 'मागे घेतली', 's')};
  Widget _chip(Object? s) {
    final x = _st['$s'] ?? ('$s', '$s', 's');
    return stateChip(_t(x.$1, x.$2), x.$3);
  }

  Widget _lists() {
    final lv = (j['leave'] as List? ?? const []).whereType<Map>().toList(), regs = (j['regs'] as List? ?? const []).whereType<Map>().toList(), bal = (j['balance'] as Map?) ?? const {};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(height: DS.s4),
      hrCard(key: const Key('th-leave'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4 - 2, DS.s4, DS.s1), [
        hrTitle('His leave', 'त्याची रजा', side: _t('${lv.length} asked', '${lv.length} मागितल्या')),
        if (lv.isEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: Text('No leave asked in these months.', mr: 'या महिन्यांत रजा मागितली नाही.', style: TextStyle(fontSize: 13, color: sk.faint))),
        for (final (i, q) in lv.indexed)
          reqRow(
            key: Key('th-lv-${q['id']}'),
            main: leaveDays(q),
            small: ['${q['reason'] ?? ''}', if (q['unpaid'] == true) _t('absent – no balance', 'गैरहजर – balance नाही')].where((x) => x.isNotEmpty).join(' · '),
            chips: [_chip(q['status'])],
            last: i == lv.length - 1,
          ),
      ]),
      const SizedBox(height: DS.s3),
      hrCard(key: const Key('th-regs'), padding: const EdgeInsets.fromLTRB(DS.s4, DS.s4 - 2, DS.s4, DS.s1), [
        hrTitle('His regularize requests', 'त्याच्या regularize विनंत्या', side: _t('${regs.length} asked', '${regs.length} मागितल्या')),
        if (regs.isEmpty) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: Text('No regularize request in these months.', mr: 'या महिन्यांत regularize ची विनंती नाही.', style: TextStyle(fontSize: 13, color: sk.faint))),
        for (final (i, q) in regs.indexed)
          reqRow(
            key: Key('th-rg-${q['id']}'),
            main: '${dayName('${q['day']}', week: true)} · ${[if ('${q['in_time'] ?? ''}'.isNotEmpty) 'IN ${q['in_time']}', if ('${q['out_time'] ?? ''}'.isNotEmpty) 'OUT ${q['out_time']}'].join(' · ')}',
            small: '${q['reason'] ?? ''}',
            chips: [_chip(q['status'])],
            last: i == regs.length - 1,
          ),
      ]),
      const SizedBox(height: DS.s3),
      hrCard(key: const Key('th-bal'), [
        hrTitle('Leave balance today', 'आजचा रजा balance'),
        Row(children: [
          Expanded(child: _bal('Paid leave', 'Paid leave', bal['paid'])),
          const SizedBox(width: DS.s2),
          Expanded(child: _bal('Comp-off', 'Comp-off', bal['comp_off'])),
        ]),
      ]),
    ]);
  }

  Widget _bal(String en, String mr, Object? v) => Container(
        padding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s2 + 2),
        decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(child: Text(en, mr: mr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sk.muted))),
          m.Text(_num(v), style: TextStyle(fontFamily: 'Montserrat', fontSize: 16, fontWeight: FontWeight.w800, color: sk.ink)),
          const SizedBox(width: 3),
          Text('days', mr: 'दिवस', style: TextStyle(fontSize: 11, color: sk.muted)),
        ]),
      );

  Widget _buttons() => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3, DS.s4, DS.s3),
          decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.line))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // (3.241.0, his picture) Reject · Ask · Approve in one row – Ask = Send back with a question (it keeps waiting with him; he answers in My Requests)
          Row(children: [
            Expanded(
              flex: 10,
              child: FilledButton.icon(
                key: const Key('th-no'),
                onPressed: busy ? null : () => _decide(false),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), elevation: 0, backgroundColor: sk.dark ? const Color(0xFF2A1C1C) : const Color(0xFFFBE4E1), foregroundColor: sk.dark ? const Color(0xFFFF7A70) : C.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                icon: const Icon(Icons.close_rounded, size: 17),
                label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Reject', mr: 'नाकारा', maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
              ),
            ),
            if (widget.sendBack != null) ...[
              const SizedBox(width: DS.s2),
              Expanded(
                flex: 9,
                child: OutlinedButton.icon(key: const Key('th-back'), onPressed: busy ? null : _back, style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17), label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Ask', mr: 'विचारा', maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)))),
              ),
            ],
            const SizedBox(width: DS.s2),
            Expanded(
              flex: 13,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: sk.fill, borderRadius: BorderRadius.circular(16)),
                child: FilledButton.icon(
                  key: const Key('th-yes'),
                  onPressed: busy ? null : () => _decide(true),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), elevation: 0, backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Sk.goldInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Approve', mr: 'मंजूर करा', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ]),
          if (widget.leave && widget.give != null && widget.request != null && mayGive(widget.request!))
            giveButton(context, key: const Key('th-give'), ask: widget.ask, id: widget.request!['ref'] ?? widget.request!['id'], name: widget.name, code: widget.code, busy: busy, quiet: true, send: widget.give!, done: () => Navigator.of(context).pop(true)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final q = widget.request;
    return Scaffold(
      appBar: hrHead(context, sky: kAskSky, title: q == null ? 'His attendance' : (widget.leave ? 'Leave request' : 'Regularize request'), mr: q == null ? 'त्याची हजेरी' : (widget.leave ? 'रजेची विनंती' : 'Regularize विनंती'), height: 64),
      bottomNavigationBar: q != null && widget.decide != null ? _buttons() : null,
      body: loading
          ? const SkeletonList(tiles: 0, rows: 5)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(key: const Key('th-page'), padding: EdgeInsets.fromLTRB(DS.page(MediaQuery.sizeOf(context).width), DS.s2, DS.page(MediaQuery.sizeOf(context).width), DS.s8 + DS.s2), children: [
                if (err.isNotEmpty && j.isEmpty) InfoLine(err, bad: true, help: false, key: const Key('th-err')),
                if (j.isNotEmpty) ...[
                  _who(),
                  if (q != null) _asks(q),
                  _months(),
                  if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2), child: InfoLine(err, bad: true, help: false, key: const Key('th-err'))),
                  _tiles(),
                  _calendars(),
                  _lists(),
                ],
              ]),
            ),
    );
  }
}
