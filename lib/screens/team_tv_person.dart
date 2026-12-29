/* MY TEAM – ONE PERSON (27-12-2026, rcl-hr step 44 – pictures 05, 06 and 09): who he is, today with his photos and his place, his month as a calendar – every day pressed says its IN / OUT –, his leave, and – only
 * where the server says he may see it (`can.person`) – his salary as it stands, "Estimated" or "Final", never a guessed amount. Reads only; each time a salary is opened, rcl-hr writes it in the Activity. */
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/attend.dart' show AttendFix, AttendKit, WorkPlace;
import '../core/ds.dart';
import '../core/team_tv.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_skin.dart';
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'hr_places.dart' show PlacesMap;
import 'salary_cost.dart' show costCard, hasCost;      // (3.262.0) direct + indirect salary
import 'team_boss.dart' show changeReportingPerson;
import 'team_hist.dart' show TeamHistoryScreen;
import 'team_tv.dart';
import 'team_tv_kit.dart';
import 'messages.dart' show openChat;

class TeamTvPerson extends StatefulWidget {
  const TeamTvPerson({super.key, required this.ask, required this.id, required this.name, this.tab = 'o'});
  final HrAsk ask;
  final String id, name, tab;
  @override
  State<TeamTvPerson> createState() => _TeamTvPersonState();
}

class _TeamTvPersonState extends TvRead<TeamTvPerson> {
  late String tab = widget.tab;

  @override
  HrAsk get ask => widget.ask;
  @override
  Future<Map> read() => ask({'action': 'tvPerson', 'id': widget.id});

  Future<void> _more() async {
    final e = tvM(j['emp']), w = await showSheet<String>(
          context: context,
          backgroundColor: sk.card,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          builder: (c) => Padding(
            padding: const EdgeInsets.all(DS.s3),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (j['direct'] == true) tvRow(key: const Key('tv-boss'), first: true, lead: Icon(Icons.swap_horiz_rounded, color: sk.link), name: tv('Change reporting manager'), onTap: () => Navigator.pop(c, 'boss')),
              tvRow(key: const Key('tv-hist'), first: j['direct'] != true, lead: Icon(Icons.history_rounded, color: sk.link), name: tv('Attendance history'), onTap: () => Navigator.pop(c, 'hist')),
            ]),
          ),
        );
    if (!mounted || w == null) return;
    if (w == 'hist') return tvGo<void>(context, TeamHistoryScreen(ask: ask, id: tvS(e['id']), name: tvS(e['name'])));
    final r = await changeReportingPerson(context, ask: ask, person: {'id': e['id'], 'name': e['name'], 'code': e['code'], 'site': e['site'], 'designation': e['designation']});
    if (r != null && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final e = tvM(j['emp']), can = tvM(j['can'])['person'] == true, path = tvL(j['path']);
    return TvPage(
      title: tvS(e['name']).isEmpty ? widget.name : tvS(e['name']),
      sub: [tv('My team'), for (final p in path) tvS(p['name'])].join(' › '),
      actions: [if (e.isNotEmpty) tvIcon(Icons.more_vert_rounded, key: 'tv-more', tip: tv('More'), onTap: _more)],
      child: body(rows: 4, (w) => [
            tvNavy(
              key: const Key('tv-who'),
              pad: const EdgeInsets.all(DS.s3 + 2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tvFace(e, size: w < 340 ? 56 : 70, square: true),
                const SizedBox(width: DS.s3 + 1),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tvS(e['name']), style: tvBig(17.5, c: tvWhite)),
                    const SizedBox(height: 3),
                    Text(tvId(e), style: tvSub(tvSoft)),
                    const SizedBox(height: DS.s2),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final t in [tvS(e['department']), tvS(e['site_name'])])
                        if (t.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(9)), child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tvWhite, height: 1.25))),
                    ]),
                  ]),
                ),
                const SizedBox(width: DS.s2),
                tvMark(tvState(tvS(e['k'])).$1, tvState(tvS(e['k'])).$2, key: const Key('tv-now')),
              ]),
            ),
            if (e.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s3), child: _facts(e)), // (3.269.0 – his words: "jyach bghtoy tyach profile adhi war asayla haw")
            if (tvS(e['id']).isNotEmpty) ...[
              const SizedBox(height: DS.s3),
              FilledButton.icon(
                key: const Key('tv-message'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDDAD40), foregroundColor: const Color(0xFF2A1D02), minimumSize: const Size.fromHeight(48), shape: const StadiumBorder()),
                onPressed: () => openChat(context, ask, e, about: tvI(e['late']) > 0 ? {'day': tvS(j['today']), 'in': tvS(e['in']), 'late': tvI(e['late'])} : null),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                label: Text(tv('Message'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: DS.s3),
            ],
            tvSwitch([('o', tv('Overview')), ('a', tv('Attendance')), ('l', tv('Leave')), if (can) ('s', tv('Salary'))], tab, (t) => setState(() => tab = t)),
            if (tab == 'o') _overview(e, w) else if (tab == 'a') _Cal(key: const ValueKey('cal'), ask: ask, emp: e, w: w) else if (tab == 'l') _Leave(key: const ValueKey('leave'), ask: ask, id: widget.id) else if (can) _Pay(key: const ValueKey('pay'), ask: ask, id: widget.id, w: w),
          ]),
    );
  }

  /// (3.269.0) WHO HE IS – department, reporting manager, site, shift, joined on, mobile, his team – right under his name on every part of the page (it stood at the end before)
  Widget _facts(Map e) {
    final shift = e['shift'] is Map ? e['shift'] as Map : null, boss = tvS(e['boss']), mobile = tvS(e['mobile']);
    final kv = <Widget>[
      if (tvS(e['department']).isNotEmpty) tvLine(tv('Department'), tvS(e['department'])),
      tvLine(tv('Reporting Manager'), boss.isEmpty ? tv('Not set') : boss, right: tvS(e['boss_id']).isEmpty || boss.isEmpty ? null : tvLink('$boss ›', key: 'tv-hisboss', onTap: () => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(e['boss_id']), name: boss)))),
      tvLine(tv('Site'), tvS(e['site_name'])),
      if (tvS(e['category']).isNotEmpty) tvLine(tv('Category'), tvS(e['category'])),
      if (shift != null) tvLine(tv('Shift'), '${shift['name']} · ${shift['from']} – ${shift['to']}'),
      if (tvS(e['joined_on']).isNotEmpty) tvLine(tv('Joined on'), tvDmy(tvS(e['joined_on']))),
      if (mobile.isNotEmpty) tvLine(tv('Mobile'), mobile, right: tvLink('$mobile · ${tv('Call')} ›', key: 'tv-call', onTap: () => launchUrl(Uri.parse('tel:$mobile')))),
      if (tvI(e['team']) > 0) tvLine(tv('His team'), '', right: tvLink('${tvPeople(tvI(e['team']))} ›', key: 'tv-histeam', onTap: () => tvGo<void>(context, TeamTvHome(ask: ask, scope: TvScope(boss: tvS(e['id']), bossName: tvS(e['name'])))))),
    ];
    return KeyedSubtree(key: const Key('tv-facts'), child: tvCard(pad: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s1), child: Column(children: [for (final (i, x) in kv.indexed) i == 0 ? DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.card))), child: x) : x])));
  }

  Widget _overview(Map e, double w) {
    final m = tvM(j['month']), p = tvM(j['prev']), off = tvN(m['week_off']) + tvN(m['holiday']), late = tvI(e['late']);
    Widget box(String v, String t, String tone) => Expanded(child: tvCard(pad: const EdgeInsets.fromLTRB(DS.s3 - 1, DS.s3 - 1, DS.s1, DS.s3 - 1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: tvBig(16.5, c: tone.isEmpty ? null : tvTone(tone).$1))), const SizedBox(height: 2), Text(tv(t), maxLines: 2, style: tvSub(null, 11.5))])));
    return tvTwo(w, [
      TvDayCard(p: e, day: tvS(j['today']), title: tv('Today'), live: true),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [box('$late', 'Minutes late', late > 0 ? 'r' : 'g')]),
    ], [
      tvCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          tvTitle(Icons.trending_up_rounded, tv('{0} so far', [tvMonth(tvS(m['month']))]), end: Text('${m['pct'] == null ? '–' : '${tvNum(m['pct'])} %'} · ${tvMon(tvS(p['month']))} ${p['pct'] == null ? '–' : '${tvNum(p['pct'])} %'}', style: tvSub())),
          tvSeg([(tvN(m['present']), tvBar['g']!), (tvN(m['absent']), tvBar['r']!), (tvN(m['paid_leave']) + tvN(m['unpaid_leave']), tvBar['b']!), (off, tvBar['s']!)]),
          tvLegend([
            (tv('Present'), tvBar['g']!, tvNum(m['present'])),
            (tv('Absent'), tvBar['r']!, tvNum(m['absent'])),
            (tv('Paid leave'), tvBar['b']!, tvNum(m['paid_leave'])),
            (tv('Unpaid leave'), const Color(0xFFC22A1B), tvNum(m['unpaid_leave'])),
            (tv('Weekly off, holiday'), tvBar['s']!, tvNum(off)),
            (tv('Late'), tvBar['y']!, tvNum(m['late'])),
            (tv('Payable days'), tvBar['d']!, tvNum(m['payable'])),
            (tv('Outside'), const Color(0xFF4F8FC4), tvNum(m['outside'])),
          ]),
          const SizedBox(height: DS.s2 + 2),
          Text(tv('Last updated {0}', [tvAt(m['counted_at'])]), style: tvSub()),
        ]),
      ),
    ]);
  }
}

/// ONE DAY of one person: IN and OUT with their photos, where he was (on the map), why he was not there.
class TvDayCard extends StatelessWidget {
  const TvDayCard({super.key, required this.p, required this.day, required this.title, this.live = false});
  final Map p;
  final String day, title;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final why = tvWhy(p), at = p['in_at'] is Map ? p['in_at'] as Map : p['out_at'] is Map ? p['out_at'] as Map : null, lat = tvN(at?['lat']).toDouble(), lng = tvN(at?['lng']).toDouble(), late = tvI(p['late']);
    Widget one(String k) {
      final t = tvS(p[k]), pt = p['${k}_at'] is Map ? p['${k}_at'] as Map : null, pl = tvPlace(tvS(p[k == 'in' ? 'place' : 'out_place']));
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(DS.s2 + 1),
          decoration: BoxDecoration(color: sk.blank, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              tvShot(context, p, k, size: 54, day: day),
              const SizedBox(width: DS.s2),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tvTone(k == 'in' ? 'g' : 'o').$1)), FittedBox(fit: BoxFit.scaleDown, child: Text(t.isEmpty ? '– –' : t, key: Key('tv-day-$k'), style: tvBig(17, c: t.isEmpty ? sk.faint : null)))])),
            ]),
            const SizedBox(height: 6),
            Text(t.isEmpty ? (k == 'out' && tvS(p['in']).isNotEmpty ? tv(live ? 'Not yet' : 'Not marked') : tv('Not marked')) : pl, style: tvSub(p['outside'] == true && pl.isNotEmpty && t.isNotEmpty && pl.startsWith(tv('Outside')) ? tvTone('r').$1 : null, 12)),
            if (t.isNotEmpty && k == 'in' && late > 0) Padding(padding: const EdgeInsets.only(top: 4), child: tvMark(tv('{0} min late', [late]), 'h')),
            if (pt != null && pt['lat'] != null) tvLink('${tv('Map')} ›', key: 'tv-map-$k', onTap: () => _map(tvN(pt['lat']), tvN(pt['lng']))),
          ]),
        ),
      );
    }

    return tvCard(
      key: const Key('tv-daycard'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvTitle(Icons.event_rounded, title, end: Text(tvDay(day), style: tvSub())),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [one('in'), const SizedBox(width: DS.s2), one('out')])),
        if (at != null && at['lat'] != null)
          Padding(
            padding: const EdgeInsets.only(top: DS.s3 - 2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 128,
                child: Stack(children: [
                  Positioned.fill(child: IgnorePointer(child: PlacesMap(places: [WorkPlace('p', tvPlace(tvS(p['place'])), '', 'circle', lat, lng, 80, const [])], fix: p['outside'] == true ? null : AttendFix(lat, lng, 10), live: false))),
                  Positioned.fill(child: Semantics(button: true, label: tv('Map'), child: GestureDetector(key: const Key('tv-map'), behavior: HitTestBehavior.opaque, onTap: () => _map(lat, lng)))),
                  if (tvS(p['place']).isNotEmpty)
                    Positioned(left: 9, right: 9, bottom: 9, child: IgnorePointer(child: Align(alignment: Alignment.centerLeft, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(10), boxShadow: sk.shadow), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.place_rounded, size: 15, color: tvTone(p['outside'] == true ? 'r' : 'g').$1), const SizedBox(width: 4), Flexible(child: Text(tvPlace(tvS(p['place'])), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvName(12)))]))))),
                ]),
              ),
            ),
          ),
        if (tvS(p['in']).isEmpty && why.isNotEmpty) Padding(padding: const EdgeInsets.only(top: DS.s2 + 1), child: Text(why, key: const Key('tv-why'), style: tvSub(null, 13))),
        if (p['wait'] == true) Padding(padding: const EdgeInsets.only(top: DS.s2 + 1), child: Text(tv('It waits for approval – it counts only when approved.'), style: tvSub(tvTone('y').$1, 13))),
      ]),
    );
  }

  static void _map(num lat, num lng) => launchUrl(Uri.parse('https://www.google.com/maps?q=$lat,$lng'), mode: LaunchMode.externalApplication);
}

/// what a part of the page asks for itself
abstract class _Part<T extends StatefulWidget> extends State<T> {
  Map j = const {};
  String err = '';
  bool busy = true;
  int _seq = 0;
  Future<Map> read();
  @override
  void initState() {
    super.initState();
    go();
  }

  Future<void> go() async {
    final my = ++_seq;
    try {
      final r = await read();
      if (mounted && my == _seq) {
        setState(() {
          j = r;
          busy = false;
          err = '';
        });
      }
    } catch (e) {
      if (mounted && my == _seq) {
        setState(() {
          err = errText(e);
          busy = false;
        });
      }
    }
  }

  Widget? get wait => err.isNotEmpty ? InfoLine(err, bad: true, help: false) : j.isEmpty ? const SizedBox(height: 320, child: SkeletonList(rows: 4)) : null;
}

/* ───────── his month as a calendar ───────── */
class _Cal extends StatefulWidget {
  const _Cal({super.key, required this.ask, required this.emp, required this.w});
  final HrAsk ask;
  final Map emp;
  final double w;
  @override
  State<_Cal> createState() => _CalState();
}

class _CalState extends _Part<_Cal> {
  String month = '';
  int pick = 0;
  Map? one;
  bool saved = false;

  @override
  Future<Map> read() async {
    final r = await widget.ask({'action': 'tvCal', 'id': widget.emp['id'], if (month.isNotEmpty) 'month': month}), mo = tvS(r['month']);
    if (pick == 0 && mo == tvS(r['today']).substring(0, 7)) {
      pick = tvDayNo(tvS(r['today']));
      _day('$mo-${'$pick'.padLeft(2, '0')}');
    }
    return r;
  }

  Future<void> _day(String day) async {
    setState(() => one = null);
    try {
      final r = await widget.ask({'action': 'tvDay', 'id': widget.emp['id'], 'day': day});
      if (mounted && day.endsWith('$pick'.padLeft(2, '0')) && r['one'] is Map) setState(() => one = {...widget.emp, 'in': '', 'out': '', 'in_photo': '', 'out_photo': '', 'place': '', 'out_place': '', 'in_at': null, 'out_at': null, 'leave': null, 'wait': false, 'order': false, 'outside': false, 'late': 0, ...(r['one'] as Map), '_day': day});
    } catch (_) {/* the calendar stands; the day is pressed again */}
  }

  void _go(int k) {
    setState(() {
      month = tvMonthAdd(tvS(j['month']), k);
      pick = 0;
      one = null;
      saved = false;
      busy = true;
    });
    go();
  }

  Future<void> _csv() async {
    final mo = tvS(j['month']), e = widget.emp, rows = <List<Object?>>[
      ['Employee', '${e['name']} (${e['code']})'],
      ['Month', mo],
      [],
      ['Date', 'Mark', 'IN', 'OUT', 'Late (min)', 'Site'],
      for (final d in tvL(j['days'])) [tvDmy('$mo-${'${d['d']}'.padLeft(2, '0')}'), tvLetter(tvS(d['l'])).$1, d['in'], d['out'], d['late'], d['site']],
    ];
    final ok = await tvSaveCsv('Attendance_${e['code']}_$mo.csv', rows);
    if (mounted) setState(() => saved = ok);
  }

  @override
  Widget build(BuildContext context) {
    final wt = wait;
    if (wt != null) return wt;
    final mo = tvS(j['month']), today = tvS(j['today']), cur = today.substring(0, 7), t = tvM(j['total']), by = {for (final d in tvL(j['days'])) tvI(d['d']): d}, moved = tvL(j['moved']);
    Widget cell(int d) {
      final x = by[d];
      if (x == null) return Center(child: Text('$d', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.faint)));
      final l = tvLetter(tvS(x['l']));
      final (c, soft) = l.$2.isEmpty ? (sk.muted, sk.blank) : tvTone(l.$2);
      final live = x['live'] == true && tvS(x['k']) == 'in';
      return Semantics(
        button: true,
        selected: d == pick,
        child: GestureDetector(
          key: Key('tv-cd-$d'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => pick = d);
            _day('$mo-${'$d'.padLeft(2, '0')}');
          },
          child: Container(
            decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12), border: d == pick ? Border.all(color: const Color(0xFFC9922A), width: 2) : null),
            child: Stack(children: [
              Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [Text('$d', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: sk.ink, height: 1.2)), Text(live ? 'IN' : l.$1.isEmpty ? '·' : l.$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: live ? tvTone('g').$1 : c, height: 1.2))]))),
              if (tvI(x['late']) > 0) Positioned(right: 4, top: 4, child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFFD08A1E), shape: BoxShape.circle))),
            ]),
          ),
        ),
      );
    }

    Widget cnt(String l, String t1, Object? v, String tone) {
      final (c, soft) = tvTone(tone);
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DS.s2, horizontal: DS.s1),
          child: Row(children: [
            Container(width: 28, height: 28, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(9)), child: Text(l, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c))),
            const SizedBox(width: 7),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tvNum(v), style: tvBig(14.5)), Text(tv(t1), maxLines: 2, style: tvSub(null, 11).copyWith(height: 1.15))])),
          ]),
        ),
      );
    }

    final o = one;
    return tvTwo(widget.w, [
      tvCard(
        key: const Key('tv-cal'),
        pad: const EdgeInsets.fromLTRB(DS.s3 - 2, DS.s1, DS.s3 - 2, DS.s3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          tvMonthHead(mo, before: mo.compareTo(tvS(j['first'])) > 0, after: mo.compareTo(cur) < 0, go: _go),
          tvGrid(mo, cell),
          if (moved.isNotEmpty) Text('${tv('Moved in this month: ')}${moved.map((m) => tv('{0} from {1}', [m['site'], tvDm(tvS(m['from']))])).join(', ')}', key: const Key('tv-moved'), style: tvSub()),
          Text(tv('A gold dot = came late. Press a day.'), style: tvSub()),
        ]),
      ),
      tvCard(
        pad: const EdgeInsets.symmetric(horizontal: DS.s2, vertical: DS.s1),
        child: Column(children: [
          Row(children: [cnt('P', 'Present', t['present'], 'g'), cnt('HD', 'Half day', t['half'], 'h'), cnt('A', 'Absent', t['absent'], 'r')]),
          Row(children: [cnt('L', 'Paid leave', t['paid_leave'], 'b'), cnt('U', 'Unpaid leave', t['unpaid_leave'], 'r'), cnt('L!', 'Late', t['late'], 'y')]),
          Row(children: [cnt('WO', 'Weekly off', t['week_off'], 's'), cnt('H', 'Holiday', t['holiday'], 'p'), const Expanded(child: SizedBox())]),
        ]),
      ),
    ], [
      if (o != null) TvDayCard(p: o, day: tvS(o['_day']), title: tvS(o['_day']) == today ? tv('Today') : const {'in', 'out'}.contains(o['k']) ? tv('Present') : o['k'] == 'miss' ? tv('IN without OUT') : tvState(tvS(o['k'])).$1, live: tvS(o['_day']) == today),
      tvFigures([(tv('Payable days'), tvNum(t['payable']), '')]),
      Row(children: [Expanded(child: Text(tv('Last updated {0}', [tvAt(j['counted_at'])]), style: tvSub())), tvPill(saved ? tv('Saved') : tv('Excel (CSV)'), key: 'tv-csv', icon: Icons.download_rounded, onTap: _csv)]),
    ]);
  }
}

/// a .csv in the phone's Downloads (a phone that cannot: false)
Future<bool> tvSaveCsv(String name, List<List<Object?>> rows) async {
  String c(Object? v) {
    var s = '${v ?? ''}';
    if (s.isNotEmpty && '=+-@'.contains(s[0]) && num.tryParse(s) == null) s = "'$s"; // (a name that begins like a formula is no formula)
    return s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  try {
    return await AttendKit.kit.saveDownload(utf8.encode('\ufeff${rows.map((r) => r.map(c).join(',')).join('\r\n')}'), name, 'text/csv', tv('Saved'));
  } catch (_) {
    return false;
  }
}

/* ───────── his leave ───────── */
class _Leave extends StatefulWidget {
  const _Leave({super.key, required this.ask, required this.id});
  final HrAsk ask;
  final String id;
  @override
  State<_Leave> createState() => _LeaveState();
}

class _LeaveState extends _Part<_Leave> {
  @override
  Future<Map> read() => widget.ask({'action': 'tvLeave', 'id': widget.id});

  @override
  Widget build(BuildContext context) {
    final wt = wait;
    if (wt != null) return wt;
    final b = tvM(j['balance']), rows = tvL(j['rows']), regs = tvL(j['regs']), yes = rows.where((r) => r['status'] == 'approved'), all = yes.fold<num>(0, (n, r) => n + tvN(r['days'])), un = yes.fold<num>(0, (n, r) => n + tvN(r['unpaid']));
    Widget box(String t, Object? n, String tone, String s) => Expanded(child: tvCard(pad: const EdgeInsets.fromLTRB(DS.s3, DS.s3 - 1, DS.s1, DS.s3 - 1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tv(t), maxLines: 2, style: tvSub(null, 12)), const SizedBox(height: 3), Text(tvNum(n), style: tvBig(22, c: tone.isEmpty ? null : tvTone(tone).$1)), Text(s, style: tvSub(null, 11.5))])));
    (String, String) st(Map r) {
      if (r['status'] == 'approved') return tvN(r['unpaid']) <= 0 ? (tv('Paid'), 'b') : tvN(r['unpaid']) >= tvN(r['days']) ? (tv('Unpaid'), 'r') : (tv('Part unpaid'), 'r');
      return r['status'] == 'pending' ? (tv('Waiting'), 'y') : (tv('Rejected'), 's');
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [box('Paid leave balance', b['paid'], 'b', tv('days today')), const SizedBox(width: DS.s2), box('Comp-off balance', b['comp_off'], 'g', tv('days today')), const SizedBox(width: DS.s2), box('Taken in 12 months', all, '', tv('{0} paid · {1} unpaid', [tvNum(all - un), tvNum(un)]))])),
      tvSection(tv('Leave history'), more: rows.isEmpty ? '' : '${rows.length}'),
      tvCard(
        key: const Key('tv-leaves'),
        pad: EdgeInsets.zero,
        child: Column(children: [
          if (rows.isEmpty) tvEmpty(tv('No leave in the last 12 months.')),
          for (final (i, r) in rows.indexed)
            _line(i == 0, '${tvSpan(tvS(r['from']), tvS(r['to']))} ${tvS(r['to']).substring(0, 4)}', [
              tvS(r['part']).isNotEmpty && r['part'] != 'full' ? tv('Half day') : tvDays(r['days']),
              if (tvS(r['reason']).isNotEmpty) tvS(r['reason']),
            ].join(' · '), tvS(r['by']).isEmpty ? '' : tv(r['status'] == 'refused' ? 'Refused by {0}' : 'Approved by {0}', [r['by']]), st(r)),
        ]),
      ),
      tvSection(tv('Regularize attendance'), more: regs.isEmpty ? '' : '${regs.length}'),
      tvCard(
        pad: EdgeInsets.zero,
        child: Column(children: [
          if (regs.isEmpty) tvEmpty(tv('No request.')),
          for (final (i, r) in regs.take(12).indexed) _line(i == 0, tvDm(tvS(r['day'])), tv('Asked: {0} – {1}', [tvS(r['in']).isEmpty ? '–' : r['in'], tvS(r['out']).isEmpty ? '–' : r['out']]), tvS(r['reason']), r['status'] == 'approved' ? (tv('Approved'), 'g') : r['status'] == 'pending' ? (tv('Waiting'), 'y') : (tv('Rejected'), 's')),
        ]),
      ),
    ]);
  }

  Widget _line(bool first, String a, String b, String c, (String, String) st) => Container(
        padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s3 - 1),
        decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: sk.hair))),
        child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a, style: tvName()), Text(b, style: tvSub()), if (c.isNotEmpty) Text(c, style: tvSub(sk.faint))])), const SizedBox(width: DS.s2), tvMark(st.$1, st.$2)]),
      );
}

/* ───────── his salary (only with "Individual Employee Salary") ───────── */
class _Pay extends StatefulWidget {
  const _Pay({super.key, required this.ask, required this.id, required this.w});
  final HrAsk ask;
  final String id;
  final double w;
  @override
  State<_Pay> createState() => _PayState();
}

class _PayState extends _Part<_Pay> {
  String month = '', told = '';
  @override
  Future<Map> read() => widget.ask({'action': 'tvPayOne', 'id': widget.id, if (month.isNotEmpty) 'month': month});

  void _to(String m) {
    setState(() {
      month = m;
      j = const {};
      busy = true;
    });
    go();
  }

  Future<void> _tell() async {
    setState(() => told = '…');
    try {
      final r = await widget.ask({'action': 'tvTellHr', 'id': widget.id});
      if (mounted) setState(() => told = r['again'] == true ? tv('HR was told today at {0}', [tvAt(r['at']).split(' ').last]) : tv('HR is told'));
    } catch (e) {
      if (mounted) setState(() => told = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wt = wait;
    if (wt != null) return wt;
    final mo = tvS(j['month']), today = tvS(j['today']), cur = mo == today.substring(0, 7), state = tvS(j['state']), slip = j['slip'] is Map ? j['slip'] as Map : null, n = tvM(slip?['now']), prev = j['prev'] is Map ? j['prev'] as Map : null, days = tvM(j['days']);
    final note = tvCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tv('What the labels mean'), style: tvName(14)),
        const SizedBox(height: DS.s1),
        for (final x in const [('estimated', 'Counted up to today. It can change.'), ('final', 'The payroll of that month is saved.'), ('none', 'No salary in HR, so no amount.')])
          Container(padding: const EdgeInsets.symmetric(vertical: 9), decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))), child: Row(children: [tvEst(x.$1), const SizedBox(width: DS.s3), Expanded(child: Text(tv(x.$2), textAlign: TextAlign.end, style: tvSub()))])),
        Padding(padding: const EdgeInsets.only(top: DS.s1), child: Row(children: [Icon(Icons.visibility_rounded, size: 17, color: sk.link), const SizedBox(width: 7), Expanded(child: Text(tv('Every time a salary is opened, it is written in the Activity.'), style: tvSub()))])),
      ]),
    );
    if (state == 'none' || state == 'off') {
      final (c, soft) = tvTone('h');
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvCard(
          key: const Key('tv-nosalary'),
          pad: const EdgeInsets.all(DS.s5),
          child: Column(children: [
            Container(width: 76, height: 76, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(24)), child: Icon(Icons.account_balance_wallet_rounded, size: 38, color: c)),
            const SizedBox(height: DS.s3 + 2),
            Text(state == 'none' ? tv('Salary not configured') : tv('Not counted for this month'), textAlign: TextAlign.center, style: tvBig(18)),
            const SizedBox(height: DS.s2),
            Text(state == 'none' ? tv('HR has not set the monthly salary yet. No amount is guessed, and it is not in the team\'s total.') : tv('No payroll settings are in force for this month in HR.'), textAlign: TextAlign.center, style: tvSub(null, 13.5)),
            if (state == 'none') ...[const SizedBox(height: DS.s4), if (told.isEmpty) tvButton(tv('Tell HR'), key: 'tv-tellhr', icon: Icons.notifications_active_rounded, onTap: _tell) else Text(told, key: const Key('tv-told'), textAlign: TextAlign.center, style: tvName(14))],
            if (!cur) tvLink(tv('‹ This month'), key: 'tv-pnow', onTap: () => _to('')),
          ]),
        ),
        if (cur && hasCost(j['cost'])) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: costCard(context, j['cost'] as Map, key: const Key('tv-cost'), name: tvS(tvM(j['emp'])['name']))),
        if (days.isNotEmpty)
          tvCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tvTitle(Icons.fact_check_rounded, tv('His days are counted'), end: Text(cur ? '1 – ${tvDm(today)}' : tvMonth(mo), style: tvSub())), tvSeg([(tvN(days['present']), tvBar['g']!), (tvN(days['absent']), tvBar['r']!), (tvN(days['paid_leave']) + tvN(days['unpaid_leave']), tvBar['b']!), (tvN(days['week_off']) + tvN(days['holiday']), tvBar['s']!)]), tvLegend([(tv('Present'), tvBar['g']!, tvNum(days['present'])), (tv('Absent'), tvBar['r']!, tvNum(days['absent'])), (tv('Weekly off, holiday'), tvBar['s']!, tvNum(tvN(days['week_off']) + tvN(days['holiday']))), (tv('Payable days'), tvBar['d']!, tvNum(days['payable']))])])),
        note,
      ]);
    }
    final ap = tvM(slip?['applies']), full = slip?['full'] is Map ? slip!['full'] as Map : null, mdays = slip?['month_days'];
    final ded = <(String, Object?, bool)>[('PF', n['pf'], ap['pf'] == false), ('ESIC', n['esic'], ap['esic'] == false), ('Professional Tax', n['pt'], ap['pt'] == false), ('LWF', n['lwf'], false), ('TDS', n['tds'], false), for (final x in tvL(n['fixed'])) (tvS(x['name']), x['amount'], false), ('Advance', n['advance'], false), ('Loan', n['loan'], false), ('Other', n['other_ded'], false)].where((x) => tvN(x.$2) > 0 || x.$3).toList();
    Widget cap(String t) => Padding(padding: const EdgeInsets.only(top: DS.s2, bottom: DS.s1), child: Text(tv(t), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.link)));
    return tvTwo(widget.w, [
      tvNavy(
        key: const Key('tv-paytop'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: Text(tv('Net in hand, {0}', [cur ? '1 – ${tvDm(today)}' : '${tvMonth(mo)} ${mo.substring(0, 4)}']), style: tvSub(tvSoft, 13))), tvEst(state)]),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(flex: 3, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(tvInr(j['net']), key: const Key('tv-net'), style: tvBig(29, c: tvWhite)))),
            const SizedBox(width: DS.s2),
            Expanded(flex: 2, child: Text(mdays == null ? tv('{0} days counted for pay', [tvNum(days['payable'])]) : tv('{0} of {1} days counted for pay', [tvNum(days['payable']), mdays]), textAlign: TextAlign.end, style: tvSub(tvSoft, 12))),
          ]),
        ]),
      ),
      // (3.262.0, his approved picture 1) direct + indirect salary and the assets with him – pressed: all of it
      if (cur && hasCost(j['cost'])) Padding(padding: const EdgeInsets.only(bottom: DS.s3), child: costCard(context, j['cost'] as Map, key: const Key('tv-cost'), name: tvS(tvM(j['emp'])['name']))),
      tvCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          cap('Earned'),
          for (final x in tvL(n['parts'])) tvLine(tvS(x['name']), tvInr(x['amount'])),
          tvLine(tv('Gross'), tvInr(j['gross']), strong: true),
          cap('Deductions'),
          if (ded.isEmpty) Text(tv('Nothing is taken from the pay.'), style: tvSub()),
          for (final x in ded) tvLine(tv(x.$1), tvN(x.$2) > 0 ? '− ${tvInr(x.$2)}' : tv('Not applicable')),
          tvLine(tv('Net in hand'), tvInr(j['net']), strong: true, c: tvTone('g').$1),
          const SizedBox(height: DS.s2),
          Text('${state == 'final' ? tv('The payroll of the month is saved') : tv('Estimated – final when the payroll of the month is saved')} · ${tv('Last updated {0}', [tvAt(j['counted_at'])])}', key: const Key('tv-pay-said'), style: tvSub()),
        ]),
      ),
    ], [
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (prev != null)
            Expanded(
              child: tvCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tvMonth(tvS(prev['month'])), style: tvSub()),
                  const SizedBox(height: 3),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(const {'none', 'off'}.contains(prev['state']) ? '–' : tvInr(prev['net']), style: tvBig(17))),
                  const SizedBox(height: 6),
                  tvEst(tvS(prev['state'])),
                  if (cur && !const {'none', 'off'}.contains(prev['state'])) tvLink(tv('Open ›'), key: 'tv-pprev', onTap: () => _to(tvS(prev['month']))),
                ]),
              ),
            ),
          if (prev != null) const SizedBox(width: DS.s2 + 2),
          Expanded(
            child: cur && full != null
                ? tvCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tv('Full month'), style: tvSub()), const SizedBox(height: 3), FittedBox(fit: BoxFit.scaleDown, child: Text(tvInr(full['net']), style: tvBig(17))), const SizedBox(height: 6), Text(tv('if every day is paid'), style: tvSub())]))
                : cur
                    ? const SizedBox()
                    : tvCard(child: Center(child: tvLink(tv('‹ This month'), key: 'tv-pnow', onTap: () => _to('')))),
          ),
        ]),
      ),
      note,
    ]);
  }
}

double tvMax(Iterable<num> l) => l.fold<double>(1, (m, v) => math.max(m, v.toDouble()));
