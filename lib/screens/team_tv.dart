/* MY TEAM – THE WHOLE CHAIN (27-12-2026, rcl-hr step 44, lib/act_tv.js – his Final Plan and pictures 01, 03, 04, 10, 11, 14 and 16): the first screen (today of everybody under him, each number opens its own list),
 * a list of ONE group at a time – never mixed –, the search and the filters. READS ONLY: every name, number and permission is the server's; what he may not see is never sent to the phone, and nothing is counted here.
 *   MyTeamScreen (hr_me.dart) is the door: this page where rcl-hr says it is on for him, else the My team of before.
 *   Today's numbers are read again quietly (45 s) while a page is in front; nothing of it is written on the phone. */
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart' show ApiError;
import '../core/ds.dart';
import '../core/net.dart' show w3;
import '../core/hr_cache.dart';
import '../core/team_tv.dart';
import '../ui/design.dart' show SkeletonList;
import '../ui/hr_skin.dart';
import '../ui/royal_kit.dart' show RK, rkButton;
import '../ui/set_list.dart' show under;
import '../ui/widgets.dart';
import 'attend_reqs.dart' show HrAsk;
import 'messages.dart' show openChat;
import 'team_insight.dart';
import 'team_tv_kit.dart';
import 'team_tv_more.dart';
import 'team_tv_person.dart';

/// Is the new My team on for him? (rcl-hr's word: Home's brief says `view`, a page opened says it too; null – not known yet: asked). In memory only, gone with another person.
class TeamTv {
  static bool? get on => HrCache.now('tvOn')?['on'] as bool?;
  static set on(bool? v) {
    if (v != null) HrCache.putMem('tvOn', {'on': v});
  }

  /// the server says "not for him" / does not know the page yet: the My team of before
  static bool off(Object e) => e is ApiError && (e.code == 'teamoff' || e.status == 400 || e.status == 404);
}

Future<T?> tvGo<T>(BuildContext context, Widget page) => Navigator.of(context).push(hrRoute<T>(page));

/// THE FIRST SCREEN – of his whole team, of one site, or of one manager's team ([scope]).
class TeamTvHome extends StatefulWidget {
  const TeamTvHome({super.key, required this.ask, this.first, this.scope = const TvScope(), this.day = '', this.top = false, this.whenOff, this.lead, this.onOffice, this.mem = 'tvHome'});
  final HrAsk ask;

  /// (3.264.0) the HR office: the server's word of his sites – { on, sites, all, team } – told to the door, which has the switch
  final void Function(Map office)? onOffice;

  /// where its last answer is kept in memory (his team and the office apart)
  final String mem;

  /// (3.261.0) My team | Our team – over the page, when it is his whole team
  final Widget? lead;

  /// an answer read a moment ago (the door's) – shown at once
  final Map? first;
  final TvScope scope;
  final String day;

  /// opened from Home / the menu: his whole team
  final bool top;

  /// rcl-hr says it is not on for him any more
  final VoidCallback? whenOff;
  @override
  State<TeamTvHome> createState() => _TeamTvHomeState();
}

class _TeamTvHomeState extends TvRead<TeamTvHome> {
  late String day = widget.day;
  late TvScope scope = widget.scope;
  Map _sites = const {}, _depts = const {};
  DateTime? _sideAt;
  String pane = 'in';

  @override
  HrAsk get ask => widget.ask;
  @override
  Duration? get every => day.isEmpty ? const Duration(seconds: 45) : null;

  @override
  void initState() {
    if (widget.first != null) {
      j = widget.first!;
      loading = false;
    }
    super.initState();
  }

  @override
  Future<Map> read() async {
    final s = scope, d = day, r = await ask({'action': 'tvHome', ...s.q, if (d.isNotEmpty) 'day': d});
    if (r['team'] is! Map || r['live'] is! Map) throw ApiError('', status: 400); // (no such page on this HR server)
    if (widget.top) {
      TeamTv.on = true;
      if (d.isEmpty && s.site.isEmpty) HrCache.putMem(widget.mem, r); // (the next opening shows it at once and reads it again; in memory only)
    }
    if (mounted) widget.onOffice?.call(tvM(r['office']));
    unawaited(_side(s, r));
    return r;
  }

  @override
  bool failed(Object e) {
    if (widget.top && TeamTv.off(e) && widget.whenOff != null) {
      TeamTv.on = false;
      widget.whenOff!();
      return true;
    }
    return false;
  }

  /// the sites / the departments under the day's numbers: asked after them, once in a minute and a half
  Future<void> _side(TvScope s, Map r) async {
    final many = tvL(r['sites']).length > 1 && s.site.isEmpty && s.boss.isEmpty, now = DateTime.now();
    if (_sideAt != null && now.difference(_sideAt!) < const Duration(seconds: 90)) return;
    _sideAt = now;
    try {
      final a = await ask({'action': many ? 'tvSites' : 'tvDepts', ...s.q});
      if (mounted && identical(s, scope)) setState(() => many ? _sites = a : _depts = a);
    } catch (_) {/* the page stands without them */}
  }

  void _set({TvScope? s, String? d}) {
    setState(() {
      if (s != null) {
        scope = s;
        _sites = _depts = const {};
        _sideAt = null;
      }
      if (d != null) day = d == tvS(j['today']) ? '' : d;
    });
    load(fresh: true);
  }

  void _list(String g) {
    if (MediaQuery.sizeOf(context).width >= 720) return setState(() => pane = g);
    tvGo<void>(context, TeamTvList(ask: ask, scope: scope, group: g, day: day));
  }

  void _person(Map p) => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name'])));
  void _team(Map p) => tvGo<void>(context, TeamTvHome(ask: ask, scope: TvScope(boss: tvS(p['id']), bossName: tvS(p['name']))));

  String get _sub {
    if (scope.boss.isNotEmpty) return '${tv('My team')} › ${scope.bossName}';
    final me = tvM(j['me']), sites = tvL(j['sites']), n = tvS(me['name']);
    if (n.isEmpty) return '';
    final where = scope.site.isNotEmpty
        ? scope.siteName
        : sites.length == 1
            ? tvS(sites.first['name'])
            : tv('All my sites');
    return '$n · $where';
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    return TvPage(
      title: scope.boss.isNotEmpty ? scope.bossName : tv('My team'),
      sub: _sub,
      actions: [
        tvIcon(Icons.search_rounded, key: 'tv-search', tip: tv('Search'), onTap: () => tvGo<void>(context, TeamTvSearch(ask: ask, scope: scope))),
        tvIcon(Icons.tune_rounded, key: 'tv-filters', tip: tv('Filters'), onTap: () => tvFilters(context, ask, scope, day: day)),
      ],
      child: under(widget.lead, !wide
          ? body(_kids)
          : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 11, child: body(_kids)),
              Expanded(flex: 10, child: TeamTvListPane(key: ValueKey('pane|$pane|$day|${jsonEncode(scope.q)}'), ask: ask, scope: scope, group: pane, day: day)),
            ])),
    );
  }

  List<Widget> _kids(double w) {
    final sites = tvL(j['sites']), live = tvM(j['live']), team = tvM(j['team']), today = tvS(j['today']), now = day.isEmpty, month = tvM(j['month']), prev = tvM(j['prev']), can = tvM(j['can']), pay = j['pay'] is Map ? j['pay'] as Map : null;
    if (tvI(team['n']) == 0) {
      return [
        if (sites.length > 1 && scope.boss.isEmpty) _siteChips(sites),
        tvCard(child: tvEmpty(tv(_office ? 'Nobody is on this site in HR yet.' : 'Nobody reports to you in HR yet.'))),
      ];
    }
    final counting = math.max(tvI(month['waiting']), tvI(prev['waiting'])), loose = tvI(j['loose']);
    return [
      if (sites.length > 1 && scope.boss.isEmpty) _siteChips(sites),
      if (scope.boss.isNotEmpty) ...[_BossHead(key: ValueKey('boss-${scope.boss}'), ask: ask, id: scope.boss), tvSection(w3('His Team', 'त्याची टीम', 'उसकी टीम'))],
      TvDayBar(day: day, today: today, onDay: (d) => _set(d: d)),
      _hero(live, team),
      tvSection(now ? tv('Today') : tvDay(day), more: tv('Press a number')),
      _tiles(live, w),
      if (tvL(j['people']).isNotEmpty) ...[
        tvSection(scope.boss.isEmpty ? tv(_office ? 'Managers and their teams' : 'Reports to me') : w3('Reports To Him', 'त्यांना report करणारे', 'उन्हें report करने वाले'), more: tv('All {0}', [tvL(j['people']).length + tvI(j['more'])]), key: 'tv-all', onTap: () => tvGo<void>(context, TeamTvList(ask: ask, scope: scope, group: 'all', day: day))),
        tvCard(
          pad: EdgeInsets.zero,
          child: Column(children: [for (final (i, p) in tvL(j['people']).indexed) p['team'] != null ? tvBoss(p, first: i == 0, onTap: () => _team(p)) : tvPerson(p, first: i == 0, onTap: () => _person(p), chat: ask, day: day.isEmpty ? today : day)]),
        ),
      ],
      tvNote(w3('Lion’s look: who is on time, late, often away', 'Lion चा आढावा: कोण वेळेवर, कोण उशिरा, कोणाच्या सुट्ट्या जास्त', 'Lion की नज़र: कौन समय पर, कौन देर से, किसकी छुट्टियाँ ज़्यादा'), key: 'tv-insight', icon: Icons.insights_rounded, link: w3('Open', 'उघडा', 'खोलें'), linkKey: 'tv-insight-go', onTap: () => tvGo<void>(context, TeamInsightScreen(ask: ask))),
      tvSection(tv('Needs attention')),
      _attention(live, w),
      if (pay != null) _pay(pay, today, month, prev),
      if (loose > 0) tvNote(tv(loose == 1 ? '{0} person has no reporting manager in HR.' : '{0} people have no reporting manager in HR.', [loose]), key: 'tv-loose', icon: Icons.person_search_rounded, link: tv('Show'), linkKey: 'tv-loose-show', onTap: () => tvGo<void>(context, TeamTvSites(ask: ask, loose: true))),
      if (counting > 0) tvNote(tvCounting(counting), key: 'tv-counting', icon: Icons.schedule_rounded),
      _month(month, prev, w),
      if (tvL(_sites['rows']).isNotEmpty) ...[
        tvSection(tv('Sites'), more: tv('All {0}', [tvL(_sites['rows']).length]), key: 'tv-sites', onTap: () => tvGo<void>(context, TeamTvSites(ask: ask))),
        for (final z in tvL(_sites['rows']).take(3)) tvSiteCard(context, ask, z, today),
      ],
      if (tvL(_depts['rows']).length > 1) ..._deptCard(tvL(_depts['rows'])),
      _more(can['total'] == true, w),
    ];
  }

  Widget _siteChips(List<Map> sites) => Padding(
        padding: const EdgeInsets.only(bottom: DS.s3 - 2),
        child: tvChips([
          tvPill(tv('All'), key: 'tv-site-all', on: scope.site.isEmpty, n: '${sites.fold<int>(0, (n, z) => n + tvI(z['n']))}', onTap: () => scope.site.isEmpty ? null : _set(s: const TvScope())),
          for (final z in sites) tvPill(tvS(z['name']), key: 'tv-site-${z['code']}', on: scope.site == z['code'], n: '${z['n']}', onTap: () => scope.site == z['code'] ? null : _set(s: TvScope(site: tvS(z['code']), siteName: tvS(z['name'])))),
        ], on: scope.site.isEmpty ? 0 : 1 + sites.indexWhere((z) => z['code'] == scope.site)),
      );

  /// (3.264.0) the HR office's view – the server says which one this is
  bool get _office => tvM(j['office'])['on'] == true;

  Widget _hero(Map l, Map team) {
    final office = _office && scope.boss.isEmpty, sites = tvL(j['sites']).length;
    Widget box(Object? n, String t, String k, {bool toSites = false}) => Expanded(
          child: Material(
            color: const Color(0x1FFFFFFF),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: Key(k),
              borderRadius: BorderRadius.circular(14),
              onTap: () => tvGo<void>(context, toSites ? TeamTvSites(ask: ask) : TeamTvChain(ask: ask)),
              child: Padding(padding: const EdgeInsets.fromLTRB(11, 8, 6, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${n ?? 0}', style: tvBig(17, c: tvWhite)), Text(tv(t), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub(tvSoft))])),
            ),
          ),
        );
    return tvNavy(
      key: const Key('tv-hero'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          TvRing(parts: [for (final p in tvParts(l)) (p.$1, tvOnNavy[p.$2]!)], size: math.min(122, MediaQuery.sizeOf(context).width * .32), track: const Color(0x1CFFFFFF), child: Column(mainAxisSize: MainAxisSize.min, children: [Text('${tvI(l['present'])}', key: const Key('tv-present'), style: tvBig(29, c: tvWhite)), Text(tv('Present'), style: tvSub(tvSoft))])),
          const SizedBox(width: DS.s4),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8, children: [Text('${tvI(team['n'])}', key: const Key('tv-team'), style: tvBig(32, c: tvGold, h: 1)), Text(tv(office ? 'people' : 'people in team'), style: tvSub(tvSoft, 13))]),
              const SizedBox(height: DS.s3 - 2),
              Row(children: office
                  ? [box(sites, sites == 1 ? 'Site' : 'Sites', 'tv-of-sites', toSites: true), const SizedBox(width: DS.s2), box(j['heads'], 'Managers', 'tv-of-heads')]
                  : [box(team['direct'], 'Direct', 'tv-direct'), const SizedBox(width: DS.s2), box(team['indirect'], 'Indirect', 'tv-indirect')]),
            ]),
          ),
        ]),
        const SizedBox(height: DS.s3),
        tvKeys([for (final p in tvParts(l)) (tv(p.$3), tvOnNavy[p.$2]!)], c: const Color(0xFFD9E0EF)),
      ]),
    );
  }

  static const _t8 = ['in', 'out', 'absent', 'not', 'leave', 'unpaid', 'off', 'holiday'], _t6 = ['late', 'early', 'miss', 'outside', 'half'];

  /// the numbers of the day, four in a line (three on a very narrow phone)
  Widget _tiles(Map l, double w) {
    final n = w < 330 ? 3 : 4, wide = MediaQuery.sizeOf(context).width >= 720;
    Widget one(String k) {
      final g = tvGroups[k]!;
      final (c, soft) = tvTone(g.tone);
      return Semantics(
        button: true,
        child: Container(
          decoration: wide && pane == k ? BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c, width: 1.8)) : sk.box(radius: 18),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: Key('tv-t-$k'),
              borderRadius: BorderRadius.circular(18),
              onTap: () => _list(k),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 9, 4, 9),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 28, height: 28, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(9)), child: Icon(g.icon, size: 17, color: c)),
                  const SizedBox(height: 6),
                  Text('${tvI(l[k])}', style: tvBig(20, c: c)),
                  const SizedBox(height: 2),
                  Text(tv(g.name), maxLines: 2, overflow: TextOverflow.ellipsis, style: tvSub(null, 11.5).copyWith(height: 1.2)),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    return Column(children: [
      for (var i = 0; i < _t8.length; i += n)
        Padding(
          padding: EdgeInsets.only(bottom: i + n >= _t8.length ? DS.s3 : DS.s2),
          child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var c = 0; c < n; c++) ...[if (c > 0) const SizedBox(width: DS.s2), Expanded(child: i + c < _t8.length ? one(_t8[i + c]) : const SizedBox())],
          ])),
        ),
    ]);
  }

  Widget _attention(Map l, double w) {
    Widget one(String k) {
      final g = tvGroups[k]!;
      final (c, soft) = tvTone(g.tone);
      return Container(
        decoration: sk.box(radius: 18),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('tv-t-$k'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => _list(k),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: DS.s3 - 1, vertical: DS.s2 + 2),
              child: Row(children: [
                Container(width: 32, height: 32, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(10)), child: Icon(g.icon, size: 19, color: c)),
                const SizedBox(width: DS.s2 + 1),
                Expanded(child: Text(tv(g.name), maxLines: 2, overflow: TextOverflow.ellipsis, style: tvSub(null, 12.5).copyWith(height: 1.2))),
                const SizedBox(width: 4),
                Text('${tvI(l[k])}', style: tvBig(16.5)),
              ]),
            ),
          ),
        ),
      );
    }

    return Column(children: [
      for (var i = 0; i < _t6.length; i += 2)
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 >= _t6.length ? DS.s3 : DS.s2),
          child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: one(_t6[i])), const SizedBox(width: DS.s2), Expanded(child: i + 1 < _t6.length ? one(_t6[i + 1]) : const SizedBox())])),
        ),
    ]);
  }

  Widget _pay(Map pay, String today, Map month, Map prev) {
    final n = tvM(pay['now']), p = tvM(pay['prev']), none = tvI(n['none']);
    Widget box(String t, Map m, bool gold, String k) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(DS.s3, DS.s2 + 2, DS.s2, DS.s2 + 2),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: gold ? null : sk.blank, gradient: gold ? (sk.dark ? const LinearGradient(colors: [Color(0x33DDAD40), Color(0x1ADDAD40)]) : const LinearGradient(colors: [Color(0xFFFFF9E8), Color(0xFFF8E3AC)])) : null),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub()),
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(tvAmount(m), key: Key(k), style: tvBig(18))),
              const SizedBox(height: 5),
              tvEst(tvS(m['state']), hidden: m['hidden'] == true),
            ]),
          ),
        );
    return tvCard(
      key: const Key('tv-pay'),
      onTap: () => tvGo<void>(context, TeamTvPay(ask: ask, scope: scope)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvTitle(Icons.payments_rounded, tv('Salary cost'), end: Icon(Icons.chevron_right_rounded, size: 22, color: sk.faint)),
        Row(children: [box('1 – ${tvDayNo(today)} ${tvMonth(tvS(month['month']))}', n, true, 'tv-pay-now'), const SizedBox(width: DS.s2 + 2), box(tvMonth(tvS(prev['month'])), p, false, 'tv-pay-prev')]),
        if (none > 0)
          Padding(
            padding: const EdgeInsets.only(top: DS.s2),
            child: Row(children: [Icon(Icons.warning_amber_rounded, size: 17, color: sk.link), const SizedBox(width: 6), Expanded(child: Text(tv(none == 1 ? '{0} person has no salary set – the total is not complete.' : '{0} people have no salary set – the total is not complete.', [none]), key: const Key('tv-nopay'), style: tvSub(sk.link)))]),
          ),
        Padding(padding: const EdgeInsets.only(top: DS.s2), child: Text(tv('Last updated {0}', [tvAt(pay['counted_at'])]), key: const Key('tv-pay-at'), style: tvSub())),
      ]),
    );
  }

  // (3.265.0 – his words of 28-12-2026: "purn app madhe timing hours asle kahich konalach dakhwaycha nahiye") no hours worked, no extra hours – anywhere in the app;
  // (3.267.0) no requests here – what waits for his decision is in Approvals only
  Widget _month(Map m, Map prev, double w) {
    final same = tvM(prev['same']), pct = m['pct'], was = same['pct'], up = pct != null && was != null && tvI(m['waiting']) == 0 && tvI(prev['waiting']) == 0 ? ((tvN(pct) - tvN(was)) * 10).round() / 10 : null, leave = tvN(m['paid_leave']) + tvN(m['unpaid_leave']), off = tvN(m['week_off']) + tvN(m['holiday']);
    return tvCard(
      key: const Key('tv-month-card'),
      onTap: () => tvGo<void>(context, TeamTvCompare(ask: ask, scope: scope)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvTitle(Icons.auto_graph_rounded, tv('{0} so far', [tvMonth(tvS(m['month']))]), end: tvLive(tv('with today'))),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(pct == null ? '–' : '${tvNum(pct)}%', key: const Key('tv-pct'), style: tvBig(29, c: tvTone('g').$1, h: 1)),
          const SizedBox(width: DS.s3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tv('attendance'), style: tvSub()),
              if (up != null) Text.rich(TextSpan(children: [tvUp(up >= 0, tvTone(up >= 0 ? 'g' : 'r').$1), TextSpan(text: '${tvNum(up.abs())} % ', style: TextStyle(fontWeight: FontWeight.w700, color: tvTone(up >= 0 ? 'g' : 'r').$1)), TextSpan(text: tv('over the same days of {0}', [tvMon(tvS(prev['month']))]))]), style: tvSub()),
            ]),
          ),
          SizedBox(width: math.min(108, w * .28), child: TvLines(now: m['per'] is List ? m['per'] as List : const [], was: const [], days: math.max(2, tvDayNo(tvS(j['today']))), height: 58)),
        ]),
        const SizedBox(height: DS.s3 - 2),
        tvSeg([(tvN(m['present']), tvBar['g']!), (tvN(m['absent']), tvBar['r']!), (leave, tvBar['b']!), (off, tvBar['s']!)]),
        tvLegend([
          (tv('Present days'), tvBar['g']!, tvNum(m['present'])),
          (tv('Absent days'), tvBar['r']!, tvNum(m['absent'])),
          (tv('Leave'), tvBar['b']!, tvNum(leave)),
          (tv('Weekly off, holiday'), tvBar['s']!, tvNum(off)),
          (tv('Payable days'), tvBar['d']!, tvNum(m['payable'])),
          (tv('Average manpower'), const Color(0xFF3B4F86), tvNum(m['manpower'])),
        ]),
        const SizedBox(height: DS.s2 + 2),
        Row(children: [Expanded(child: Text(tv('Last updated {0}', [tvAt(m['counted_at'])]), key: const Key('tv-month-at'), style: tvSub())), Text(tv('Compare ›'), key: const Key('tv-compare'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sk.link))]),
      ]),
    );
  }

  List<Widget> _deptCard(List<Map> rows) {
    final l = [...rows]..sort((a, b) => tvI(b['team']) - tvI(a['team']));
    return [
      tvSection(tv('Departments today'), more: tv('All {0}', [rows.length]), key: 'tv-depts', onTap: () => tvGo<void>(context, TeamTvDepts(ask: ask, scope: scope))),
      tvCard(
        child: Column(children: [
          for (final (i, d) in l.take(4).indexed)
            InkWell(
              onTap: () => tvGo<void>(context, TeamTvDept(ask: ask, scope: scope, id: tvS(d['id']), name: tvS(d['name']))),
              child: Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : DS.s3),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [Expanded(child: Text(tvS(d['name']).isEmpty ? tv('No department') : tvS(d['name']), style: tvName(13.5))), Text.rich(TextSpan(children: [TextSpan(text: '${tvI(d['present'])}', style: TextStyle(fontWeight: FontWeight.w800, color: tvTone('g').$1)), TextSpan(text: ' / ${tvI(d['team'])}')]), style: tvSub(null, 13))]),
                  const SizedBox(height: 6),
                  tvSeg([(tvN(d['present']), tvBar['g']!), (math.max(0, tvN(d['team']) - tvN(d['present'])), Colors.transparent)], h: 7),
                ]),
              ),
            ),
        ]),
      ),
    ];
  }

  /// what else he can open
  Widget _more(bool total, double w) {
    final l = <(String, IconData, String, Widget)>[
      ('tv-live', Icons.sensors_rounded, tv('Today, live'), TeamTvLive(ask: ask, scope: scope)),
      ('tv-chain', Icons.account_tree_rounded, tv('Reporting chain'), TeamTvChain(ask: ask)),
      ('tv-dept', Icons.apartment_rounded, tv('Departments'), TeamTvDepts(ask: ask, scope: scope)),
      ('tv-cal', Icons.calendar_view_month_rounded, tv('Team calendar'), TeamTvCal(ask: ask, scope: scope)),
      ('tv-cmp', Icons.bar_chart_rounded, tv('Compare months'), TeamTvCompare(ask: ask, scope: scope)),
      if (total) ('tv-money', Icons.payments_rounded, tv('Team salary'), TeamTvPay(ask: ask, scope: scope)),
    ];
    return Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
      for (final x in l) tvPill(x.$3, key: x.$1, icon: x.$2, onTap: () => tvGo<void>(context, x.$4)),
    ]);
  }
}

String tvAmount(Map m) => const {'off', 'none', ''}.contains(tvS(m['state'])) ? '–' : tvInr(m['gross']);
String tvNoPay(int n) => tv(n == 1 ? '{0} person has no salary set in HR.' : '{0} people have no salary set in HR.', [n]);
String tvCounting(int n) => tv(n == 1 ? '{0} person still being counted – the figures of the month are complete in a few minutes.' : '{0} people still being counted – the figures of the month are complete in a few minutes.', [n]);

/// A site: its head, how it stands today, its month.
Widget tvSiteCard(BuildContext context, HrAsk ask, Map z, String today) {
  final head = z['head'] is Map ? z['head'] as Map : null, pay = z['pay'] is Map ? z['pay'] as Map : null, name = tvS(z['name']);
  Widget n(Object? v, String t, String tone) => Expanded(child: Column(children: [Text('${tvI(v)}', style: tvBig(15.5, c: tone.isEmpty ? null : tvTone(tone).$1)), FittedBox(fit: BoxFit.scaleDown, child: Text(tv(t), style: tvSub(null, 11.5)))]));
  return tvCard(
    key: Key('tv-sc-${z['code']}'),
    onTap: () => tvGo<void>(context, TeamTvDepts(ask: ask, scope: TvScope(site: tvS(z['code']), siteName: name), of: z)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(gradient: tvDeep, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.location_city_rounded, size: 22, color: tvGold)),
        const SizedBox(width: DS.s3 - 1),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: tvBig(15.5)),
            const SizedBox(height: 2),
            if (head != null) Text.rich(TextSpan(children: [TextSpan(text: tv('Site head: ')), TextSpan(text: tvS(head['name']), style: TextStyle(fontWeight: FontWeight.w700, color: sk.ink))]), style: tvSub()) else tvMark(tv('Site head not set'), 'y'),
          ]),
        ),
        const SizedBox(width: DS.s2),
        tvPct(z['pct']),
      ]),
      const SizedBox(height: DS.s3),
      tvSeg([for (final p in tvParts(z)) (p.$1, tvBar[p.$2]!)]),
      const SizedBox(height: DS.s2 + 1),
      Row(children: [n(z['team'], 'People', ''), n(z['present'], 'Present', 'g'), n(z['absent'], 'Absent', 'r'), n(tvN(z['leave']) + tvN(z['unpaid']), 'Leave', 'b'), n(tvN(z['off']) + tvN(z['holiday']), 'Off', 's')]),
      if (pay != null)
        Container(
          margin: const EdgeInsets.only(top: DS.s3 - 2),
          padding: const EdgeInsets.only(top: DS.s2 + 2),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: sk.hair))),
          child: Row(children: [Icon(Icons.payments_rounded, size: 17, color: sk.link), const SizedBox(width: 6), Expanded(child: Text(tv('{0} so far', [tvMon(today)]), style: tvSub())), Text(tvAmount(pay), style: tvBig(15.5)), Icon(Icons.chevron_right_rounded, size: 20, color: sk.faint)]),
        ),
    ]),
  );
}

/* ───────── A LIST: one group at a time – never mixed ───────── */
class TeamTvList extends StatelessWidget {
  const TeamTvList({super.key, required this.ask, required this.scope, required this.group, this.day = '', this.q = ''});
  final HrAsk ask;
  final TvScope scope;
  final String group, day, q;
  @override
  Widget build(BuildContext context) => TvPage(
        title: scope.boss.isNotEmpty ? scope.bossName : tv('My team'),
        sub: scope.siteName,
        actions: [
          tvIcon(Icons.search_rounded, key: 'tv-search', tip: tv('Search'), onTap: () => tvGo<void>(context, TeamTvSearch(ask: ask, scope: scope))),
          tvIcon(Icons.tune_rounded, key: 'tv-filters', tip: tv('Filters'), count: scope.count, onTap: () => tvFilters(context, ask, scope, day: day)),
        ],
        child: TeamTvListPane(ask: ask, scope: scope, group: group, day: day, q: q, whole: true),
      );
}

/// the list itself – a page of its own on a phone, the right half of the first screen on a tablet
/// (3.270.0 – his words: "my team madhe all site warun manager war click kel ki tyachi details adhi"; his approved picture 30) THE MANAGER HIMSELF on top of his team: today's IN / OUT, who he is, Message · Call · All details.
class _BossHead extends StatefulWidget {
  const _BossHead({super.key, required this.ask, required this.id});
  final HrAsk ask;
  final String id;
  @override
  State<_BossHead> createState() => _BossHeadState();
}

class _BossHeadState extends State<_BossHead> {
  Map j = const {};
  bool gone = false;
  @override
  void initState() {
    super.initState();
    widget.ask({'action': 'tvPerson', 'id': widget.id}).then((r) => mounted ? setState(() => j = r) : null, onError: (_) => mounted ? setState(() => gone = true) : null); // (not his to see: his team alone)
  }

  @override
  Widget build(BuildContext context) {
    final e = tvM(j['emp']);
    if (gone) return const SizedBox.shrink();
    if (e.isEmpty) return Container(height: 118, margin: const EdgeInsets.only(bottom: DS.s3), decoration: sk.box(radius: 24));
    final shift = e['shift'] is Map ? e['shift'] as Map : null, mobile = tvS(e['mobile']), st = tvState(tvS(e['k']));
    String t(Object? v) => tvS(v).isEmpty ? '– –' : tvS(v);
    void all() => tvGo<void>(context, TeamTvPerson(ask: widget.ask, id: widget.id, name: tvS(e['name'])));
    final facts = [
      (w3('Department', 'विभाग', 'विभाग'), tvS(e['department'])),
      (w3('Site', 'साइट', 'साइट'), tvS(e['site_name'])),
      (w3('Reports To', 'रिपोर्टिंग', 'रिपोर्टिंग'), tvS(e['boss'])),
      (w3('Category', 'प्रकार', 'श्रेणी'), tvS(e['category'])),
      (w3('Shift', 'शिफ्ट', 'शिफ्ट'), shift == null ? '' : '${shift['from']} – ${shift['to']}'),
      (w3('Joined On', 'रुजू', 'शामिल'), tvS(e['joined_on']).isEmpty ? '' : tvDmy(tvS(e['joined_on']))),
    ].where((x) => x.$2.isNotEmpty).toList();
    return Column(key: const Key('tv-boss'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tvNavy(
        pad: const EdgeInsets.all(DS.s3 + 2),
        child: Row(children: [
          tvFace(e, size: 70, square: true),
          const SizedBox(width: DS.s3 + 1),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tvS(e['name']), style: tvBig(17.5, c: tvWhite)),
              const SizedBox(height: 3),
              Text(tvId(e), style: tvSub(tvGold)),
              const SizedBox(height: DS.s2),
              Wrap(spacing: DS.s3, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('IN ${t(e['in'])}   OUT ${t(e['out'])}', key: const Key('tv-boss-day'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: tvWhite)),
                tvMark(st.$1, st.$2),
              ]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: DS.s3),
      tvCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LayoutBuilder(
            builder: (_, b) => Wrap(runSpacing: DS.s3, children: [
              for (final (k, v) in facts)
                SizedBox(
                  width: b.maxWidth < 230 ? b.maxWidth : b.maxWidth / 2 - .5,
                  child: Padding(padding: const EdgeInsets.only(right: DS.s2), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: tvSub()), Text(v, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: sk.ink))])),
                ),
            ]),
          ),
          const SizedBox(height: DS.s4),
          Row(children: [
            Expanded(child: rkButton(tv('Message'), key: const Key('tv-boss-msg'), height: 46, size: 14, onTap: () => openChat(context, widget.ask, e))),
            if (mobile.isNotEmpty) ...[const SizedBox(width: DS.s2), Expanded(child: rkButton(tv('Call'), key: const Key('tv-boss-call'), kind: RK.line, height: 46, size: 14, onTap: () => launchUrl(Uri.parse('tel:$mobile'))))],
            const SizedBox(width: DS.s2),
            Expanded(child: rkButton(w3('All Details', 'सर्व माहिती', 'पूरी जानकारी'), key: const Key('tv-boss-all'), kind: RK.line, height: 46, size: 14, onTap: all)),
          ]),
        ]),
      ),
    ]);
  }
}

class TeamTvListPane extends StatefulWidget {
  const TeamTvListPane({super.key, required this.ask, required this.scope, required this.group, this.day = '', this.q = '', this.whole = false});
  final HrAsk ask;
  final TvScope scope;
  final String group, day, q;

  /// with its day and its groups on top
  final bool whole;
  @override
  State<TeamTvListPane> createState() => _TeamTvListPaneState();
}

class _TeamTvListPaneState extends TvRead<TeamTvListPane> {
  late String g = widget.group, day = widget.day;
  List<Map> rows = [];
  bool more = false;
  final _sc = ScrollController();

  static const _tabs = ['in', 'out', 'absent', 'not', 'leave', 'unpaid', 'off', 'holiday', 'late', 'early', 'half', 'miss', 'outside', 'wait', 'all'], _always = {'all', 'in', 'out', 'absent', 'not', 'leave', 'off'}, _shots = {'in', 'out', 'late', 'early', 'outside', 'half', 'wait', 'miss'};

  @override
  HrAsk get ask => widget.ask;
  @override
  Duration? get every => day.isEmpty && rows.length <= 30 ? const Duration(seconds: 45) : null;

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_sc.position.extentAfter < 500) _next30();
    });
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Map<String, dynamic> _q(int off) => {'action': 'tvPeople', ...widget.scope.lq, 'group': g, if (widget.q.isNotEmpty) 'q': widget.q, if (day.isNotEmpty) 'day': day, 'offset': off, 'limit': 30, 'photos': _shots.contains(g)};

  @override
  Future<Map> read() async {
    final of = '$g|$day', r = await ask(_q(0));
    if (of == '$g|$day') rows = tvL(r['rows']);
    return r;
  }

  /// the next thirty, when he comes near the end
  Future<void> _next30() async {
    if (more || rows.length >= tvI(j['total']) || rows.isEmpty) return;
    more = true;
    final of = '$g|$day', n = rows.length;
    try {
      final r = await ask(_q(n));
      if (!mounted || of != '$g|$day' || rows.length != n) return;
      setState(() => rows = [...rows, ...tvL(r['rows'])]);
    } catch (_) {/* asked again when he scrolls */} finally {
      more = false;
    }
  }

  void _set({String? group, String? d}) {
    setState(() {
      if (group != null) g = group;
      if (d != null) day = d == tvS(j['today']) ? '' : d;
      rows = [];
    });
    load(fresh: true);
  }

  void _open(Map p) => tvGo<void>(context, TeamTvPerson(ask: ask, id: tvS(p['id']), name: tvS(p['name'])));

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, p = DS.page(w), counts = tvM(j['counts']), today = tvS(j['today']), gr = tvGroups[g] ?? tvGroups['all']!, side = j['side'] is Map ? j['side'] as Map : null, bottom = MediaQuery.paddingOf(context).bottom;
        Widget chip(String k) => tvPill(k == 'in' || k == 'out' ? k.toUpperCase() : tv(tvGroups[k]!.name), key: 'tv-g-$k', on: k == g, tone: k == 'all' ? '' : tvGroups[k]!.tone, n: '${tvI(k == 'all' ? counts['team'] : counts[k])}', onTap: () => k == g ? null : _set(group: k));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.whole)
            Padding(
              padding: EdgeInsets.fromLTRB(p, DS.s1, p, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (widget.q.isEmpty) TvDayBar(day: day, today: today, onDay: (d) => _set(d: d)),
                () {
                  final l = [for (final k in _tabs) if (_always.contains(k) || k == g || tvI(counts[k]) > 0) k];
                  return tvChips([for (final k in l) chip(k)], on: l.indexOf(g));
                }(),
                const SizedBox(height: DS.s2),
              ]),
            ),
          Expanded(
            child: loading && rows.isEmpty
                ? const SkeletonList(rows: 6)
                : RefreshIndicator(
                    onRefresh: load,
                    child: CustomScrollView(
                      key: const Key('tv-people'),
                      controller: _sc,
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(widget.whole ? p : 0, widget.whole ? 0 : DS.s1, p, DS.s3),
                          sliver: DecoratedSliver(
                            decoration: sk.box(radius: 20),
                            sliver: SliverClipRRect20(
                              slivers: [
                                SliverToBoxAdapter(child: _head(gr, day.isEmpty)),
                                if (err.isNotEmpty) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(DS.s3), child: InfoLine(err, bad: true, help: false))),
                                if (rows.isEmpty && err.isEmpty) SliverToBoxAdapter(child: tvEmpty(g == 'all' ? tv('Nobody was found.') : tv('Nobody in this group.'))),
                                SliverList.builder(itemCount: rows.length, itemBuilder: (context, i) => _row(rows[i], i == 0, w)),
                                if (rows.length < tvI(j['total'])) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(DS.s3), child: Text(tv('Loading more…'), textAlign: TextAlign.center, style: tvSub()))),
                              ],
                            ),
                          ),
                        ),
                        if (side != null) SliverPadding(padding: EdgeInsets.fromLTRB(widget.whole ? p : 0, 0, p, 0), sliver: SliverToBoxAdapter(child: _side(side))),
                        if (tvL(j['depts']).isNotEmpty) SliverPadding(padding: EdgeInsets.symmetric(horizontal: p), sliver: SliverToBoxAdapter(child: _foundDepts(tvL(j['depts'])))),
                        SliverToBoxAdapter(child: SizedBox(height: DS.s5 + bottom)),
                      ],
                    ),
                  ),
          ),
        ]);
      });

  Widget _head(TvGroup gr, bool now) {
    final (c, soft) = tvTone(gr.tone);
    return Container(
      decoration: BoxDecoration(color: soft, borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
      padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 1, vertical: DS.s3 - 1),
      child: Row(children: [Icon(gr.icon, size: 19, color: c), const SizedBox(width: DS.s2), Expanded(child: Text(tv(gr.head), key: const Key('tv-head'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c))), Text(tvPeople(tvI(j['total'])), key: const Key('tv-total'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c))]),
    );
  }

  Widget _row(Map p, bool first, double w) {
    if (_shots.contains(g) && g != 'in' && tvS(p['out']).isNotEmpty) return _both(p, first, w);
    return tvPerson(p, onTap: () => _open(p), site: true, first: first, photo: _shots.contains(g), context: context, day: tvS(j['day']), chat: widget.ask);
  }

  /// IN and OUT beside each other, each with its photo, and the hours
  Widget _both(Map p, bool first, double w) {
    final size = w < 340 ? 44.0 : 52.0;
    Widget one(String k) => Expanded(
          child: Row(children: [
            tvShot(context, p, k, size: size, day: tvS(j['day'])),
            const SizedBox(width: 7),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k.toUpperCase(), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tvTone(k == 'in' ? 'g' : 'o').$1)), FittedBox(fit: BoxFit.scaleDown, child: Text(tvS(p[k]).isEmpty ? '– –' : tvS(p[k]), style: tvBig(15)))])),
          ]),
        );
    final pin = tvPlace(tvS(p['place'])), pout = tvPlace(tvS(p['out_place'])), late = tvI(p['late']), early = tvI(p['early']);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('tv-p-${p['code']}'),
        onTap: () => _open(p),
        child: Container(
          padding: const EdgeInsets.fromLTRB(DS.s3 + 1, DS.s2 + 2, DS.s2 + 2, DS.s3 - 1),
          decoration: BoxDecoration(border: first ? null : Border(top: BorderSide(color: sk.hair))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(tvS(p['name']), style: tvName()), Text(tvId(p, site: true), maxLines: 1, overflow: TextOverflow.ellipsis, style: tvSub())])),
              Flexible(
                child: Wrap(spacing: 4, runSpacing: 4, alignment: WrapAlignment.end, children: [
                  if (late > 0) tvMark(tv('{0} min late', [late]), 'h'),
                  if (early > 0) tvMark(tv('Early {0} min', [early]), 'o'),
                  if (p['half'] == true) tvMark(tv('Half day'), 'h'),
                  if (p['outside'] == true) tvMark(tv('Outside'), 'r'),
                  if (p['wait'] == true) tvMark(tv('Waits'), 'y'),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, size: 21, color: sk.faint),
            ]),
            const SizedBox(height: DS.s2 + 1),
            Row(children: [
              one('in'),
              const SizedBox(width: 6),
              one('out'),
            ]),
            if (pin.isNotEmpty || pout.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: tvPlaceLine(pin == pout || pout.isEmpty ? pin : 'IN: $pin · OUT: $pout', bad: p['outside'] == true)),
          ]),
        ),
      ),
    );
  }

  /// beside a list of who is not here: the week before, what is coming, who came on a day off
  Widget _side(Map s) {
    Widget mini(Map p, bool first, List<Widget> end, {String line = ''}) => tvRow(first: first, onTap: tvS(p['id']).isEmpty ? null : () => _open(p), lead: tvFace(p), name: tvS(p['name']), lines: [Text(tvId(p), style: tvSub()), if (line.isNotEmpty) Text(line, style: tvSub())], end: end);
    if (s['week'] is List) {
      final wk = (s['week'] as List).whereType<List>().toList(), mx = wk.fold<num>(1, (m, w) => math.max(m, tvN(w[1]))), avg = wk.isEmpty ? 0 : wk.fold<num>(0, (n, w) => n + tvN(w[1])) / wk.length, most = tvL(s['most']);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvCard(
          child: Column(children: [
            tvTitle(Icons.trending_up_rounded, tv('Absent, last 7 days'), end: Text(tv('average {0} a day', [tvNum(avg)]), style: tvSub())),
            tvBars([for (final (i, w) in wk.indexed) (tvN(w[1]) / mx, tvFlat(i == wk.length - 1 ? const Color(0xFFCC3A28) : const Color(0xFFF3B5AB)), '${tvI(w[1])}', tvWeek3(tvS(w[0])))], h: 62),
          ]),
        ),
        if (most.isNotEmpty) tvListCard(tone: 's', head: tv('Absent most this month'), rows: [for (final (i, p) in most.indexed) mini(p, i == 0, [Text(tvNum(p['days']), style: tvBig(16, c: tvTone('r').$1)), Text(tv('days'), style: tvSub())])]),
      ]);
    }
    if (s['coming'] is List) {
      final c = tvL(s['coming']);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvListCard(tone: 'b', icon: Icons.event_rounded, head: tv('Coming up – next 30 days'), count: '${c.length}', rows: c.isEmpty ? [tvEmpty(tv('No leave is coming.'))] : [for (final (i, p) in c.indexed) mini(p, i == 0, [tvMark(p['status'] == 'approved' ? tv('Approved') : tv('Waiting'), p['status'] == 'approved' ? 'g' : 'y')], line: '${tvSpan(tvS(p['from']), tvS(p['to']))} · ${tvS(p['part']).isNotEmpty && p['part'] != 'full' ? tv('Half day') : tvDays(p['days'])}')]),
        tvNote(tv('Unpaid = the leave was approved, but there was no balance left on that day.'), icon: Icons.info_outline_rounded),
      ]);
    }
    final worked = tvL(s['worked']), nx = s['next'] is List ? (s['next'] as List).whereType<List>().toList() : const <List>[], hol = s['holiday'] is Map ? s['holiday'] as Map : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tvListCard(tone: 's', icon: Icons.work_rounded, head: tv('Came on a weekly off or holiday – this month'), rows: worked.isEmpty ? [tvEmpty(tv('Nobody.'))] : [for (final (i, p) in worked.indexed) mini(p, i == 0, [Text(tvNum(p['days']), style: tvBig(16, c: tvTone('g').$1)), Text(tv('days'), style: tvSub())])]),
      tvCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tvTitle(Icons.calendar_month_rounded, tv('Next weekly offs')), if (nx.isEmpty) Text('–', style: tvSub()), for (final d in nx) tvLine(tvDay(tvS(d[0])), tvPeople(tvI(d[1]))), if (hol != null) tvLine(tv('Next holiday'), '${hol['name']}, ${tvDm(tvS(hol['day']))}')])),
    ]);
  }

  Widget _foundDepts(List<Map> d) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        tvSection(tv('Departments'), more: '${d.length}'),
        tvCard(pad: EdgeInsets.zero, child: Column(children: [for (final (i, x) in d.indexed) tvRow(first: i == 0, onTap: () => tvGo<void>(context, TeamTvDept(ask: ask, scope: widget.scope, id: tvS(x['id']), name: tvS(x['name']))), lead: Icon(Icons.apartment_rounded, color: sk.link), name: tvS(x['name']), lines: [Text(tvPeople(tvI(x['n'])), style: tvSub())])])),
      ]);
}

/// a list's slivers in one card (its corners are the card's)
class SliverClipRRect20 extends StatelessWidget {
  const SliverClipRRect20({super.key, required this.slivers});
  final List<Widget> slivers;
  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(slivers: slivers);
}

/* ───────── SEARCH ───────── */
class TeamTvSearch extends StatefulWidget {
  const TeamTvSearch({super.key, required this.ask, this.scope = const TvScope()});
  final HrAsk ask;
  final TvScope scope;
  @override
  State<TeamTvSearch> createState() => _TeamTvSearchState();
}

class _TeamTvSearchState extends State<TeamTvSearch> {
  /// what he searched – while the app runs, never on the phone
  static final List<String> _recent = [];
  final c = TextEditingController();
  Timer? _t;
  Map j = const {};
  bool busy = false;
  String err = '', asked = '';

  @override
  void dispose() {
    _t?.cancel();
    c.dispose();
    super.dispose();
  }

  void _typed(String v) {
    _t?.cancel();
    setState(() {});
    if (v.trim().length < 2) return setState(() => j = const {});
    _t = Timer(const Duration(milliseconds: 350), _go);
  }

  Future<void> _go() async {
    final q = c.text.trim();
    if (q.length < 2) return;
    setState(() {
      busy = true;
      asked = q;
    });
    try {
      final r = await widget.ask({'action': 'tvPeople', 'group': 'all', 'q': q, 'limit': 30, ...widget.scope.q});
      if (!mounted || asked != q) return;
      setState(() {
        j = r;
        busy = false;
        err = '';
      });
    } catch (e) {
      if (mounted && asked == q) {
        setState(() {
          busy = false;
          err = errText(e);
        });
      }
    }
  }

  void _keep() {
    final q = c.text.trim();
    if (q.length < 2) return;
    _recent
      ..remove(q)
      ..insert(0, q);
    if (_recent.length > 8) _recent.removeLast();
  }

  void _open(Widget p) {
    _keep();
    tvGo<void>(context, p);
  }

  @override
  Widget build(BuildContext context) {
    final rows = tvL(j['rows']), bosses = rows.where((p) => tvI(p['team']) > 0).toList(), depts = tvL(j['depts']), q = c.text.trim();
    return TvPage(
      title: tv('Search'),
      sub: widget.scope.name,
      child: LayoutBuilder(builder: (context, box) {
        final p = DS.page(box.maxWidth);
        return ListView(padding: EdgeInsets.fromLTRB(p, DS.s1, p, DS.s6 + MediaQuery.paddingOf(context).bottom), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, children: [
          Container(
            decoration: BoxDecoration(color: sk.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD9AC45), width: 1.4)),
            child: TextField(
              key: const Key('tv-q'),
              controller: c,
              autofocus: true,
              onChanged: _typed,
              onSubmitted: (_) => _go(),
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 15.5, color: sk.ink),
              decoration: InputDecoration(
                hintText: tv('Name, code, designation or site'),
                hintStyle: tvSub(null, 14),
                prefixIcon: Icon(Icons.search_rounded, color: sk.link),
                suffixIcon: q.isEmpty ? null : IconButton(key: const Key('tv-q-clear'), tooltip: tv('Clear'), icon: Icon(Icons.close_rounded, color: sk.faint), onPressed: () => setState(() {
                      c.clear();
                      j = const {};
                    })),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(horizontal: DS.s3, vertical: DS.s3 + 2),
              ),
            ),
          ),
          const SizedBox(height: DS.s3),
          if (err.isNotEmpty) InfoLine(err, bad: true, help: false),
          if (busy && rows.isEmpty) const SkeletonList(rows: 3),
          if (q.length >= 2 && !busy && j.isNotEmpty && rows.isEmpty && depts.isEmpty) tvCard(child: tvEmpty(tv('Nobody was found.'))),
          if (rows.isNotEmpty && q.length >= 2) ...[
            tvSection(tv('People'), more: '${tvI(j['total'])}', key: 'tv-q-all', onTap: () => _open(TeamTvList(ask: widget.ask, scope: widget.scope, group: 'all', q: q))),
            tvCard(
              pad: EdgeInsets.zero,
              child: Column(children: [
                for (final (i, p) in rows.take(12).indexed)
                  tvPerson(p, first: i == 0, site: true, chat: widget.ask, onTap: () => _open(TeamTvPerson(ask: widget.ask, id: tvS(p['id']), name: tvS(p['name'])))),
              ]),
            ),
          ],
          if (bosses.isNotEmpty && q.length >= 2) ...[
            tvSection(tv('Reporting Managers'), more: '${bosses.length}'),
            tvCard(pad: EdgeInsets.zero, child: Column(children: [for (final (i, p) in bosses.indexed) tvRow(key: Key('tv-qb-${p['code']}'), first: i == 0, onTap: () => _open(TeamTvHome(ask: widget.ask, scope: TvScope(boss: tvS(p['id']), bossName: tvS(p['name'])))), lead: tvFace(p), name: tvS(p['name']), lines: [Text(tv('Team of {0}', [p['team']]), style: tvSub())])])),
          ],
          if (depts.isNotEmpty && q.length >= 2) ...[
            tvSection(tv('Departments'), more: '${depts.length}'),
            tvCard(pad: EdgeInsets.zero, child: Column(children: [for (final (i, x) in depts.indexed) tvRow(first: i == 0, onTap: () => _open(TeamTvDept(ask: widget.ask, scope: widget.scope, id: tvS(x['id']), name: tvS(x['name']))), lead: Icon(Icons.apartment_rounded, color: sk.link), name: tvS(x['name']), lines: [Text(tvPeople(tvI(x['n'])), style: tvSub())])])),
          ],
          if (q.length < 2) Padding(padding: const EdgeInsets.fromLTRB(DS.s1, 0, 0, DS.s3), child: Text(tv('Type at least 2 letters.'), style: tvSub())),
          if (_recent.isNotEmpty) ...[
            tvSection(tv('Recent'), more: tv('Clear'), key: 'tv-recent-clear', onTap: () => setState(_recent.clear)),
            Wrap(spacing: DS.s2, runSpacing: DS.s2, children: [
              for (final r in _recent)
                tvPill(r, key: 'tv-r-$r', icon: Icons.history_rounded, onTap: () {
                  c.text = r;
                  _go();
                }),
            ]),
          ],
        ]);
      }),
    );
  }
}

/* ───────── FILTERS ───────── */
const _kFilter = 'tvFilter';
Future<void> tvFilters(BuildContext context, HrAsk ask, TvScope scope, {String day = ''}) async {
  final s = await showSheet<TvScope>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: sk.dark ? sk.card : const Color(0xFFF8F9FD),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (c) => _Filters(ask: ask, scope: scope, day: day),
  );
  if (s != null && context.mounted) await tvGo<void>(context, TeamTvList(ask: ask, scope: s, group: 'all', day: day));
}

class _Filters extends StatefulWidget {
  const _Filters({required this.ask, required this.scope, required this.day});
  final HrAsk ask;
  final TvScope scope;
  final String day;
  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  late TvScope s = widget.scope;
  List<Map>? depts;
  List<Map> sites = const [], bosses = const [];
  bool total = false, allDepts = false, saved = false;
  Map? kept;
  String err = '', show = '';
  Timer? _t;
  int _n = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final a = await Future.wait([
        widget.ask({'action': 'tvDepts'}),
        widget.ask({'action': 'tvPeople', 'group': 'all', 'sort': 'team', 'limit': 60}),
        widget.ask({'action': 'tvHome'}),
      ]);
      final k = await HrCache.read(_kFilter); // (his own saved filter – sealed on the phone, as the pages' answers; only which boxes he ticked)
      if (!mounted) return;
      setState(() {
        depts = tvL(a[0]['rows']);
        bosses = tvL(a[1]['rows']).where((p) => tvI(p['team']) > 0).toList();
        sites = tvL(a[2]['sites']);
        total = tvM(a[2]['can'])['total'] == true;
        kept = k;
      });
      _count();
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    }
  }

  void _set(TvScope x) {
    setState(() {
      s = x;
      saved = false;
    });
    _count();
  }

  /// how many the button will show
  void _count() {
    _t?.cancel();
    final my = ++_n;
    _t = Timer(const Duration(milliseconds: 300), () async {
      try {
        final r = await widget.ask({'action': 'tvPeople', 'group': 'all', 'limit': 1, ...s.lq, if (widget.day.isNotEmpty) 'day': widget.day});
        if (mounted && my == _n) setState(() => show = tvPeople(tvI(r['total'])));
      } catch (_) {/* the button says only "Show" */}
    });
  }

  List<String> _tog(List<String> l, String k) => l.contains(k) ? [for (final x in l) if (x != k) x] : [...l, k];

  void _save() {
    HrCache.put(_kFilter, {'site': s.site, 'siteName': s.siteName, 'depts': s.depts, 'boss': s.boss, 'bossName': s.bossName, 'groups': s.groups, 'flags': s.flags, 'pct': s.pct});
    setState(() => saved = true);
  }

  void _use(Map k) {
    List<String> l(Object? v) => v is List ? [for (final x in v) '$x'] : const [];
    _set(TvScope(site: tvS(k['site']), siteName: tvS(k['siteName']), depts: l(k['depts']), boss: tvS(k['boss']), bossName: tvS(k['bossName']), groups: l(k['groups']), flags: l(k['flags']), pct: tvI(k['pct'])));
  }

  Future<void> _boss() async {
    final p = await showSheet<Map>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: sk.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .7),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(DS.s4), children: [
          Text(tv('Reporting Manager'), style: tvBig(17)),
          tvRow(key: const Key('tv-fb-any'), first: true, lead: Icon(Icons.groups_rounded, color: sk.link), name: tv('Anybody'), onTap: () => Navigator.pop(c, const {'id': ''})),
          for (final b in bosses) tvRow(key: Key('tv-fb-${b['code']}'), lead: tvFace(b), name: tvS(b['name']), lines: [Text(tv('Team of {0}', [b['team']]), style: tvSub())], onTap: () => Navigator.pop(c, b)),
        ]),
      ),
    );
    if (p != null) _set(s.copy(boss: tvS(p['id']), bossName: tvS(p['name'])));
  }

  Widget _chip(String t, bool on, VoidCallback f, {required String key, String tone = ''}) => tvPill(t, key: key, on: on, tone: tone, icon: on ? Icons.check_rounded : null, onTap: f);
  Widget _part(String t, Widget child) => Container(padding: const EdgeInsets.symmetric(vertical: DS.s3), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: sk.hair))), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(t, style: tvName(14)), const SizedBox(height: DS.s2 + 1), child]));
  Widget _wrap(List<Widget> k) => Wrap(spacing: DS.s2, runSpacing: DS.s2, children: k);

  @override
  Widget build(BuildContext context) {
    final d = depts ?? const <Map>[], shown = allDepts || d.length <= 8 ? d : d.take(7).toList();
    Widget groups(List<String> l) => _wrap([for (final k in l) _chip(k == 'in' || k == 'out' ? k.toUpperCase() : tv(tvGroups[k]!.name), s.groups.contains(k), () => _set(s.copy(groups: _tog(s.groups, k))), key: 'tv-f-$k', tone: tvGroups[k]!.tone)]);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(DS.s4, DS.s2, DS.s3, 0), child: Row(children: [Expanded(child: Text(tv('Filters'), style: tvBig(19))), tvLink(tv('Clear all'), key: 'tv-f-clear', onTap: () => _set(const TvScope()))])),
        Flexible(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(DS.s4, 0, DS.s4, DS.s3), children: [
            if (err.isNotEmpty) InfoLine(err, bad: true, help: false) else if (depts == null) const SkeletonList(rows: 3) else ...[
              if (kept != null) _part(tv('Saved filter'), _wrap([_chip(tv('Saved filter'), false, () => _use(kept!), key: 'tv-f-kept')])),
              if (sites.length > 1) _part(tv('Site'), _wrap([for (final z in sites) _chip(tvS(z['name']), s.site == z['code'], () => _set(s.site == z['code'] ? s.copy(site: '', siteName: '') : s.copy(site: tvS(z['code']), siteName: tvS(z['name']))), key: 'tv-f-site-${z['code']}')])),
              _part(tv('Department'), _wrap([for (final x in shown) _chip(tvS(x['name']).isEmpty ? tv('No department') : tvS(x['name']), s.depts.contains(tvS(x['id'])), () => _set(s.copy(depts: _tog(s.depts, tvS(x['id'])))), key: 'tv-f-d-${x['id']}'), if (shown.length < d.length) _chip('+ ${d.length - shown.length} ${tv('More')}', false, () => setState(() => allDepts = true), key: 'tv-f-dmore')])),
              _part(
                tv('Reporting Manager'),
                Material(
                  color: sk.card,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    key: const Key('tv-f-boss'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: _boss,
                    child: Container(height: 50, padding: const EdgeInsets.symmetric(horizontal: DS.s3 + 2), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: sk.line)), child: Row(children: [Icon(Icons.person_search_rounded, size: 21, color: sk.link), const SizedBox(width: DS.s3 - 2), Expanded(child: Text(s.boss.isEmpty ? tv('Anybody') : s.bossName, style: tvName(14))), Icon(Icons.expand_more_rounded, color: sk.faint)])),
                  ),
                ),
              ),
              _part(tv('Today'), groups(const ['in', 'out', 'absent', 'not', 'leave', 'unpaid', 'off', 'holiday'])),
              _part(
                tv('Needs attention'),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  groups(const ['late', 'early', 'miss', 'outside']),
                  const SizedBox(height: DS.s2),
                  _wrap([_chip(tv('No reporting manager'), s.flags.contains('loose'), () => _set(s.copy(flags: _tog(s.flags, 'loose'))), key: 'tv-f-loose'), if (total) _chip(tv('Salary not set'), s.flags.contains('nopay'), () => _set(s.copy(flags: _tog(s.flags, 'nopay'))), key: 'tv-f-nopay')]),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: DS.s3),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [Expanded(child: Text(tv('Attendance this month'), style: tvName(14))), Text(s.pct == 0 ? tv('Everybody') : tv('Below {0} %', [s.pct]), key: const Key('tv-f-pctw'), style: tvName(13.5))]),
                  Slider(key: const Key('tv-f-pct'), value: s.pct.toDouble(), min: 0, max: 100, divisions: 20, activeColor: sk.dark ? sk.link : const Color(0xFF1C2F5B), onChanged: (v) => _set(s.copy(pct: v.round()))),
                ]),
              ),
            ],
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(DS.s4, DS.s3 - 2, DS.s4, DS.s3),
          decoration: BoxDecoration(color: sk.card, border: Border(top: BorderSide(color: sk.hair))),
          child: Row(children: [
            Expanded(flex: 4, child: OutlinedButton(key: const Key('tv-f-save'), onPressed: depts == null ? null : _save, style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 6), side: BorderSide(color: sk.line), foregroundColor: sk.ink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: FittedBox(fit: BoxFit.scaleDown, child: Text(saved ? tv('Saved') : tv('Save filter'), style: const TextStyle(fontWeight: FontWeight.w700))))),
            const SizedBox(width: DS.s3 - 2),
            Expanded(flex: 6, child: tvButton(show.isEmpty ? tv('Show') : tv('Show {0}', [show]), key: 'tv-f-go', onTap: depts == null ? null : () => Navigator.pop(context, s))),
          ]),
        ),
      ]),
    );
  }
}
