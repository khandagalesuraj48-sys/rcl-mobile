/* MY TEAM – THE OTHER PAGES (27-12-2026, rcl-hr step 44 – pictures 02, 06, 07, 08, 10, 11, 12 and 13): today live, the sites, the departments, the team's month as a calendar, this month beside the one before,
 * the team's salary (only where the server gives it) and the reporting chain – as a list that opens and closes, or as a map. Reads only; every figure is rcl-hr's (lib/act_tv.js). */
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/ds.dart';
import '../core/report_share.dart' show shareSend;
import '../core/team_tv.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_skin.dart';
import 'attend_reqs.dart' show HrAsk;
import 'team_tv.dart';
import 'team_tv_kit.dart';
import 'team_tv_person.dart';

/* ───────── TODAY, LIVE ───────── */
class TeamTvLive extends StatefulWidget {
  const TeamTvLive({super.key, required this.ask, this.scope = const TvScope()});
  final HrAsk ask;
  final TvScope scope;
  @override
  State<TeamTvLive> createState() => _TeamTvLiveState();
}

class _TeamTvLiveState extends TvRead<TeamTvLive> {
  @override
  HrAsk get ask => widget.ask;
  @override
  Duration? get every => const Duration(seconds: 20);
  @override
  Future<Map> read() => ask({'action': 'tvLive', ...widget.scope.q});

  @override
  Widget build(BuildContext context) => TvPage(
        title: tv('Today, live'),
        sub: '${widget.scope.name}${j.isEmpty ? '' : ' · ${tvPeople(tvI(tvM(j['live'])['team']))}'}',
        actions: [tvIcon(Icons.sync_rounded, key: 'tv-refresh', tip: tv('Refresh'), onTap: load)],
        child: body((w) {
          final l = tvM(j['live']), hours = tvM(j['hours']), i = hours['in'] is List ? hours['in'] as List : const [], o = hours['out'] is List ? hours['out'] as List : const [];
          var a = 5, b = 18;
          for (var k = 0; k < 24; k++) {
            if ((k < i.length && tvN(i[k]) > 0) || (k < o.length && tvN(o[k]) > 0)) {
              a = math.min(a, k);
              b = math.max(b, k);
            }
          }
          final mx = tvMax([for (final x in i) tvN(x), for (final x in o) tvN(x)]), latest = tvL(j['latest']);
          final parts = <(String, num, Color)>[('IN', tvN(l['in']), tvOnNavy['g']!), ('OUT', tvN(l['out']), tvOnNavy['o']!), (tv('Absent'), tvN(l['absent']), tvOnNavy['r']!), (tv('Not marked'), tvN(l['not']), tvOnNavy['y']!), (tv('Leave'), tvN(l['leave']) + tvN(l['unpaid']), tvOnNavy['b']!), (tv('Off'), tvN(l['off']) + tvN(l['holiday']), tvOnNavy['s']!), if (tvN(l['miss']) > 0) (tv('Missing OUT'), tvN(l['miss']), const Color(0xFFB9C2D8))];
          return [
            tvTwo(w, [
              tvNavy(
                key: const Key('tv-livecard'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tv('Working right now'), style: tvSub(tvSoft, 13)), Text('${tvI(l['in'])}', key: const Key('tv-working'), style: tvBig(38, c: tvWhite))])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [tvLive(tv('Updated {0}', [tvAt(j['at']).split(' ').last]), c: tvOnNavy['g']), const SizedBox(height: DS.s2), Text(tv('{0} came · {1} gone', [tvI(l['present']), tvI(l['out'])]), style: tvSub(tvSoft))]),
                  ]),
                  const SizedBox(height: DS.s3 - 2),
                  tvSeg([for (final p in parts) (p.$2, p.$3)], h: 11, navy: true),
                  const SizedBox(height: DS.s3 - 2),
                  Wrap(spacing: DS.s4, runSpacing: 6, children: [for (final p in parts) Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 9, height: 9, decoration: BoxDecoration(color: p.$3, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 6), Text.rich(TextSpan(children: [TextSpan(text: '${p.$1} '), TextSpan(text: '${p.$2}', style: const TextStyle(fontWeight: FontWeight.w800, color: tvWhite))]), style: tvSub(const Color(0xFFD9E0EF)))])]),
                ]),
              ),
              tvCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  tvTitle(Icons.bar_chart_rounded, tv('Who came when'), end: tvKeys([('IN', tvTone('g').$1), ('OUT', tvTone('o').$1)])),
                  SizedBox(
                    height: 158,
                    child: Row(children: [
                      for (var k = a; k <= b; k++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.6),
                            child: Column(children: [
                              SizedBox(height: 86, child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [if (k < i.length && tvN(i[k]) > 0) FittedBox(fit: BoxFit.scaleDown, child: Text('${tvI(i[k])}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: tvTone('g').$1))), Container(height: k < i.length ? math.max(tvN(i[k]) > 0 ? 3 : 0, tvN(i[k]) / mx * 66) : 0, decoration: const BoxDecoration(gradient: tvGreenBar, borderRadius: BorderRadius.vertical(top: Radius.circular(5))))])),
                              Container(height: 1, color: sk.line),
                              SizedBox(height: 50, child: Column(children: [Container(height: k < o.length ? math.max(tvN(o[k]) > 0 ? 3 : 0, tvN(o[k]) / mx * 32) : 0, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF0914B), Color(0xFFC2570C)]), borderRadius: BorderRadius.vertical(bottom: Radius.circular(5)))), if (k < o.length && tvN(o[k]) > 0) FittedBox(fit: BoxFit.scaleDown, child: Text('${tvI(o[k])}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: tvTone('o').$1)))])),
                              Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text('$k'.padLeft(2, '0'), style: tvSub(sk.faint, 11)))),
                            ]),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ], [
              tvSection(tv('Latest'), more: tv('See all ›'), key: 'tv-seeall', onTap: () => tvGo<void>(context, TeamTvList(ask: ask, scope: widget.scope, group: 'in'))),
              tvCard(
                key: const Key('tv-feed'),
                pad: EdgeInsets.zero,
                child: Column(children: [
                  if (latest.isEmpty) tvEmpty(tv('Nobody has marked IN yet.')),
                  for (final (n, p) in latest.indexed) _one(p, n == 0),
                ]),
              ),
            ]),
          ];
        }),
      );

  Widget _one(Map p, bool first) {
    final out = p['kind'] == 'out', tone = out ? 'o' : 'g', ago = tvI(p['ago']), pl = tvPlace(tvS(p['place']));
    return tvRow(
      key: Key('tv-l-${p['code']}-${p['kind']}'),
      first: first,
      onTap: () => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name']))),
      lead: tvShot(context, {...p, '${p['kind']}_photo': p['shot'], '${p['kind']}': p['at']}, out ? 'out' : 'in', size: 50, day: tvS(j['today'])),
      name: tvS(p['name']),
      lines: [Text(tvId(p, site: true), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub()), if (pl.isNotEmpty) tvPlaceLine(pl, bad: p['outside'] == true)],
      end: [Text(tvS(p['at']), style: tvBig(16, c: tvTone(tone).$1)), Text('${out ? 'OUT' : 'IN'} · ${p['wait'] == true ? tv('waits') : ago < 1 ? tv('just now') : ago < 60 ? tv('{0} min ago', [ago]) : tv('{0} h ago', [ago ~/ 60])}', style: tvSub())],
    );
  }
}

/* ───────── SITES ───────── */
class TeamTvSites extends StatefulWidget {
  const TeamTvSites({super.key, required this.ask, this.loose = false});
  final HrAsk ask;

  /// opened for the people without a reporting person: they stand on top
  final bool loose;
  @override
  State<TeamTvSites> createState() => _TeamTvSitesState();
}

class _TeamTvSitesState extends TvRead<TeamTvSites> {
  bool byPct = false;
  @override
  HrAsk get ask => widget.ask;
  @override
  Duration? get every => const Duration(seconds: 45);
  @override
  Future<Map> read() => ask({'action': 'tvSites'});

  @override
  Widget build(BuildContext context) => TvPage(
        title: tv('Sites'),
        sub: j.isEmpty ? '' : '${tvDay(tvS(j['today']))} · ${tvL(j['rows']).length == 1 ? tv('1 site') : tv('{0} sites', [tvL(j['rows']).length])}',
        actions: [if (tvL(j['rows']).length > 1) tvIcon(Icons.swap_vert_rounded, key: 'tv-sort', tip: tv('Sort'), onTap: () => setState(() => byPct = !byPct))],
        child: body((w) {
          final rows = [...tvL(j['rows'])], loose = tvL(j['loose']), today = tvS(j['today']);
          if (byPct) rows.sort((a, b) => tvN(a['pct'] ?? 101).compareTo(tvN(b['pct'] ?? 101)));
          final lo = loose.isEmpty
              ? const SizedBox()
              : tvCard(
                  key: const Key('tv-loose-list'),
                  goldTop: true,
                  pad: EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(
                      padding: const EdgeInsets.all(DS.s3),
                      child: Row(children: [
                        Container(width: 40, height: 40, decoration: BoxDecoration(color: tvTone('r').$2, borderRadius: BorderRadius.circular(13)), child: Icon(Icons.person_search_rounded, size: 21, color: tvTone('r').$1)),
                        const SizedBox(width: DS.s3 - 1),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tv('{0} without a reporting person', [tvPeople(loose.length)]), style: tvName()), Text(tv('Set it on the HR web: Employees › his page › Reporting.'), style: tvSub())])),
                      ]),
                    ),
                    for (final p in loose) tvRow(key: Key('tv-lo-${p['code']}'), lead: tvFace(p), name: tvS(p['name']), lines: [Text([tvS(p['code']), tvS(p['designation']), tvS(p['site_name'])].where((x) => x.isNotEmpty).join(' · '), style: tvSub())], onTap: tvS(p['id']).isEmpty ? null : () => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name'])))),
                  ]),
                );
          final cards = [for (final z in rows) tvSiteCard(context, ask, z, today)];
          return [
            if (widget.loose) lo,
            tvTwo(w, w < 720 ? cards : [for (var i = 0; i < cards.length; i += 2) cards[i]], w < 720 ? const [] : [for (var i = 1; i < cards.length; i += 2) cards[i]]),
            if (!widget.loose) lo,
          ];
        }),
      );
}

/* ───────── DEPARTMENTS ───────── */
class TeamTvDepts extends StatefulWidget {
  const TeamTvDepts({super.key, required this.ask, this.scope = const TvScope(), this.of});
  final HrAsk ask;
  final TvScope scope;

  /// the site it was opened from (its head stands on top)
  final Map? of;
  @override
  State<TeamTvDepts> createState() => _TeamTvDeptsState();
}

class _TeamTvDeptsState extends TvRead<TeamTvDepts> {
  String by = '';
  @override
  HrAsk get ask => widget.ask;
  @override
  Duration? get every => const Duration(seconds: 45);
  @override
  Future<Map> read() => ask({'action': 'tvDepts', ...widget.scope.q});

  @override
  Widget build(BuildContext context) {
    final z = widget.of, rows = tvL(j['rows']), total = rows.any((d) => d['pay'] is Map), pay = total && by != 'm';
    return TvPage(
      title: z != null ? tvS(z['name']) : tv('Departments'),
      sub: z != null ? '${tv('All my sites')} › ${z['name']}' : '${widget.scope.name}${j.isEmpty ? '' : ' · ${rows.length == 1 ? tv('1 department') : tv('{0} departments', [rows.length])}'}',
      actions: [tvIcon(Icons.search_rounded, key: 'tv-search', tip: tv('Search'), onTap: () => tvGo<void>(context, TeamTvSearch(ask: ask, scope: widget.scope)))],
      child: body((w) {
        num v(Map d) => pay ? tvN(tvM(d['pay'])['gross']) : tvN(d['team']);
        final l = [...rows]..sort((a, b) => v(b).compareTo(v(a))), sum = l.fold<num>(0, (n, d) => n + v(d)), head = z?['head'] is Map ? z!['head'] as Map : null, none = l.fold<int>(0, (n, d) => n + tvI(tvM(d['pay'])['none']));
        final md = [for (final d in l) if (tvN(tvM(d['pay'])['man_day']) > 0) d]..sort((a, b) => tvN(tvM(b['pay'])['man_day']).compareTo(tvN(tvM(a['pay'])['man_day'])));
        String nm(Map d) => tvS(d['name']).isEmpty ? tv('No department') : tvS(d['name']);
        return [
          if (z != null)
            tvNavy(
              key: const Key('tv-sitehead'),
              onTap: () => tvGo<void>(context, TeamTvHome(ask: ask, scope: widget.scope)),
              child: Row(children: [
                tvFace({'name': head != null ? head['name'] : z['name']}, size: 50),
                const SizedBox(width: DS.s3),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(head != null ? tv('Site head') : tv('Site head not set'), style: tvSub(tvSoft)), Text(tvS(head != null ? head['name'] : z['name']), style: tvBig(16.5, c: tvWhite)), Text('${tvPeople(tvI(z['team']))} · ${tv('{0} present', [tvI(z['present'])])}', style: tvSub(tvSoft)), const SizedBox(height: 4), Text('${tv('Open the site')} ›', key: const Key('tv-opensite'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tvGold))])),
                tvPct(z['pct'], navy: true, size: 56),
              ]),
            ),
          if (total) tvSwitch([('p', tv('Salary')), ('m', tv('Manpower'))], pay ? 'p' : 'm', (k) => setState(() => by = k), key: 'tv-by'),
          tvTwo(w, [
            if (sum > 0)
              tvCard(
                key: const Key('tv-share'),
                child: Column(children: [
                  if (pay) tvTitle(Icons.payments_rounded, tv('{0} so far', [tvMonth(tvS(j['today']))]), end: tvEst('estimated')),
                  Row(children: [
                    TvRing(parts: [for (final (i, d) in l.indexed) (v(d), tvShare(i))], size: math.min(148, w * .4), width: 22, child: Column(mainAxisSize: MainAxisSize.min, children: [Text(pay ? tv('Earned') : tv('People'), style: tvSub()), Text(pay ? '₹ ${tvLakh(sum)} L' : tvNum(sum), style: tvBig(17))])),
                    const SizedBox(width: DS.s4),
                    Expanded(child: Column(children: [for (final (i, d) in l.take(8).indexed) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Container(width: 9, height: 9, decoration: BoxDecoration(color: tvShare(i), borderRadius: BorderRadius.circular(3))), const SizedBox(width: 7), Expanded(child: Text(nm(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub())), Text('${(v(d) / sum * 100).round()}%', style: tvName(12.5))]))])),
                  ]),
                ]),
              ),
            if (pay && md.length > 1) tvCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tvTitle(Icons.auto_graph_rounded, tv('Cost of one man-day')), Text('${tv('Highest')}: ${nm(md.first)} ${tvInr(tvM(md.first['pay'])['man_day'])} · ${tv('Lowest')}: ${nm(md.last)} ${tvInr(tvM(md.last['pay'])['man_day'])}', style: tvSub())])),
          ], [
            tvCard(
              key: const Key('tv-deptlist'),
              pad: EdgeInsets.zero,
              child: Column(children: [
                if (l.isEmpty) tvEmpty(tv('Nobody.')),
                for (final (i, d) in l.indexed)
                  tvRow(
                    key: Key('tv-d-${d['id']}'),
                    first: i == 0,
                    onTap: () => tvGo<void>(context, TeamTvDept(ask: ask, scope: widget.scope, id: tvS(d['id']), name: nm(d))),
                    lead: Container(width: 5, height: 40, decoration: BoxDecoration(color: tvShare(i), borderRadius: BorderRadius.circular(3))),
                    name: nm(d),
                    lines: [Text('${tv('{0} of {1} present', [tvI(d['present']), tvI(d['team'])])}${d['month'] is Map ? ' · ${tv('{0} a day', [tvNum(tvM(d['month'])['manpower'])])}' : ''}', style: tvSub())],
                    end: pay && d['pay'] is Map
                        ? [Text(tvAmount(d['pay'] as Map), style: tvBig(15)), if (tvN(tvM(d['pay'])['man_day']) > 0) Text(tv('{0} a man-day', [tvInr(tvM(d['pay'])['man_day'])]), style: tvSub(null, 11.5))]
                        : [Text(tvM(d['month'])['pct'] == null ? '–' : '${tvNum(tvM(d['month'])['pct'])}%', style: tvBig(15)), Text(tv('this month'), style: tvSub(null, 11.5))],
                  ),
                if (l.length > 1)
                  Container(
                    color: sk.blank,
                    padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s3 - 1),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tv('Total'), style: tvName()), Text(tv('{0} of {1} present', [l.fold<int>(0, (n, d) => n + tvI(d['present'])), l.fold<int>(0, (n, d) => n + tvI(d['team']))]), style: tvSub())])),
                      if (pay) Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(tvInr(sum), key: const Key('tv-dept-sum'), style: tvBig(15.5)), if (none > 0) Text('$none · ${tv('Not configured')}', style: tvSub(sk.link))]),
                    ]),
                  ),
              ]),
            ),
            Text(tv('Last updated {0}', [tvAt(j['counted_at'])]), style: tvSub()),
          ]),
        ];
      }),
    );
  }
}

Color tvShare(int i) {
  final c = tvColors[i % tvColors.length];
  return sk.dark && i % tvColors.length == 0 ? const Color(0xFF6C86C9) : c;
}

/// ONE DEPARTMENT
class TeamTvDept extends StatefulWidget {
  const TeamTvDept({super.key, required this.ask, this.scope = const TvScope(), required this.id, required this.name});
  final HrAsk ask;
  final TvScope scope;
  final String id, name;
  @override
  State<TeamTvDept> createState() => _TeamTvDeptState();
}

class _TeamTvDeptState extends TvRead<TeamTvDept> {
  Map<String, Map> _amt = const {};
  @override
  HrAsk get ask => widget.ask;
  @override
  Duration? get every => const Duration(seconds: 60);
  bool _asked = false;

  @override
  Future<Map> read() async {
    final q = {...widget.scope.q, 'depts': [widget.id]}, a = await Future.wait([ask({'action': 'tvDepts', ...q}), ask({'action': 'tvPeople', ...q, 'group': 'all', 'limit': 60, 'sort': 'team'})]), d = tvL(a[0]['rows']).where((x) => tvS(x['id']) == widget.id).firstOrNull;
    // (the people's own amounts: only where the server gives the money at all, once – each asking is written in the Activity)
    if (!_asked && d?['pay'] is Map) {
      _asked = true;
      ask({'action': 'tvPay', ...q, 'limit': 60}).then((r) {
        if (mounted) setState(() => _amt = {for (final p in tvL(r['people'])) if (p['now'] is Map) tvS(p['code']): p['now'] as Map});
      }, onError: (_) {});
    }
    return {...a[1], 'd': d, 'counted_at': a[0]['counted_at']};
  }

  @override
  Widget build(BuildContext context) => TvPage(
        title: widget.name,
        sub: '${widget.scope.name} › ${tv('Departments')}',
        child: body((w) {
          final d = j['d'] is Map ? j['d'] as Map : null;
          if (d == null) return [tvCard(child: tvEmpty(tv('Nobody.')))];
          final m = tvM(d['month']), pay = d['pay'] is Map ? d['pay'] as Map : null, prev = tvM(d['prev']), rows = tvL(j['rows']), bosses = rows.where((p) => tvI(p['team']) > 0).toList(), per = m['per'] is List ? (m['per'] as List).whereType<List>().toList() : const <List>[], mx = tvMax([for (final p in per) tvN(p[1])]), today = tvS(j['today']);
          return [
            tvTwo(w, [
              tvNavy(
                key: const Key('tv-dephero'),
                child: Row(children: [
                  TvRing(parts: [for (final p in tvParts(d)) (p.$1, tvOnNavy[p.$2]!)], size: 98, width: 12, track: const Color(0x1CFFFFFF), child: Column(mainAxisSize: MainAxisSize.min, children: [Text('${tvI(d['present'])}', style: tvBig(23, c: tvWhite)), Text(tv('present'), style: tvSub(tvSoft))])),
                  const SizedBox(width: DS.s4),
                  Expanded(
                    child: pay != null
                        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(tv('Earned, 1 – {0}', [tvDm(today)]), style: tvSub(tvSoft)),
                            FittedBox(fit: BoxFit.scaleDown, child: Text(tvAmount(pay), style: tvBig(23, c: tvGold))),
                            const SizedBox(height: 4),
                            tvEst(tvS(pay['state']), hidden: pay['hidden'] == true),
                            const SizedBox(height: 5),
                            Text('${tvPeople(tvI(d['team']))}${prev.isNotEmpty && prev['state'] != 'off' ? tv(' · the month before {0}', [tvInr(prev['gross'])]) : ''}', style: tvSub(tvSoft)),
                          ])
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${tvI(d['team'])}', style: tvBig(28, c: tvGold)), Text('${tv('people')}${m['pct'] == null ? '' : ' · ${tvNum(m['pct'])} % ${tv('this month')}'}', style: tvSub(tvSoft))]),
                  ),
                ]),
              ),
            ], [
              tvCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  tvTitle(Icons.groups_rounded, tv('Manpower each day'), end: Text(m.isEmpty ? '' : tv('average {0}', [tvNum(m['manpower'])]), style: tvSub())),
                  SizedBox(height: 82, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (final (i, p) in per.indexed) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 1.4), child: Container(height: math.max(3, tvN(p[1]) / mx * 82), decoration: BoxDecoration(gradient: i == per.length - 1 ? tvGoldBar : sk.dark ? tvFlat(const Color(0xFF6C86C9)) : tvNavyBar, borderRadius: BorderRadius.circular(4)))))])),
                  const SizedBox(height: 5),
                  Row(children: [Text('1', style: tvSub(sk.faint, 11.5)), const Spacer(), Text(tvDm(today), style: tvSub(sk.faint, 11.5))]),
                ]),
              ),
            ]),
            if (bosses.isNotEmpty) ...[
              tvSection(tv('Reporting managers'), more: '${bosses.length}'),
              tvCard(pad: EdgeInsets.zero, child: Column(children: [for (final (i, p) in bosses.indexed) tvBoss(p, first: i == 0, onTap: () => tvGo<void>(context, TeamTvHome(ask: ask, scope: TvScope(boss: tvS(p['id']), bossName: tvS(p['name'])))))])),
            ],
            tvSection(tv('Employees'), more: tv('All {0}', [tvI(j['total'])]), key: 'tv-dall', onTap: () => tvGo<void>(context, TeamTvList(ask: ask, scope: widget.scope.copy(depts: [widget.id]), group: 'all'))),
            tvCard(
              key: const Key('tv-deppeople'),
              pad: EdgeInsets.zero,
              child: Column(children: [
                for (final (i, p) in rows.indexed)
                  if (_amt[tvS(p['code'])] case final Map a)
                    tvPerson(p, first: i == 0, onTap: () => _open(p), end: [a['state'] == 'none' ? tvEst('none') : Text(tvAmount(a), style: tvBig(15)), Text(tvS(p['in']).isEmpty ? tvState(tvS(p['k'])).$1 : tvS(p['out']).isEmpty ? 'IN ${p['in']}' : 'OUT ${p['out']}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: tvTone(tvState(tvS(p['k'])).$2).$1, height: 1.35))])
                  else
                    tvPerson(p, first: i == 0, onTap: () => _open(p)),
              ]),
            ),
          ];
        }),
      );

  void _open(Map p) => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name'])));
}

/* ───────── THIS MONTH BESIDE THE ONE BEFORE ───────── */
/// [word, key, what stands after it, ÷, which way is better: 1 more · -1 fewer · 0 neither] – the web's own list
const _cmp = <(String, String, String, int, int)>[
  ('Attendance', 'pct', ' %', 1, 1),
  ('Present days', 'present', '', 1, 1),
  ('Absent days', 'absent', '', 1, -1),
  ('Payable days', 'payable', '', 1, 1),
  ('Average manpower', 'manpower', '', 1, 1),
  ('Paid leave', 'paid_leave', '', 1, 0),
  ('Unpaid leave', 'unpaid_leave', '', 1, -1),
  ('Late coming', 'late', '', 1, -1),
  ('Early going', 'early', '', 1, -1),
  ('Missing OUT', 'missing_out', '', 1, -1),
  ('Outside location', 'outside', '', 1, -1),
  ('Working hours', 'work_min', ' h', 60, 0),
  ('Extra hours', 'extra_min', ' h', 60, 0),
];

class TeamTvCompare extends StatefulWidget {
  const TeamTvCompare({super.key, required this.ask, this.scope = const TvScope()});
  final HrAsk ask;
  final TvScope scope;
  @override
  State<TeamTvCompare> createState() => _TeamTvCompareState();
}

class _TeamTvCompareState extends TvRead<TeamTvCompare> {
  bool full = false;
  @override
  HrAsk get ask => widget.ask;
  @override
  Future<Map> read() => ask({'action': 'tvCompare', ...widget.scope.q, 'full': full});

  /// [word, this month, the month before, the change, its tone]
  List<(String, String, String, String, String)> get _rows {
    final a = tvM(j['now']), b = tvM(j['was']);
    return [
      for (final x in _cmp)
        () {
          num v(Map m) => x.$4 > 1 ? (tvN(m[x.$2]) / x.$4).round() : tvN(m[x.$2]);
          final d = ((v(a) - v(b)) * 10).round() / 10;
          return (tv(x.$1), '${tvNum(v(a))}${x.$3}', '${tvNum(v(b))}${x.$3}', '${d > 0 ? '+' : d < 0 ? '−' : ''}${tvNum(d.abs())}${x.$3}', d == 0 || x.$5 == 0 ? 's' : d * x.$5 > 0 ? 'g' : 'r');
        }(),
    ];
  }

  void _share() {
    final a = tvM(j['now']), b = tvM(j['was']), n = tvI(j['days']), when = full ? '' : ' (1 – $n)';
    shareSend(null, ['*${tv('My team')} – ${widget.scope.name}*', '${tvMonth(tvS(a['month']))} / ${tvMonth(tvS(b['month']))}$when', '', for (final r in _rows) '${r.$1}: ${r.$2} / ${r.$3} (${r.$4})', '', tv('Last updated {0}', [tvAt(a['counted_at'])])].join('\n'), tv('Compare months'));
  }

  @override
  Widget build(BuildContext context) => TvPage(
        title: tv('Compare months'),
        sub: '${widget.scope.name}${j.isEmpty ? '' : full ? tv(' · whole months') : tv(' · same days: 1 – {0}', [tvI(j['days'])])}',
        actions: [if (j.isNotEmpty) tvIcon(Icons.share_rounded, key: 'tv-share', tip: tv('Share'), onTap: _share)],
        child: body((w) {
          final a = tvM(j['now']), b = tvM(j['was']), wait = tvI(j['waiting']), up = a['pct'] != null && b['pct'] != null && wait == 0 ? ((tvN(a['pct']) - tvN(b['pct'])) * 10).round() / 10 : null, days = tvI(j['days']), pa = a['per'] is List ? a['per'] as List : const [], pb = b['per'] is List ? b['per'] as List : const [], pay = j['pay'] is Map ? j['pay'] as Map : null;
          num sum(List l, int f, int t) => l.whereType<List>().where((p) => tvN(p[0]) >= f && tvN(p[0]) <= t).fold<num>(0, (n, p) => n + tvN(p[1]));
          final wk = [for (final r in const [(1, 7), (8, 14), (15, 21), (22, 31)]) (r, sum(pa, r.$1, r.$2), sum(pb, r.$1, r.$2))].where((x) => x.$2 > 0 || x.$3 > 0).toList(), mx = tvMax([for (final x in wk) ...[x.$2, x.$3]]);
          Widget side(Map m, Color c, double size, bool right) => Expanded(child: Column(crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [Text('${full ? '' : '1 – $days '}${tvMonth(tvS(m['month']))}', style: tvSub(tvSoft)), Text(m['pct'] == null ? '–' : '${tvNum(m['pct'])}%', style: tvBig(size, c: c))]));
          Widget who(List<Map> l, String tone) => tvCard(pad: EdgeInsets.zero, child: Column(children: [if (l.isEmpty) tvEmpty(tv('Nobody.')), for (final (i, p) in l.indexed) tvRow(first: i == 0, onTap: () => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name']), tab: 'a')), lead: tvFace(p), name: tvS(p['name']), lines: [Text(tvId(p), style: tvSub())], end: [Text('${tvN(p['diff']) > 0 ? '+' : '−'}${tvNum(tvN(p['diff']).abs())}', style: tvBig(16, c: tvTone(tone).$1)), Text(tvDays(p['now']), style: tvSub())])]));
          return [
            tvSwitch([('0', tv('Same days')), ('1', tv('Full month'))], full ? '1' : '0', (k) {
              setState(() => full = k == '1');
              load(fresh: true);
            }, key: 'tv-cmp'),
            if (wait > 0) tvNote(tvCounting(wait), key: 'tv-counting', icon: Icons.schedule_rounded),
            tvTwo(w, [
              tvNavy(
                child: Row(children: [
                  side(a, tvGold, 26, false),
                  if (up != null) Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: (up >= 0 ? tvOnNavy['g']! : tvOnNavy['r']!).withValues(alpha: .18), borderRadius: BorderRadius.circular(14)), child: Column(children: [Text.rich(TextSpan(children: [tvUp(up >= 0, up >= 0 ? const Color(0xFF7BE3B2) : const Color(0xFFFFB3A6), 20), TextSpan(text: tvNum(up.abs()))]), key: const Key('tv-up'), style: tvBig(15.5, c: up >= 0 ? const Color(0xFF7BE3B2) : const Color(0xFFFFB3A6))), Text(tv(up >= 0 ? 'better' : 'lower'), style: tvSub(tvSoft, 11.5))])),
                  side(b, tvWhite, 21, true),
                ]),
              ),
              tvCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tvTitle(Icons.auto_graph_rounded, tv('People present each day'), end: tvKeys([(tvMon(tvS(a['month'])), tvTone('g').$1), (tvMon(tvS(b['month'])), sk.faint)])), TvLines(now: pa, was: pb, days: full ? 31 : math.max(2, days))])),
              tvCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  tvTitle(Icons.bar_chart_rounded, tv('Present days, week by week')),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    for (final (i, x) in wk.indexed)
                      Expanded(child: Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : DS.s4), child: Column(children: [tvBars([(x.$2 / mx, tvGreenBar, tvNum(x.$2), ''), (x.$3 / mx, tvFlat(sk.dark ? sk.line : const Color(0xFFC9D0DF)), tvNum(x.$3), '')], h: 88, gap: 5), Text('${x.$1.$1}–${x.$1.$2 == 31 && !full ? math.max(22, days) : x.$1.$2}', style: tvSub(null, 12))]))),
                  ]),
                ]),
              ),
              if (pay != null) tvCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tvTitle(Icons.payments_rounded, tv('Salary cost')), for (final x in [(a, tvM(pay['now'])), (b, tvM(pay['was']))]) tvLine(tvMonth(tvS(x.$1['month'])), '', right: Row(mainAxisSize: MainAxisSize.min, children: [tvEst(tvS(x.$2['state']), hidden: x.$2['hidden'] == true), const SizedBox(width: DS.s2), Text(tvAmount(x.$2), style: tvBig(14.5))]))])),
            ], [
              tvCard(
                key: const Key('tv-cmptable'),
                pad: EdgeInsets.zero,
                child: Column(children: [
                  Container(color: sk.blank, padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s2 + 2), child: Row(children: [const Expanded(flex: 5, child: SizedBox()), for (final t in [tvMon(tvS(a['month'])), tvMon(tvS(b['month'])), tv('Change')]) Expanded(flex: 3, child: Text(t, textAlign: TextAlign.end, style: tvName(12.5).copyWith(color: sk.muted)))])),
                  for (final r in _rows)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2, vertical: DS.s2 + 2),
                      decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
                      child: Row(children: [
                        Expanded(flex: 5, child: Text(r.$1, style: tvName(13))),
                        Expanded(flex: 3, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(r.$2, style: tvBig(13.5)))),
                        Expanded(flex: 3, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(r.$3, style: tvSub(null, 13)))),
                        Expanded(flex: 3, child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: tvMark(r.$4, r.$5)))),
                      ]),
                    ),
                ]),
              ),
              tvSection(tv('Improved most')),
              who(tvL(j['up']), 'g'),
              tvSection(tv('Needs a talk')),
              who(tvL(j['down']), 'r'),
              Text(tv('Last updated {0}', [tvAt(a['counted_at'])]), style: tvSub()),
            ]),
          ];
        }),
      );
}

/* ───────── THE TEAM'S MONTH: how many came each day ───────── */
class TeamTvCal extends StatefulWidget {
  const TeamTvCal({super.key, required this.ask, this.scope = const TvScope()});
  final HrAsk ask;
  final TvScope scope;
  @override
  State<TeamTvCal> createState() => _TeamTvCalState();
}

class _TeamTvCalState extends TvRead<TeamTvCal> {
  bool before = false;
  int pick = 0;
  @override
  HrAsk get ask => widget.ask;
  @override
  Future<Map> read() => ask({'action': 'tvCompare', ...widget.scope.q, 'full': true});

  @override
  Widget build(BuildContext context) => TvPage(
        title: tv('Team calendar'),
        sub: '${widget.scope.name}${j.isEmpty ? '' : ' · ${tvPeople(tvI(tvM(j['now'])['people']))}'}',
        child: body(rows: 6, (w) {
          final m = tvM(before ? j['was'] : j['now']), mo = tvS(m['month']), today = tvS(j['today']), wait = tvI(j['waiting']), per = m['per'] is List ? (m['per'] as List).whereType<List>().toList() : const <List>[], by = {for (final p in per) tvI(p[0]): p}, v = [for (final p in per) tvI(p[1])], hi = v.isEmpty ? 0 : v.reduce(math.max), lo = v.isEmpty ? 0 : v.reduce(math.min);
          String first(int n) {
            final p = per.where((x) => tvI(x[1]) == n).firstOrNull;
            return p == null ? '' : ' · ${tvI(p[0])} ${tvMon(mo)}';
          }

          String two(int d) => '$mo-${'$d'.padLeft(2, '0')}';
          final d = by[pick];
          Widget box(String n, String t, String tone) => Expanded(child: tvCard(pad: const EdgeInsets.fromLTRB(DS.s3 - 1, DS.s3 - 1, DS.s1, DS.s3 - 1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n, style: tvBig(18.5, c: tone.isEmpty ? null : tvTone(tone).$1)), Text(t, maxLines: 2, style: tvSub(null, 11.5))])));
          return [
            if (wait > 0) tvNote(tvCounting(wait), key: 'tv-counting', icon: Icons.schedule_rounded),
            tvTwo(w, [
              tvCard(
                key: const Key('tv-teamcal'),
                pad: const EdgeInsets.fromLTRB(DS.s3 - 2, DS.s1, DS.s3 - 2, DS.s3),
                child: Column(children: [
                  tvMonthHead(mo, before: !before, after: before, go: (k) => setState(() {
                        before = k < 0;
                        pick = 0;
                      })),
                  tvGrid(mo, (n) {
                    final p = by[n];
                    if (p == null) return Center(child: Text('$n', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sk.faint)));
                    final k = hi > lo ? (tvN(p[1]) - lo) / (hi - lo) : 1.0, deep = .16 + .84 * k * k, dark = deep > .55 || sk.dark;
                    return Semantics(
                      button: true,
                      label: '$n ${tvMonth(mo)}',
                      child: GestureDetector(
                        key: Key('tv-tc-$n'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => pick = n),
                        child: Container(
                          decoration: BoxDecoration(color: Color.lerp(sk.card, const Color(0xFF0B7A45), deep), borderRadius: BorderRadius.circular(12), border: n == pick || (pick == 0 && two(n) == today) ? Border.all(color: const Color(0xFFC9922A), width: 2.2) : null),
                          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [Text('$n', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: dark ? Colors.white70 : sk.muted, height: 1.15)), Text('${tvI(p[1])}', style: tvBig(15, c: dark ? Colors.white : sk.ink))]))),
                        ),
                      ),
                    );
                  }, h: 52),
                  const SizedBox(height: DS.s1),
                  Row(children: [Text(tv('Few'), style: tvSub()), const SizedBox(width: DS.s2), Expanded(child: Container(height: 8, decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), gradient: LinearGradient(colors: [Color.lerp(sk.card, const Color(0xFF0B7A45), .16)!, const Color(0xFF0B7A45)])))), const SizedBox(width: DS.s2), Text(tv('Many'), style: tvSub())]),
                ]),
              ),
            ], [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [box(tvNum(m['manpower']), tv('Average a day'), ''), const SizedBox(width: DS.s2), box('$hi', '${tv('Highest')}${first(hi)}', 'g'), const SizedBox(width: DS.s2), box('$lo', '${tv('Lowest')}${first(lo)}', 'r')]),
              Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, DS.s3 - 2), child: Text(tv('An IN that waits for approval is not in these numbers until it is approved.'), style: tvSub())),
              if (d == null)
                tvNote(tv('Press a day – that day opens.'), icon: Icons.touch_app_rounded)
              else
                tvCard(
                  key: const Key('tv-tcday'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    tvTitle(Icons.event_rounded, tvDay(two(pick)), end: tvLink('${tv('Open the day')} ›', key: 'tv-openday', onTap: () => tvGo<void>(context, TeamTvHome(ask: ask, scope: widget.scope, day: two(pick) == today ? '' : two(pick))))),
                    tvSeg([(tvN(d[1]), tvBar['g']!), (d.length > 2 ? tvN(d[2]) : 0, tvBar['r']!), (d.length > 3 ? tvN(d[3]) : 0, tvBar['b']!), (d.length > 4 ? tvN(d[4]) : 0, tvBar['s']!)]),
                    tvLegend([(tv('Present'), tvBar['g']!, tvNum(d[1])), (tv('Absent'), tvBar['r']!, d.length > 2 ? tvNum(d[2]) : '–'), (tv('Leave'), tvBar['b']!, d.length > 3 ? tvNum(d[3]) : '–'), (tv('Off'), tvBar['s']!, d.length > 4 ? tvNum(d[4]) : '–')]),
                  ]),
                ),
              Text(tv('Last updated {0}', [tvAt(m['counted_at'])]), style: tvSub()),
            ]),
          ];
        }),
      );
}

/* ───────── THE TEAM'S SALARY (only with "Team Salary Total"; the people's amounts with "Individual Employee Salary") ───────── */
class TeamTvPay extends StatefulWidget {
  const TeamTvPay({super.key, required this.ask, this.scope = const TvScope()});
  final HrAsk ask;
  final TvScope scope;
  @override
  State<TeamTvPay> createState() => _TeamTvPayState();
}

class _TeamTvPayState extends TvRead<TeamTvPay> {
  String sort = '', only = '', q = '';
  List<Map> people = [];
  bool more = false, allDepts = false;
  final c = TextEditingController();
  @override
  HrAsk get ask => widget.ask;

  Map<String, dynamic> _q(int off) => {'action': 'tvPay', ...widget.scope.q, if (sort.isNotEmpty) 'sort': sort, if (only.isNotEmpty) 'only': only, if (q.isNotEmpty) 'q': q, 'offset': off, 'limit': 40};
  @override
  Future<Map> read() async {
    final r = await ask(_q(0));
    people = tvL(r['people']);
    return r;
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _set({String? s, String? o, String? t}) {
    setState(() {
      sort = s ?? sort;
      only = o ?? only;
      q = t ?? q;
    });
    load();
  }

  Future<void> _next() async {
    if (more) return;
    setState(() => more = true);
    try {
      final r = await ask(_q(people.length));
      if (mounted) setState(() => people = [...people, ...tvL(r['people'])]);
    } catch (_) {/* pressed again */}
    if (mounted) setState(() => more = false);
  }

  @override
  Widget build(BuildContext context) => TvPage(
        title: tv('Team salary'),
        sub: '${widget.scope.name}${j.isEmpty ? '' : ' · ${tvPeople(tvI(tvM(j['now'])['people']) + tvI(tvM(j['now'])['none']))}'}',
        child: body((w) {
          final n = tvM(j['now']), b = tvM(j['was']), today = tvS(j['today']), d = tvDayNo(today), full = tvN(j['full']), none = tvI(n['none']), wait = tvI(j['waiting']), mx = tvMax([tvN(n['gross']), tvN(b['gross']), full]), mo = tvS(j['month']), pm = tvS(j['prev']), depts = tvL(j['depts']), sites = tvL(j['sites']), person = tvM(j['can'])['person'] == true;
          Widget cell(String t, num v) => Expanded(child: Container(padding: const EdgeInsets.fromLTRB(DS.s2 + 2, DS.s2, DS.s1, DS.s2), decoration: BoxDecoration(color: const Color(0x1FFFFFFF), borderRadius: BorderRadius.circular(13)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tv(t), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub(tvSoft, 11.5)), FittedBox(fit: BoxFit.scaleDown, child: Text(tvInr(v), style: tvBig(13.5, c: tvWhite)))])));
          Widget list(List<Map> l, IconData i, String t, void Function(Map) go, {bool cut = false, String key = ''}) {
            final top = tvMax([for (final x in l) tvN(tvM(x['now'])['gross'])]), s = cut && !allDepts ? l.take(6).toList() : l;
            return tvCard(
              key: Key(key),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                tvTitle(i, t, end: cut && l.length > 6 ? tvLink(allDepts ? '−' : tv('All {0}', [l.length]), key: 'tv-pdall', onTap: () => setState(() => allDepts = !allDepts)) : Text('${l.length}', style: tvSub())),
                for (final (k, x) in s.indexed)
                  InkWell(
                    onTap: () => go(x),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: tvS(x['name']).isEmpty ? tv('No department') : tvS(x['name']), style: tvName(13.5)), TextSpan(text: '  ${tvI(x['people'])}')]), style: tvSub())), Text(tvN(tvM(x['now'])['gross']) > 0 ? tvInr(tvM(x['now'])['gross']) : '–', style: tvBig(14))]),
                        const SizedBox(height: 5),
                        tvSeg([(tvN(tvM(x['now'])['gross']), tvShare(k)), (math.max(0, top - tvN(tvM(x['now'])['gross'])), Colors.transparent)], h: 7),
                      ]),
                    ),
                  ),
              ]),
            );
          }

          return [
            if (wait > 0) tvNote(tvCounting(wait), key: 'tv-counting', icon: Icons.schedule_rounded),
            tvTwo(w, [
              tvNavy(
                key: const Key('tv-paycard'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [Expanded(child: Text(tv('Earned, 1 – {0}', ['$d ${tvMonth(mo)}']), style: tvSub(tvSoft, 13))), tvEst(tvS(n['state']), hidden: n['hidden'] == true)]),
                  const SizedBox(height: 3),
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(tvAmount(n), key: const Key('tv-pay-total'), style: tvBig(30, c: tvWhite))),
                  const SizedBox(height: DS.s3 - 1),
                  Row(children: [cell('Deductions', tvN(n['deductions'])), const SizedBox(width: DS.s2), cell('Net pay', tvN(n['net'])), const SizedBox(width: DS.s2), cell('A day', d == 0 ? 0 : tvN(n['gross']) / d)]),
                  const SizedBox(height: DS.s2 + 2),
                  Text(tv('Last updated {0}', [tvAt(j['counted_at'])]), key: const Key('tv-pay-at'), style: tvSub(tvSoft)),
                ]),
              ),
              if (none > 0) tvNote('${tv('The total is not complete.')} ${tvNoPay(none)}', key: 'tv-incomplete', link: person ? (only.isEmpty ? tv('Show') : tv('Show everybody')) : '', linkKey: 'tv-only', onTap: () => _set(o: only.isEmpty ? 'none' : '')),
              if (tvI(j['gone']) > 0) Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, DS.s3 - 2), child: Text(tv(tvI(j['gone']) == 1 ? '{0} person here left or moved during the month – the days worked here are counted.' : '{0} people here left or moved during the month – the days worked here are counted.', [tvI(j['gone'])]), key: const Key('tv-gone'), style: tvSub())),
              tvCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  tvTitle(Icons.auto_graph_rounded, tv('Month by month'), end: Text(tv('₹ lakh'), style: tvSub())),
                  tvBars([
                    (tvN(b['gross']) / mx, sk.dark ? tvFlat(const Color(0xFF6C86C9)) : tvNavyBar, tvN(b['gross']) > 0 ? tvLakh(tvN(b['gross'])) : '–', '${tvMon(pm)}\n${b['state'] == 'final' ? tv('Final') : b['state'] == 'estimated' ? tv('Estimated') : tv('Not counted')}'),
                    (tvN(n['gross']) / mx, tvGoldBar, tvLakh(tvN(n['gross'])), '${tvMon(mo)}\n${tvDays(d)}'),
                    (full / mx, LinearGradient(begin: Alignment.topLeft, end: const Alignment(-.86, -.86), tileMode: TileMode.repeated, stops: const [0, .5, .5, 1], colors: sk.dark ? const [Color(0xFF3A3A40), Color(0xFF3A3A40), Color(0xFF2A2A2F), Color(0xFF2A2A2F)] : const [Color(0xFFE3E8F2), Color(0xFFE3E8F2), Color(0xFFCFD7E7), Color(0xFFCFD7E7)]), full > 0 ? tvLakh(full) : '–', '${tvMon(mo)}\n${tv('full month')}'),
                  ], gap: 18),
                ]),
              ),
            ], [
              list(depts, Icons.apartment_rounded, tv('Department wise'), (x) => tvGo<void>(context, TeamTvDept(ask: ask, scope: widget.scope, id: tvS(x['id']), name: tvS(x['name']).isEmpty ? tv('No department') : tvS(x['name']))), cut: true, key: 'tv-pdepts'),
              if (sites.length > 1) list(sites, Icons.location_city_rounded, tv('Site wise'), (x) => tvGo<void>(context, TeamTvPay(ask: ask, scope: TvScope(site: tvS(x['id']), siteName: tvS(x['name'])))), key: 'tv-psites'),
            ]),
            if (person) ...[
              tvSection(tv('Employee wise'), more: tvPeople(tvI(j['total']))),
              Container(
                margin: const EdgeInsets.only(bottom: DS.s2 + 2),
                decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.line)),
                child: TextField(key: const Key('tv-pq'), controller: c, onSubmitted: (v) => _set(t: v.trim()), textInputAction: TextInputAction.search, style: TextStyle(fontSize: 14.5, color: sk.ink), decoration: InputDecoration(hintText: tv('Name or code'), hintStyle: tvSub(null, 14), prefixIcon: Icon(Icons.search_rounded, size: 21, color: sk.link), border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: const EdgeInsets.symmetric(vertical: 13))),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: DS.s3 - 2),
                child: tvChips([
                  tvPill(tv('Highest first'), key: 'tv-ps-high', on: sort.isEmpty && only.isEmpty, onTap: () => _set(s: '', o: '')),
                  tvPill(tv('Name'), key: 'tv-ps-name', on: sort == 'name', onTap: () => _set(s: 'name')),
                  if (none > 0) tvPill(tv('Not set'), key: 'tv-ps-none', on: only.isNotEmpty, n: '$none', onTap: () => _set(o: only.isEmpty ? 'none' : '')),
                ]),
              ),
              tvCard(
                key: const Key('tv-paypeople'),
                pad: EdgeInsets.zero,
                child: Column(children: [
                  if (people.isEmpty) tvEmpty(tv('Nobody was found.')),
                  for (final (i, p) in people.indexed)
                    () {
                      final a = tvM(p['now']), o = tvM(p['was']), no = a['state'] == 'none';
                      return tvRow(
                        key: Key('tv-pp-${p['code']}'),
                        first: i == 0,
                        color: no ? (sk.dark ? const Color(0x18DDAD40) : const Color(0xFFFFFAEC)) : null,
                        onTap: tvS(p['id']).isEmpty ? null : () => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name']), tab: 's')),
                        lead: tvFace(p),
                        name: tvS(p['name']),
                        lines: [Text(tvId(p), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub()), if (sites.length > 1) Text(tvS(p['site_name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub()), if (p['left'] == true) tvMark(tv('Left'), 's')],
                        end: [if (no) tvMark(tv('Salary not configured'), 'y') else Text(a.isEmpty ? '–' : tvAmount(a), style: tvBig(15)), if (!no) Text('${tvMon(pm)} ${o.isEmpty ? '–' : tvAmount(o)}', style: tvSub(null, 12))],
                      );
                    }(),
                  if (people.length < tvI(j['total'])) Center(child: tvLink(more ? tv('Loading more…') : tv('Show {0} more', [math.min(40, tvI(j['total']) - people.length)]), key: 'tv-pmore', onTap: _next)),
                ]),
              ),
            ],
          ];
        }),
      );
}

/* ───────── THE REPORTING CHAIN: a list that opens and closes, or a map ───────── */
class TeamTvChain extends StatefulWidget {
  const TeamTvChain({super.key, required this.ask});
  final HrAsk ask;
  @override
  State<TeamTvChain> createState() => _TeamTvChainState();
}

class _TeamTvChainState extends TvRead<TeamTvChain> {
  bool map = false;
  final Set<String> open = {};
  final Map<String, int> n = {};
  Map<String, Map> by = {};
  Map<String, List<Map>> kids = {};
  Map root = const {};
  String sel = '';
  int levels = 1;
  final _view = TransformationController();
  bool _placed = false;

  @override
  HrAsk get ask => widget.ask;
  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Future<Map> read() async {
    final r = await ask({'action': 'tvTree'}), cols = r['cols'] is List ? [for (final c in r['cols'] as List) '$c'] : const <String>[], faces = tvM(r['faces']), b = <String, Map>{}, k = <String, List<Map>>{};
    for (final row in (r['rows'] is List ? r['rows'] as List : const []).whereType<List>()) {
      final p = <String, dynamic>{for (var i = 0; i < cols.length && i < row.length; i++) cols[i]: row[i]};
      p['photo'] = faces[p['id']];
      b[tvS(p['id'])] = p;
      (k[tvS(p['boss'])] ??= []).add(p);
    }
    for (final l in k.values) {
      l.sort((x, y) => tvI(y['team']) != tvI(x['team']) ? tvI(y['team']) - tvI(x['team']) : tvS(x['name']).compareTo(tvS(y['name'])));
    }
    by = b;
    kids = k;
    root = {...tvM(r['me']), 'photo': faces[tvM(r['me'])['id']]};
    final me = tvS(root['id']);
    if (open.isEmpty) open.add(me);
    // how deep the chain goes under him
    int deep(String id, int d) => d > 30 ? d : (kids[id] ?? const []).fold(d, (m, p) => math.max(m, deep(tvS(p['id']), d + 1)));
    levels = deep(me, 0);
    if (sel.isEmpty) sel = me;
    return r;
  }

  void _person(Map p) => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name'])));

  @override
  Widget build(BuildContext context) => TvPage(
        title: tv('Reporting chain'),
        sub: j.isEmpty ? '' : map ? tv('Pinch to zoom, drag to move') : '${tvPeople(by.length)} · ${tv('{0} levels', [levels])}',
        actions: [
          tvIcon(Icons.search_rounded, key: 'tv-search', tip: tv('Search'), onTap: () => tvGo<void>(context, TeamTvSearch(ask: ask))),
          tvIcon(map ? Icons.view_list_rounded : Icons.account_tree_rounded, key: map ? 'tv-clist' : 'tv-cmap', tip: map ? tv('List') : tv('Map'), onTap: () => setState(() => map = !map)),
        ],
        child: loading && j.isEmpty
            ? const SkeletonList(rows: 6)
            : j.isEmpty
                ? body((_) => const [])
                : map
                    ? _map()
                    : _list(),
      );

  /// the rows that stand open, in their order – drawn as they come into sight
  Widget _list() {
    final out = <(Map, int, bool, int)>[]; // person · depth · root · how many more (-1: a line "Show more" of [person])
    void walk(Map p, int d, bool r) {
      out.add((p, d, r, 0));
      final id = tvS(p['id']), l = kids[id] ?? const <Map>[];
      if (!open.contains(id) || d > 30) return;
      final show = n[id] ?? 25;
      for (final k in l.take(show)) {
        walk(k, d + 1, false);
      }
      if (l.length > show) out.add((p, d + 1, false, l.length - show));
    }

    walk(root, 0, true);
    final free = kids[''] ?? const <Map>[], freeN = n['free'] ?? 40, cut = out.length;
    if (free.isNotEmpty) {
      for (final p in free.take(freeN)) {
        out.add((p, 0, false, 0));
      }
      if (free.length > freeN) out.add((const {'id': 'free'}, 0, false, free.length - freeN));
    }
    return LayoutBuilder(builder: (context, box) {
      final p = DS.page(box.maxWidth), step = box.maxWidth < 360 ? 11.0 : box.maxWidth < 600 ? 17.0 : 28.0;
      return RefreshIndicator(
        onRefresh: load,
        child: ListView.builder(
          key: const Key('tv-chainlist'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(p, DS.s1, p, DS.s6 + MediaQuery.paddingOf(context).bottom),
          itemCount: out.length,
          itemBuilder: (context, i) {
            final (x, d, r, rest) = out[i];
            final w = rest > 0 ? _showMore(x, rest) : _node(x, r);
            final line = Padding(
              padding: EdgeInsets.only(left: math.min(d, 6) * step),
              child: d == 0 ? w : DecoratedBox(decoration: BoxDecoration(border: Border(left: BorderSide(color: sk.line, width: 2))), child: Padding(padding: EdgeInsets.only(left: step * .55), child: w)),
            );
            return i == cut ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SizedBox(height: DS.s3), tvSection(tv('Seen by the site – not in the chain'), more: tvPeople(free.length)), line]) : line;
          },
        ),
      );
    });
  }

  Widget _showMore(Map p, int rest) => Align(
        alignment: Alignment.centerLeft,
        child: tvLink(tv('Show {0} more', [rest]), key: 'tv-cmore-${p['code'] ?? p['id']}', onTap: () => setState(() => n[tvS(p['id'])] = (n[tvS(p['id'])] ?? (p['id'] == 'free' ? 40 : 25)) + 50)),
      );

  Widget _node(Map p, bool r) {
    final id = tvS(p['id']), l = kids[id] ?? const <Map>[], on = open.contains(id), k = tvS(p['k']);
    final (word, tone) = tvState(k);
    final kid = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      decoration: r ? BoxDecoration(gradient: tvDeep, borderRadius: BorderRadius.circular(16)) : BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: on && l.isNotEmpty ? const Color(0xFFD9AC45) : sk.line)),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('tv-n-${p['code']}'),
          onTap: r ? null : () => _person(p),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(DS.s2 + 2, DS.s2, DS.s1, DS.s2),
            child: Row(children: [
              tvFace(p, size: 38, ring: k == 'in' && !r ? 'g' : k == 'absent' ? 'r' : ''),
              const SizedBox(width: DS.s2 + 1),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tvS(p['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: tvName(13.5).copyWith(color: r ? tvWhite : null)), Text('${tvS(p['designation']).isEmpty ? p['code'] : p['designation']} · ${r ? tv('You') : p['site']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub(r ? tvSoft : null, 12))])),
              const SizedBox(width: DS.s1 + 2),
              if (l.isNotEmpty)
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('${tvI(p['team'])}', style: tvBig(15.5, c: r ? tvGold : null)), Text(tv('{0} present', [tvI(p['present'])]), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: r ? const Color(0xFF7BE3B2) : tvTone('g').$1, height: 1.3))])
              else if (k == 'in')
                Text(tvS(p['in']), style: tvBig(14, c: tvTone('g').$1))
              else
                tvMark(word, tone),
              if (l.isNotEmpty)
                IconButton(
                  key: Key('tv-pm-${p['code']}'),
                  tooltip: tv(on ? 'Close the team of {0}' : 'Open the team of {0}', [p['name']]),
                  onPressed: () => setState(() => on ? open.remove(id) : open.add(id)),
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: Container(width: 28, height: 28, decoration: BoxDecoration(color: r ? const Color(0x26FFFFFF) : sk.blank, borderRadius: BorderRadius.circular(9)), child: Icon(on ? Icons.remove_rounded : Icons.add_rounded, size: 19, color: r ? tvGold : sk.muted)),
                )
              else
                const SizedBox(width: DS.s2),
            ]),
          ),
        ),
      ),
    );
    return kid;
  }

  /* the map: the open teams as boxes with lines between them – a team shows its 14 biggest, pressed open and closed */
  static const _bw = 132.0, _bh = 88.0, _gx = 12.0, _gy = 52.0;
  Widget _map() {
    final pos = <String, (double, double, Map, int)>{}, edges = <(String, String)>[], me = tvS(root['id']);
    var x0 = 0.0, deep = 0;
    double lay(Map p, int d) {
      final id = tvS(p['id']), l = kids[id] ?? const <Map>[], show = open.contains(id) && d < 30 ? l.take(14).toList() : const <Map>[];
      deep = math.max(deep, d);
      final xs = [for (final k in show) lay(k, d + 1)];
      for (final k in show) {
        edges.add((id, tvS(k['id'])));
      }
      double x;
      if (xs.isEmpty) {
        x = x0;
        x0 += _bw + _gx;
      } else {
        x = (xs.first + xs.last) / 2;
      }
      pos[id] = (x + 12, d * (_bh + _gy) + 14, p, l.length - show.length);
      return x;
    }

    lay(root, 0);
    final path = <String>{me};
    for (var k = sel, i = 0; k.isNotEmpty && i < 40; i++) {
      path.add(k);
      k = tvS(by[k]?['boss']);
    }
    final size = Size(x0 + 24, (deep + 1) * (_bh + _gy) + 10), s = sel == me ? null : by[sel];
    return LayoutBuilder(builder: (context, box) {
      if (!_placed) {
        _placed = true;
        final z = (box.maxWidth / size.width).clamp(.55, 1.0), rx = pos[me]!.$1 + _bw / 2;
        _view.value = Matrix4.identity()
          ..translateByDouble(box.maxWidth / 2 - rx * z, 6, 0, 1)
          ..scaleByDouble(z, z, z, 1);
      }
      return Stack(children: [
        Positioned.fill(
          child: InteractiveViewer(
            key: const Key('tv-chainmap'),
            transformationController: _view,
            constrained: false,
            minScale: .3,
            maxScale: 1.8,
            boundaryMargin: EdgeInsets.all(math.max(box.maxWidth, box.maxHeight) * .7),
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _Edges([for (final e in edges) (Offset(pos[e.$1]!.$1 + _bw / 2, pos[e.$1]!.$2 + _bh), Offset(pos[e.$2]!.$1 + _bw / 2, pos[e.$2]!.$2), path.contains(e.$1) && path.contains(e.$2))], sk.line))),
                for (final e in pos.entries) Positioned(left: e.value.$1, top: e.value.$2, width: _bw, height: _bh, child: _box(e.key, e.value.$3, e.value.$4, me)),
              ]),
            ),
          ),
        ),
        if (s != null) Positioned(left: DS.page(box.maxWidth), right: DS.page(box.maxWidth), bottom: DS.s3 + MediaQuery.paddingOf(context).bottom, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: _foot(s)))),
      ]);
    });
  }

  Widget _box(String id, Map p, int more, String me) {
    final team = tvI(p['team']), on = id == sel || id == me, k = tvS(p['k']);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('tv-m-${p['code']}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() {
          sel = id;
          if (team > 0 && id != me) open.contains(id) ? open.remove(id) : open.add(id);
        }),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 5),
          decoration: BoxDecoration(gradient: on ? tvDeep : null, color: on ? null : sk.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: on ? const Color(0xFFD9AC45) : sk.line, width: on ? 1.8 : 1.2)),
          child: Column(children: [
            tvFace(p, size: 32, ring: k == 'in' ? 'g' : k == 'absent' ? 'r' : ''),
            const SizedBox(height: 4),
            Text(tvS(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? tvWhite : sk.ink, height: 1.2)),
            Text(team > 0 ? '${tvPeople(team)}${more > 0 && open.contains(id) ? ' · +$more' : ''}' : k == 'in' ? 'IN ${p['in']}' : tvState(k).$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: on ? tvGold : sk.muted, height: 1.25)),
          ]),
        ),
      ),
    );
  }

  Widget _foot(Map p) {
    final team = tvI(p['team']), boss = by[tvS(p['boss'])];
    return tvCard(
      key: const Key('tv-mfoot'),
      goldTop: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          onTap: () => _person(p),
          child: Row(children: [
            tvFace(p, size: 46),
            const SizedBox(width: DS.s3 - 1),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tvS(p['name']), style: tvBig(15.5)), Text('${tvId(p)} · ${p['site']}', style: tvSub()), Text('${tv('Reports to')} ${boss == null ? tvS(root['name']) : tvS(boss['name'])}', style: tvSub())])),
            if (team > 0) Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('$team', style: tvBig(18)), Text(tv('{0} present', [tvI(p['present'])]), style: tvSub(tvTone('g').$1))]) else Icon(Icons.chevron_right_rounded, color: sk.faint),
          ]),
        ),
        if (team > 0) Padding(padding: const EdgeInsets.only(top: DS.s3), child: tvButton(tv('Open his team'), key: 'tv-openteam', icon: Icons.groups_rounded, onTap: () => tvGo<void>(context, TeamTvHome(ask: ask, scope: TvScope(boss: tvS(p['id']), bossName: tvS(p['name'])))))),
      ]),
    );
  }
}

class _Edges extends CustomPainter {
  _Edges(this.l, this.c);
  final List<(Offset, Offset, bool)> l;
  final Color c;
  @override
  void paint(Canvas canvas, Size size) {
    for (final on in const [false, true]) {
      for (final (a, b, hot) in l) {
        if (hot != on) continue;
        final h = (b.dy - a.dy) * .6;
        canvas.drawPath(
            Path()
              ..moveTo(a.dx, a.dy)
              ..cubicTo(a.dx, a.dy + h, b.dx, b.dy - h, b.dx, b.dy),
            Paint()
              ..color = on ? const Color(0xFFD9AC45) : c
              ..style = PaintingStyle.stroke
              ..strokeWidth = on ? 3 : 1.6);
      }
    }
  }

  @override
  bool shouldRepaint(_Edges o) => o.l != l || o.c != c;
}
