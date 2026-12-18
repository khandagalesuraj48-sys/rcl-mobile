// (3.216.0 – his words of 15-12-2026: "je je reporting manager asstat n tyana tyanche team che daily attendace baghta yaw ani jewa
// employee leave apply krto regularize krto tya weli tya employee cha histery samjaw las 3 month 2 month 1 month … approval detana ek tya
// employee chi histry bghta yeil") the app's own screens: My team on a day (IN / OUT with where, late by how much); a person's last 1, 2,
// 3 months; a request of his team (To approve) with his last 3 months on its card and opened with all of it – decided there.
// Made-up people and days. Pictures: t216_* (tag golden).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_reqs.dart' show AttendRegsScreen;
import 'package:rcl_mobile/screens/hr_me.dart' show MyTeamScreen;
import 'package:rcl_mobile/screens/hr_office.dart' show ApprovalsScreen;
import 'package:rcl_mobile/screens/team_hist.dart' show teamRangeForTest;
import 'package:rcl_mobile/ui/hr_skin.dart' show hrRoute;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, pics, settle;

const _today = '2026-12-15';

/// the period asked – as rcl-hr's periodOf (today 15 Dec 2026)
(DateTime, DateTime, String) span(Map<String, dynamic> b) {
  final to = DateTime.utc(2026, 12, 15), p = '${b['period'] ?? b['months'] ?? '3'}';
  if (p == 'this') return (DateTime.utc(2026, 12, 1), to, p);
  if (p == 'last') return (DateTime.utc(2026, 11, 1), DateTime.utc(2026, 11, 30), p);
  if (p == 'custom') return (DateTime.parse('${b['from']}T00:00:00Z'), DateTime.parse('${b['to']}T00:00:00Z'), p);
  final n = int.tryParse(p) ?? 3;
  return (DateTime.utc(2026, 12 - n, 16), to, p);
}

/// a person's days of a period: a Sunday off, two holidays, his leave, days absent, a half day, days late
Map<String, dynamic> person(Map<String, dynamic> b, {required Set<String> lv, required Set<String> ab, required Set<String> half, required Map<String, int> late}) {
  final (from, to, p) = span(b);
  String k(DateTime d) => d.toIso8601String().substring(0, 10);
  const hol = {'2026-10-02', '2026-11-10'};
  final cal = <String, Map<String, dynamic>>{}, tot = <String, num>{'present': 0, 'absent': 0, 'half': 0, 'late': 0, 'leave': 0, 'leave_unpaid': 0};
  for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
    final day = k(d), code = d.weekday == DateTime.sunday ? 'WO' : hol.contains(day) ? 'H' : lv.contains(day) ? 'L' : ab.contains(day) ? 'A' : half.contains(day) ? 'HD' : 'P';
    final lm = code == 'P' ? (late[day] ?? 0) : 0, mo = day.substring(0, 7);
    final m = cal.putIfAbsent(mo, () => {'month': mo, 'days': <Map<String, dynamic>>[], 'totals': <String, num>{'present': 0, 'absent': 0, 'leave': 0, 'late': 0}});
    (m['days'] as List).add({'day': day, 'code': code, 'late_min': lm});
    final mt = m['totals'] as Map<String, num>;
    void add(String key, num v) {
      tot[key] = tot[key]! + v;
      if (mt.containsKey(key)) mt[key] = mt[key]! + v;
    }

    if (code == 'P') add('present', 1);
    if (code == 'HD') {
      add('half', 1);
      add('present', .5);
    }
    if (code == 'A') add('absent', 1);
    if (code == 'L') add('leave', 1);
    if (lm > 0) add('late', 1);
  }
  return {'ok': true, 'period': p, 'from': k(from), 'to': k(to), 'today': _today, 'reg_limit': 3, 'totals': tot, 'cal': cal.values.toList()};
}

Map<String, dynamic> amit(Map<String, dynamic> b) {
  final h = person(b,
      lv: {'2026-10-19', '2026-10-20', '2026-11-27'},
      ab: {'2026-10-06', '2026-11-14', '2026-12-08'},
      half: {'2026-11-21'},
      late: {'2026-09-22': 18, '2026-10-05': 25, '2026-10-13': 15, '2026-10-28': 32, '2026-11-03': 20, '2026-11-17': 16, '2026-11-24': 41, '2026-12-02': 22, '2026-12-09': 17});
  final f = '${h['from']}', t = '${h['to']}';
  bool inWin(String d) => d.compareTo(f) >= 0 && d.compareTo(t) <= 0;
  return h
    ..['emp'] = {'id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'designation': 'Site Engineer', 'site': 'S1', 'site_name': 'VTR NH 848'}
    ..['leave'] = [
      {'id': 41, 'from': '2026-11-27', 'to': '2026-11-27', 'days': 1, 'part': 'full', 'reason': 'Fever – doctor visit', 'status': 'approved'},
      {'id': 40, 'from': '2026-11-12', 'to': '2026-11-12', 'days': 1, 'part': 'full', 'reason': 'Personal work', 'status': 'refused'},
      {'id': 39, 'from': '2026-10-19', 'to': '2026-10-20', 'days': 2, 'part': 'full', 'reason': 'Family function in the village', 'status': 'approved'},
    ].where((x) => inWin('${x['to']}')).toList()
    ..['regs'] = [
      {'id': 63, 'day': '2026-12-03', 'in_time': '08:58', 'out_time': '', 'reason': 'Network issue at site', 'status': 'refused'},
      {'id': 62, 'day': '2026-11-18', 'in_time': '', 'out_time': '18:15', 'reason': 'Phone battery died', 'status': 'approved'},
      {'id': 61, 'day': '2026-10-27', 'in_time': '09:00', 'out_time': '', 'reason': 'Forgot IN – meeting at the batching plant', 'status': 'approved'},
    ].where((x) => inWin('${x['day']}')).toList()
    ..['balance'] = {'paid': 6.5, 'comp_off': 1};
}

Map<String, dynamic> ravi(Map<String, dynamic> b) {
  final h = person(b, lv: {'2026-11-02'}, ab: {'2026-10-23', '2026-12-01'}, half: {}, late: {'2026-10-08': 12, '2026-10-29': 19, '2026-11-11': 24, '2026-11-19': 15, '2026-12-04': 30, '2026-12-11': 14});
  final f = '${h['from']}', t = '${h['to']}';
  bool inWin(String d) => d.compareTo(f) >= 0 && d.compareTo(t) <= 0;
  return h
    ..['emp'] = {'id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'designation': 'Surveyor', 'site': 'S1', 'site_name': 'VTR NH 848'}
    ..['leave'] = [
      {'id': 44, 'from': '2026-11-02', 'to': '2026-11-02', 'days': 1, 'part': 'full', 'reason': 'Bank work', 'status': 'approved'},
    ].where((x) => inWin('${x['to']}')).toList()
    ..['regs'] = [
      {'id': 11, 'day': '2026-12-10', 'in_time': '', 'out_time': '18:30', 'reason': 'Forgot OUT – phone was switched off', 'status': 'pending'},
      {'id': 71, 'day': '2026-12-04', 'in_time': '09:05', 'out_time': '', 'reason': 'Gate register – came with the survey team', 'status': 'approved'},
      {'id': 70, 'day': '2026-11-06', 'in_time': '', 'out_time': '18:40', 'reason': 'Forgot OUT', 'status': 'approved'},
    ].where((x) => inWin('${x['day']}')).toList()
    ..['balance'] = {'paid': 4, 'comp_off': 0};
}

/// the strip on a request's card: his last 3 months – the same numbers as his history
Map<String, dynamic> h3(Map<String, dynamic> h) {
  final t = h['totals'] as Map, regs = h['regs'] as List;
  return {'present': t['present'], 'absent': t['absent'], 'late': t['late'], 'leave': t['leave'], 'regs': regs.length, 'regs_no': regs.where((x) => '${(x as Map)['status']}' == 'refused').length};
}

/// the person asked
Map<String, dynamic> hist(Map<String, dynamic> b) => '${b['id']}' == '32' ? ravi(b) : amit(b);

void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester t, {double tall = 2340}) {
    t.view.physicalSize = Size(1080, tall);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Future<FakeServer> start(WidgetTester t) async {
    AttendKit.kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrTeamToday = _today
      ..hrHistory = hist;
    srv.hrTeamPeople = [
      {'id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'designation': 'Site Engineer', 'now': 'late', 'in': '09:22', 'out': '', 'late_min': 22, 'place': 'Km 42 camp office', 'month': {'present': 9, 'absent': 1, 'leave': 0, 'late': 3}, 'papers_missing': 0},
      {'id': 38, 'code': 'E00038', 'name': 'Mahesh Gaikwad', 'designation': 'Foreman', 'now': 'in', 'in': '08:41', 'out': '', 'late_min': 0, 'place': 'Batching plant', 'month': {'present': 11, 'absent': 0, 'leave': 1, 'late': 0}, 'papers_missing': 0},
      {'id': 36, 'code': 'E00036', 'name': 'Pooja Jadhav', 'designation': 'Store Keeper', 'now': 'leave', 'in': '', 'out': '', 'late_min': 0, 'why': 'Leave · 14 – 16 Dec', 'month': {'present': 9, 'absent': 0, 'leave': 3, 'late': 1}, 'papers_missing': 0},
      {'id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'designation': 'Surveyor', 'now': 'not', 'in': '', 'out': '', 'late_min': 0, 'month': {'present': 10, 'absent': 1, 'leave': 0, 'late': 2}, 'papers_missing': 1},
      {'id': 35, 'code': 'E00035', 'name': 'Sneha Kulkarni', 'designation': 'Lab Technician', 'now': 'in', 'in': '08:52', 'out': '', 'late_min': 0, 'place': 'QC lab – Km 40', 'month': {'present': 12, 'absent': 0, 'leave': 0, 'late': 0}, 'papers_missing': 0},
      {'id': 41, 'code': 'E00041', 'name': 'Vijay Bhosale', 'designation': 'Operator', 'now': 'late', 'in': '09:48', 'out': '', 'late_min': 48, 'place': 'Outside every work place – 2.1 km from Km 42 camp office', 'outside': true, 'month': {'present': 10, 'absent': 2, 'leave': 0, 'late': 5}, 'papers_missing': 0},
    ];
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 12, 15, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    if (find.byKey(Key(key)).evaluate().isEmpty) await t.scrollUntilVisible(find.byKey(Key(key)), 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(Key(key)));
    await settle(t, 300);
    await clearOfBar(t, find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await net(t);
  }

  Future<void> myTeam(WidgetTester t) async {
    await tapKey(t, 'nav-me');
    await tapKey(t, 'me-team');
    await t.tap(find.byKey(const Key('me-team-mine')));
    await net(t);
  }

  testWidgets('(3.216.0) My team: the day, each person\'s IN / OUT with where and how late; a person → his last 3 / 1 months', (t) async {
    phone(t);
    final srv = await start(t);
    await myTeam(t);
    expect(find.byKey(const Key('team-daybar')), findsOneWidget);
    expect(find.text('IN 09:22'), findsOneWidget);
    expect(find.text('22 min late'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_my_team.png'));
    await tapKey(t, 'team-count-late');
    expect(find.byKey(const Key('team-only')), findsOneWidget);
    expect(find.text('Mahesh Gaikwad'), findsNothing, reason: 'only the late ones');
    await tapKey(t, 'team-only-x');
    await tapKey(t, 'team-E00031');
    // (3.241.0 – his words: "adhi by default current month war asel te dakhwel") this month at first
    expect(srv.hrHistAsked.last['period'], 'this', reason: 'this month at first');
    expect(find.byKey(const Key('th-periods')), findsOneWidget);
    for (final k in ['this', 'last', '1', '2', '3', 'custom']) {
      expect(find.byKey(Key('th-p-$k')), findsOneWidget, reason: 'the period $k');
    }
    await tapKey(t, 'th-p-3');
    expect(srv.hrHistAsked.last['period'], '3');
    expect(find.byKey(const Key('th-cal-2026-12')), findsOneWidget);
    phone(t, tall: 2340 * 2.05);
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_history_3m.png'));
    phone(t);
    await settle(t, 400);
    await t.drag(find.byKey(const Key('th-page')), const Offset(0, 2000));
    await settle(t, 600);
    await tapKey(t, 'th-p-1');
    expect(srv.hrHistAsked.last['period'], '1');
    expect(find.byKey(const Key('th-cal-2026-10')), findsNothing, reason: 'one month: 16 Nov – 15 Dec');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_history_1m.png'));
    // (his words: "last month current month or manual pn") this month, last month, dates he chooses
    await tapKey(t, 'th-p-this');
    expect(srv.hrHistAsked.last['period'], 'this');
    expect(find.text('1 Dec 2026 – 15 Dec 2026'), findsOneWidget);
    expect(find.byKey(const Key('th-cal-2026-11')), findsNothing, reason: 'this month only');
    await tapKey(t, 'th-p-last');
    expect(srv.hrHistAsked.last['period'], 'last');
    expect(find.text('1 Nov 2026 – 30 Nov 2026'), findsOneWidget);
    expect(find.byKey(const Key('th-cal-2026-12')), findsNothing, reason: 'last month only');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_history_last.png'));
    await tapKey(t, 'th-p-custom');
    expect(find.byType(DateRangePickerDialog), findsOneWidget, reason: 'Choose dates: the range of dates');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_history_choose.png'));
    await t.tap(find.byType(CloseButton).last);
    await settle(t, 600);
    expect(srv.hrHistAsked.last['period'], 'last', reason: 'closed: nothing asked');
    teamRangeForTest = () async => DateTimeRange(start: DateTime(2026, 10, 1), end: DateTime(2026, 10, 31));
    addTearDown(() => teamRangeForTest = null);
    await tapKey(t, 'th-p-custom');
    expect(srv.hrHistAsked.last['period'], 'custom');
    expect([srv.hrHistAsked.last['from'], srv.hrHistAsked.last['to']], ['2026-10-01', '2026-10-31']);
    expect(find.text('1 Oct 2026 – 31 Oct 2026'), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.216.0) To approve: his last 3 months on the card; opened – the request, what it does, his months; Approve there', (t) async {
    phone(t);
    final srv = await start(t);
    srv.hrTeam = 2;
    final h3a = h3(amit({'period': '3'})), h3r = h3(ravi({'period': '3'}));
    srv.hrLeaves.add({'id': 21, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'from': '2026-12-21', 'to': '2026-12-22', 'part': 'full', 'days': 2, 'reason': 'Sister\'s wedding', 'status': 'pending', 'level': 1, 'steps': [], 'note': '', 'h3': h3a});
    srv.hrRegs.add({'id': 11, 'employee_id': 32, 'code': 'E00032', 'name': 'Ravi Shinde', 'day': '2026-12-10', 'in_time': '', 'out_time': '18:30', 'out_next_day': false, 'reason': 'Forgot OUT – phone was switched off', 'status': 'pending', 'level': 1, 'steps': [], 'h3': h3r});
    await myTeam(t);
    final ask = t.widget<MyTeamScreen>(find.byType(MyTeamScreen)).ask;
    Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(AttendRegsScreen(ask: ask))).ignore();
    await net(t);
    await tapKey(t, 'regs-t-team');
    expect(find.byKey(const Key('tl-hist-21')), findsOneWidget);
    expect(find.byKey(const Key('team-hist-11')), findsOneWidget);
    await t.drag(find.byKey(const Key('regs-page')), const Offset(0, -360));
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_to_approve.png'));
    await tapKey(t, 'tl-hist-21');
    expect(find.byKey(const Key('th-asks')), findsOneWidget);
    // (3.241.0) opened from a request: this month first, back 3 months at most – no "1 month", no dates of his own
    expect(srv.hrHistAsked.last['period'], 'this');
    for (final k in ['this', 'last', '2', '3']) {
      expect(find.byKey(Key('th-p-$k')), findsOneWidget, reason: 'the period $k');
    }
    expect(find.byKey(const Key('th-p-1')), findsNothing);
    expect(find.byKey(const Key('th-p-custom')), findsNothing);
    expect(find.byKey(const Key('th-back')), findsOneWidget, reason: 'Reject · Ask · Approve in one row');
    expect(find.text('Paid leave today: 6.5 days – after this: 4.5.'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_leave_open.png'));
    phone(t, tall: 2340 * 2.3);
    await settle(t, 600);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_leave_open_all.png'));
    phone(t);
    await settle(t, 400);
    await t.tap(find.byKey(const Key('th-yes')));
    await net(t);
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'teamLeaveDecide')['decision'], 'approved', reason: 'the same decision as on the card');
    expect(find.byKey(const Key('th-page')), findsNothing, reason: 'decided – back to the list');
    await settle(t, 4000); // (the "Passed to the HR office" sign goes by itself)
    // the regularize request opened the same way
    await tapKey(t, 'team-hist-11');
    expect(find.text('His 2nd regularize request this month (the limit is 3).'), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_reg_open.png'));
  }, tags: ['golden']);

  testWidgets('(3.216.0) HR → Approvals: a leave on its Approval Workflow shows his last 3 months; opened with all of it; Approve – the step', (t) async {
    phone(t);
    final srv = await start(t);
    srv.hrWfRows = [
      {'kind': 'leave', 'what': 'Leave', 'ref': 21, 'employee_id': 31, 'code': 'E00031', 'name': 'Amit Pawar', 'site': 'S1', 'text': '21-12-2026 to 22-12-2026 · 2 days', 'reason': 'Sister\'s wedding',
        'from': '2026-12-21', 'to': '2026-12-22', 'days': 2, 'part': 'full', 'step': 0, 'of': 3, 'h3': h3(amit({'period': '3'})),
        'chain': [{'name': 'Sujit Mule', 'what': 'Approval', 'here': true}, {'name': 'Site HR – Neha Deshmukh', 'what': 'Verification'}, {'name': 'HO HR', 'what': 'Approval'}]},
    ];
    await myTeam(t);
    final ask = t.widget<MyTeamScreen>(find.byType(MyTeamScreen)).ask;
    Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(ApprovalsScreen(ask: ask))).ignore();
    await net(t);
    expect(srv.hrSent.where((x) => x['action'] == 'wfMine').last['h3'], 'this', reason: '(3.241.0) the list asks for the line – this month');
    expect(find.byKey(const Key('wf-hist-leave:21')), findsOneWidget);
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/t216_approvals.png'));
    await tapKey(t, 'wf-hist-leave:21');
    expect(find.byKey(const Key('th-asks')), findsOneWidget);
    expect(srv.hrHistAsked.last['id'], 31);
    await t.tap(find.byKey(const Key('th-yes')));
    await net(t);
    expect(srv.hrSent.lastWhere((x) => x['action'] == 'wfDecide')['ok'], true, reason: 'the step – as on its card');
    expect(find.byKey(const Key('th-page')), findsNothing, reason: 'decided – back to Approvals');
    expect(find.byKey(const Key('wf-leave:21')), findsNothing);
  }, tags: ['golden']);
}
