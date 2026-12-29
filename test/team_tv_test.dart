// (27-12-2026 – his Final Plan "My Team" and the 16 approved pictures; rcl-hr step 44) MY TEAM – THE WHOLE CHAIN. The screens are fed with what rcl-hr itself answered for a made-up company of 150 people
// (rcl-hr test/rig/tv_record.js on its local test database → test/fixtures/tv/answers.json.gz): a manager without any salary permission, the same manager with it, and the director of three sites.
//   1. the numbers on the screen are the server's; a number pressed opens ITS list – one group, never mixed, as many as the number said; the next thirty come when he scrolls;
//   2. no permission – no salary, no ₹, no Salary tab anywhere; with it – Estimated / Final, "the total is not complete", "Salary not configured", Tell HR – never a guessed amount;
//   3. a person: today, his month as a calendar, his leave; the sites, the departments, the chain as a list and as a map, compare, the team's calendar, today live, search, filters;
//   4. not on for him / an HR server of before: the My team of before; 5. every word in three languages; 6. from 280 to 1100 wide, big text, dark – nothing runs over; 7. nothing goes on asking after the page is closed.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart' show ApiError;
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/hr_cache.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/report_share.dart';
import 'package:rcl_mobile/core/team_tv.dart';
import 'package:rcl_mobile/core/tv_words.dart';
import 'package:rcl_mobile/screens/hr_me.dart' show MyTeamScreen;
import 'package:rcl_mobile/screens/my_docs.dart' show FileViewer;
import 'package:rcl_mobile/screens/team_tv.dart';
import 'package:rcl_mobile/screens/team_tv_more.dart';
import 'package:rcl_mobile/screens/team_tv_person.dart';
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'fake_attend.dart';
import 'my_team_home_test.dart' as faces show face;
import 'screens_test.dart' show loadFonts, net, pics;

late Map all;
String get today => all['today'] as String;
String idOf(String k) => all['ids'][k] as String;

/// what the page asked, in one shape
String keyOf(Map q) => jsonEncode({for (final k in q.keys.map((k) => '$k').toList()..sort()) k: q[k]});

/// rcl-hr's answers for one person
class Srv {
  Srv(this.who);
  final String who;
  final List<Map> asked = [];
  final Set<String> missing = {};
  Object? fault;
  Map answer(Map q) => Map.from((all['people'][who] as Map)[keyOf(q)] as Map);
  Future<Map<String, dynamic>> call(Map<String, dynamic> q) async {
    asked.add(q);
    if (fault != null) throw fault!;
    final a = (all['people'][who] as Map)[keyOf(q)];
    if (a == null) {
      missing.add(keyOf(q));
      throw ApiError('not recorded: ${keyOf(q)}', status: 500);
    }
    if (a['_error'] != null) throw ApiError('${a['_error']}', status: a['_status'] as int, code: '${a['_code']}');
    return jsonDecode(jsonEncode(a)) as Map<String, dynamic>;
  }
}

class _Net extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client();
}

class _Client implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _Req(url);
  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Req implements HttpClientRequest {
  _Req(this.url);
  final Uri url;
  @override
  Future<HttpClientResponse> close() async {
    final n = int.tryParse(RegExp(r'(\d+)\.').firstMatch(url.pathSegments.last)?.group(1) ?? '') ?? 0, dir = Platform.environment['TV_FACES'] ?? '';
    if (dir.isNotEmpty) {
      final f = File('$dir/${n % 40}_${url.path.contains('/out/') ? 2 : url.path.contains('/in/') ? 1 : 0}.png');
      if (f.existsSync()) return _Res(f.readAsBytesSync());
    }
    return _Res(faces.face(n));
  }

  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Res extends Stream<List<int>> implements HttpClientResponse {
  _Res(this.b);
  final List<int> b;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => b.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData, {Function? onError, void Function()? onDone, bool? cancelOnError}) => Stream<List<int>>.value(b).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  late HttpOverrides? was;
  setUpAll(() async {
    await loadFonts();
    all = jsonDecode(utf8.decode(gzip.decode(File('test/fixtures/tv/answers.json.gz').readAsBytesSync()))) as Map;
  });
  setUp(() async {
    was = HttpOverrides.current;
    HttpOverrides.global = _Net();
    AttendKit.kit = FakeAttendKit();
    HrCache.who = 'x@rig|${DateTime.now().microsecondsSinceEpoch}';
  });
  tearDown(() async {
    HttpOverrides.global = was;
    AttendKit.kit = AttendKit();
  });

  void size(WidgetTester t, double w, double h, {bool dark = false, double dpr = 2}) {
    t.view.devicePixelRatio = dpr;
    t.view.physicalSize = Size(w * dpr, h * dpr);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Widget app(Widget x, {double text = 1}) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Poppins', fontFamilyFallback: const ['NotoDeva']), builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!), home: HrLook(key: UniqueKey(), child: x));
  Future<void> show(WidgetTester t, Widget x, {double text = 1}) async {
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app(x, text: text));
    await net(t, 600);
  }

  Finder k(String s) => find.byKey(Key(s));
  String text(WidgetTester t, String key) {
    final w = t.widget(k(key));
    if (w is Text) return w.data ?? w.textSpan?.toPlainText() ?? '';
    return t.widgetList<Text>(find.descendant(of: k(key), matching: find.byType(Text))).map((x) => x.data ?? x.textSpan?.toPlainText() ?? '').join(' ');
  }

  String screen(WidgetTester t) => t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? x.textSpan?.toPlainText() ?? '').join(' | ');
  Future<void> press(WidgetTester t, String key, {String list = 'tv-list'}) async {
    final near = find.byKey(Key(key), skipOffstage: false); // (a chip beside the ones shown is there, only out of sight)
    if (near.evaluate().isEmpty) await t.scrollUntilVisible(k(key), 240, scrollable: find.descendant(of: k(list).last, matching: find.byType(Scrollable)).first);
    await t.ensureVisible(near.first);
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(k(key).first);
    await net(t, 600);
  }

  Future<void> back(WidgetTester t) async {
    await t.tap(k('hr-back').last);
    await net(t, 600);
  }

  testWidgets('a manager without the salary permission: the numbers are the server\'s; each opens its own list; no salary anywhere', (t) async {
    size(t, 390, 3200);
    final s = Srv('manager'), h = s.answer({'action': 'tvHome'}), live = h['live'] as Map;
    await show(t, MyTeamScreen(ask: s.call));
    expect(text(t, 'tv-team'), '${h['team']['n']}');
    expect(text(t, 'tv-present'), '${live['present']}');
    for (final g in ['in', 'out', 'absent', 'not', 'leave', 'unpaid', 'off', 'holiday', 'late', 'early', 'miss', 'outside', 'half', 'wait']) {
      expect(text(t, 'tv-t-$g'), contains('${live[g]}'), reason: g);
    }
    expect(live['in'] + live['out'] + live['miss'], live['present'], reason: 'present = IN + OUT + missing OUT');
    expect(live['present'] + live['absent'] + live['not'] + live['leave'] + live['unpaid'] + live['off'] + live['holiday'], live['team'], reason: 'everybody once');
    expect(screen(t), isNot(contains('₹')));
    expect(screen(t).toLowerCase(), isNot(contains('salary')));
    expect(find.text('Direct'), findsOneWidget);
    // each number – its own list
    for (final g in ['in', 'absent', 'late', 'outside']) {
      await press(t, 'tv-t-$g');
      expect(text(t, 'tv-total'), tvPeople(live[g] as int), reason: g);
      final rows = (s.answer({'action': 'tvPeople', 'group': g, 'offset': 0, 'limit': 30, 'photos': g != 'absent'})['rows'] as List).cast<Map>();
      if (g == 'in' || g == 'absent') expect(rows.every((p) => p['k'] == g), isTrue, reason: 'one group, never mixed');
      if (g == 'late') expect(rows.every((p) => (p['late'] as num) > 0), isTrue);
      await back(t);
    }
    // the switch between groups inside a list
    await press(t, 'tv-t-in');
    await t.tap(k('tv-g-out'));
    await net(t, 600);
    expect(text(t, 'tv-head'), 'OUT – gone for the day');
    expect(text(t, 'tv-total'), tvPeople(live['out'] as int));
    await back(t);
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('a long list: thirty at a time, the next when he scrolls; a photo pressed – full screen, IN and OUT', (t) async {
    size(t, 390, 844);
    final s = Srv('manager'), n = s.answer({'action': 'tvHome'})['live']['in'] as int;
    expect(n, greaterThan(30));
    await show(t, TeamTvList(ask: s.call, scope: const TvScope(), group: 'in'));
    expect(s.asked.where((q) => q['action'] == 'tvPeople').length, 1);
    for (var i = 0; i < 12; i++) {
      await t.drag(k('tv-people'), const Offset(0, -900));
      await net(t, 300);
    }
    expect(s.asked.map((q) => q['offset']).toSet(), {0, 30});
    await t.drag(k('tv-people'), const Offset(0, 20000));
    await net(t, 300);
    final first = (s.answer(s.asked.first)['rows'] as List).cast<Map>().firstWhere((p) => p['in_photo'] != null);
    await t.tap(k('tv-photo-in-${first['code']}'));
    await net(t, 600);
    final v = t.widget<FileViewer>(find.byType(FileViewer));
    expect([v.title, v.files.first.name], [first['name'], 'IN ${first['in']}']);
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('with the permission: Estimated, the total not complete, a person\'s salary; no salary set – said, never guessed; HR told', (t) async {
    size(t, 390, 3600);
    final s = Srv('salary'), h = s.answer({'action': 'tvHome'}), now = h['pay']['now'] as Map;
    await show(t, MyTeamScreen(ask: s.call));
    expect(text(t, 'tv-pay-now'), tvInr(now['gross']));
    expect(text(t, 'tv-pay'), contains('Estimated'));
    expect(text(t, 'tv-nopay'), contains('the total is not complete.'));
    expect(text(t, 'tv-pay-at'), 'Last updated ${tvAt(h['pay']['counted_at'])}');
    await press(t, 'tv-pay');
    final pay = s.answer({'action': 'tvPay', 'offset': 0, 'limit': 40});
    expect(text(t, 'tv-pay-total'), tvInr(pay['now']['gross']));
    expect(text(t, 'tv-incomplete'), contains('The total is not complete.'));
    final p0 = (pay['people'] as List).cast<Map>().first;
    expect(text(t, 'tv-pp-${p0['code']}'), contains(tvInr(p0['now']['gross'])));
    await press(t, 'tv-ps-none');
    expect(find.text('Salary not configured'), findsWidgets);
    await back(t);
    // one person's: the same amounts as his page
    final one = s.answer({'action': 'tvPayOne', 'id': idOf('e1')});
    await show(t, TeamTvPerson(ask: s.call, id: idOf('e1'), name: '', tab: 's'));
    expect(text(t, 'tv-net'), tvInr(one['net']));
    expect((one['gross'] as num) - (one['deductions'] as num), one['net']);
    expect(text(t, 'tv-pay-said'), contains('Estimated – final when the payroll of the month is saved'));
    await press(t, 'tv-pprev');
    expect(s.asked.last, {'action': 'tvPayOne', 'id': idOf('e1'), 'month': '2026-11'});
    // no salary in HR
    await show(t, TeamTvPerson(ask: s.call, id: idOf('o3'), name: '', tab: 's'));
    expect(text(t, 'tv-nosalary'), contains('Salary not configured'));
    expect(screen(t), isNot(contains('₹')));
    await press(t, 'tv-tellhr');
    expect(text(t, 'tv-told'), startsWith('HR '));
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('the Salary tab only where the server gives it; the money only where it stands in the answer', (t) async {
    size(t, 390, 2400);
    final a = Srv('manager'), b = Srv('salary');
    await show(t, TeamTvPerson(ask: a.call, id: idOf('e1'), name: ''));
    expect(k('tv-tab-s'), findsNothing);
    expect(k('tv-tab-l'), findsOneWidget);
    await show(t, TeamTvDepts(ask: a.call));
    expect(k('tv-by-p'), findsNothing);
    expect(screen(t), isNot(contains('₹')));
    await show(t, TeamTvCompare(ask: a.call));
    expect(screen(t), isNot(contains('₹')));
    await show(t, TeamTvPerson(ask: b.call, id: idOf('e1'), name: ''));
    expect(k('tv-tab-s'), findsOneWidget);
    await show(t, TeamTvPay(ask: a.call));
    expect(k('tv-err'), findsOneWidget, reason: 'the server refuses it – said, nothing shown');
    expect(k('tv-pay-total'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a person: today, his month, a day pressed, the month before, his leave; his manager opens', (t) async {
    size(t, 390, 2600);
    final s = Srv('manager'), r = s.answer({'action': 'tvPerson', 'id': idOf('e1')}), e = r['emp'] as Map;
    await show(t, TeamTvPerson(ask: s.call, id: idOf('e1'), name: ''));
    expect(text(t, 'tv-title'), e['name']);
    expect(text(t, 'tv-sub'), ['My team', for (final p in r['path'] as List) p['name']].join(' › '));
    expect(text(t, 'tv-day-in'), e['in']);
    await press(t, 'tv-tab-a');
    final c = s.answer({'action': 'tvCal', 'id': idOf('e1')});
    expect(text(t, 'tv-month'), 'December 2026');
    for (final d in (c['days'] as List).cast<Map>()) {
      expect(text(t, 'tv-cd-${d['d']}'), contains(d['live'] == true && d['k'] == 'in' ? 'IN' : tvLetter('${d['l']}').$1), reason: 'day ${d['d']}');
    }
    await press(t, 'tv-cd-22');
    expect(s.asked.last, {'action': 'tvDay', 'id': idOf('e1'), 'day': '2026-12-22'});
    expect(text(t, 'tv-daycard'), contains('Tuesday, 22 Dec'));
    await press(t, 'tv-mprev');
    expect(text(t, 'tv-month'), 'November 2026');
    await press(t, 'tv-csv');
    await press(t, 'tv-tab-l');
    expect(k('tv-leaves'), findsOneWidget);
    await press(t, 'tv-tab-o');
    await press(t, 'tv-hisboss');
    expect(text(t, 'tv-title'), (r['path'] as List).last['name']);
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('the director: site by site, a site\'s departments, one department, his chain as a list and as a map', (t) async {
    size(t, 390, 4200);
    final s = Srv('director'), h = s.answer({'action': 'tvHome'});
    await show(t, MyTeamScreen(ask: s.call));
    final z = (h['sites'] as List).cast<Map>().first;
    expect(k('tv-site-${z['code']}'), findsOneWidget);
    expect(k('tv-sc-${z['code']}'), findsOneWidget);
    expect(text(t, 'tv-sc-${z['code']}'), contains('Site head: Vikram Shinde'));
    await press(t, 'tv-site-${z['code']}');
    expect(text(t, 'tv-team'), '${s.answer({'action': 'tvHome', 'site': z['code']})['team']['n']}');
    await press(t, 'tv-site-all');
    await press(t, 'tv-sc-${z['code']}');
    final d = s.answer({'action': 'tvDepts', 'site': z['code']}), rows = (d['rows'] as List).cast<Map>();
    expect(text(t, 'tv-dept-sum'), tvInr(rows.fold<num>(0, (n, x) => n + tvN((x['pay'] ?? const {})['gross']))), reason: 'the departments make the site\'s total');
    await press(t, 'tv-d-${rows.first['id']}');
    expect(text(t, 'tv-title'), rows.first['name']);
    // the chain
    await show(t, TeamTvChain(ask: s.call));
    final tree = s.answer({'action': 'tvTree'}), n = (tree['rows'] as List).length;
    expect(text(t, 'tv-sub'), startsWith('$n people · '));
    expect(k('tv-n-RCL003'), findsOneWidget);
    expect(k('tv-n-RCL005'), findsNothing, reason: 'closed: only who reports to him');
    await t.tap(k('tv-pm-RCL003'));
    await net(t, 300);
    expect(k('tv-n-RCL005'), findsOneWidget);
    await t.tap(k('tv-pm-RCL003'));
    await net(t, 300);
    expect(k('tv-n-RCL005'), findsNothing);
    await t.tap(k('tv-cmap'));
    await net(t, 300);
    await t.tap(k('tv-m-RCL003'));
    await net(t, 300);
    expect(k('tv-m-RCL005'), findsOneWidget);
    expect(text(t, 'tv-mfoot'), contains('Vikram Shinde'));
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('today live; compare the same days and the whole months, shared; the team\'s calendar opens a day; the day before', (t) async {
    size(t, 390, 3600);
    final s = Srv('manager');
    await show(t, TeamTvLive(ask: s.call));
    expect(text(t, 'tv-working'), '${s.answer({'action': 'tvLive'})['live']['in']}');
    await show(t, TeamTvCompare(ask: s.call));
    final c = s.answer({'action': 'tvCompare', 'full': false});
    expect(text(t, 'tv-cmptable'), contains('${tvNum(c['now']['present'])} ${tvNum(c['was']['present'])}'));
    var sent = '';
    final keep = shareSend;
    shareSend = (p, x, title) async {
      sent = x;
      return 'sheet';
    };
    addTearDown(() => shareSend = keep);
    await press(t, 'tv-share');
    expect(sent, contains('Present days: ${tvNum(c['now']['present'])} / ${tvNum(c['was']['present'])}'));
    await press(t, 'tv-cmp-1');
    expect(s.asked.last, {'action': 'tvCompare', 'full': true});
    await show(t, TeamTvCal(ask: s.call));
    await press(t, 'tv-tc-22');
    expect(text(t, 'tv-tcday'), contains('Tuesday, 22 Dec'));
    await press(t, 'tv-openday');
    expect(s.asked.where((q) => q['action'] == 'tvHome').last, {'action': 'tvHome', 'day': '2026-12-22'});
    expect(text(t, 'tv-present'), '${s.answer({'action': 'tvHome', 'day': '2026-12-22'})['live']['present']}');
    await press(t, 'tv-today');
    expect(s.asked.where((q) => q['action'] == 'tvHome').last, {'action': 'tvHome'});
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('search and filters: found as he types; the button says how many; saved; a wide screen – the list beside the numbers', (t) async {
    size(t, 390, 1800);
    final s = Srv('manager');
    await show(t, MyTeamScreen(ask: s.call));
    await t.tap(k('tv-search'));
    await net(t, 300);
    await t.enterText(k('tv-q'), 'ga');
    await net(t, 700);
    final r = s.answer({'action': 'tvPeople', 'group': 'all', 'q': 'ga', 'limit': 30});
    expect(k('tv-p-${(r['rows'] as List).first['code']}'), findsWidgets);
    await back(t);
    await t.tap(k('tv-filters'));
    await net(t, 700);
    await t.tap(k('tv-f-in'));
    await net(t, 700);
    final n = s.answer({'action': 'tvPeople', 'group': 'all', 'limit': 1, 'groups': ['in']})['total'] as int;
    expect(text(t, 'tv-f-go'), 'Show ${tvPeople(n)}');
    await t.tap(k('tv-f-save'));
    await t.pump(const Duration(milliseconds: 100));
    expect(HrCache.now('tvFilter')?['groups'], ['in']);
    await t.tap(k('tv-f-go'));
    await net(t, 700);
    expect(text(t, 'tv-total'), tvPeople(n));
    // a tablet: the numbers on the left, their list on the right
    size(t, 1000, 1200);
    await show(t, MyTeamScreen(ask: s.call));
    expect(k('tv-people'), findsOneWidget);
    expect(text(t, 'tv-head'), 'IN – at work now');
    await t.tap(k('tv-t-absent'));
    await net(t, 600);
    expect(text(t, 'tv-head'), 'Absent');
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  // (3.264.0 – his words of 28-12-2026: "my team madhe HO HR la sagle site, nantr Site HR la site che … agodar je banwale te pn ok aahe"; rcl-hr lib/act_tv.js officeSites – what the server lets whom see is tested there)
  testWidgets('(3.264.0) the HR office: All sites / My site beside My team – every question of it says so; a manager sees no such part', (t) async {
    size(t, 390, 3200);
    final s = Srv('manager');
    var office = <String, dynamic>{'sites': 3, 'all': true, 'team': 2};
    final asked = <Map>[];
    Future<Map<String, dynamic>> ask(Map<String, dynamic> q) async {
      asked.add(q);
      final on = q['scope'] == 'office' || office['team'] == 0, r = await s.call({...q}..remove('scope'));
      return q['action'] != 'tvHome' ? r : {...r, 'office': {...office, 'on': on}, if (on) 'heads': 7};
    }

    await show(t, MyTeamScreen(ask: ask));
    expect(find.text('Direct'), findsOneWidget, reason: 'his own team first, as before');
    expect(find.text('All sites'), findsOneWidget);
    expect(asked.every((q) => !q.containsKey('scope')), isTrue);
    asked.clear();
    await t.tap(k('team-part-office'));
    await net(t, 600);
    expect(asked, isNotEmpty);
    expect(asked.every((q) => q['scope'] == 'office'), isTrue);
    expect(find.text('Direct'), findsNothing);
    expect(text(t, 'tv-of-heads'), '7 Managers');
    expect(find.text('Managers and their teams'), findsWidgets);
    expect(screen(t), isNot(contains('₹')));
    asked.clear();
    await t.tap(k('tv-t-in'));
    await net(t, 600);
    expect(asked.every((q) => q['scope'] == 'office'), isTrue, reason: 'the list of a number too');
    await back(t);
    await t.tap(k('team-part-mine'));
    await net(t, 600);
    expect(find.text('Direct'), findsOneWidget);
    // a Site HR nobody reports to: his site by itself, no empty "My team"
    HrCache.who = 'sitehr@rig|1';
    office = {'sites': 1, 'all': false, 'team': 0};
    await show(t, MyTeamScreen(ask: ask));
    expect(k('team-part-mine'), findsNothing);
    expect(find.text('My site'), findsOneWidget);
    expect(find.text('Managers and their teams'), findsWidgets);
    // a manager: no such part
    HrCache.who = 'mgr@rig|1';
    await show(t, MyTeamScreen(ask: s.call));
    expect(k('team-part-office'), findsNothing);
    expect(s.missing, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('not on for him, or an HR server of before: the My team of before; known – not asked again', (t) async {
    size(t, 390, 844);
    for (final e in [ApiError('off', status: 409, code: 'teamoff'), ApiError('Unknown action', status: 400)]) {
      HrCache.who = 'y@rig|${e.status}';
      final asked = <Map>[];
      Future<Map<String, dynamic>> ask(Map<String, dynamic> q) async {
        asked.add(q);
        if (q['action'] == 'tvHome') throw e;
        return {'ok': true, 'team': 1, 'today': today, 'day': today, 'people': const [], 'counts': const {}, 'waiting': const {}};
      }

      await show(t, MyTeamScreen(ask: ask));
      expect(k('team-page'), findsOneWidget);
      expect(asked.map((q) => q['action']), ['tvHome', 'myTeam']);
      await show(t, MyTeamScreen(ask: ask));
      expect(asked.map((q) => q['action']), ['tvHome', 'myTeam', 'myTeam']);
    }
    // HR busy: said, with "Try again" – not the old page
    HrCache.who = 'z@rig|1';
    final s = Srv('manager')..fault = ApiError('HR is very busy right now – please try again.', status: 503, code: 'busy');
    await show(t, MyTeamScreen(ask: s.call));
    expect(k('team-page'), findsNothing);
    expect(k('tv-again'), findsOneWidget);
    s.fault = null;
    await t.tap(k('tv-again'));
    await net(t, 600);
    expect(k('tv-hero'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('read again quietly while it is looked at – not under another page, not after it is closed', (t) async {
    size(t, 390, 2400);
    final s = Srv('manager');
    int n() => s.asked.where((q) => q['action'] == 'tvHome').length;
    await show(t, MyTeamScreen(ask: s.call));
    expect(n(), 1);
    await t.pump(const Duration(seconds: 46));
    await net(t, 200);
    expect(n(), 2);
    await t.tap(k('tv-search'));
    await net(t, 300);
    await t.pump(const Duration(seconds: 50));
    await net(t, 200);
    expect(n(), 2, reason: 'another page over it');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 5));
    expect(n(), 2);
    expect(t.takeException(), isNull);
  });

  test('every word of these pages is there in Marathi and Hindi', () {
    final miss = <String>{};
    for (final f in ['lib/core/team_tv.dart', 'lib/screens/team_tv.dart', 'lib/screens/team_tv_kit.dart', 'lib/screens/team_tv_more.dart', 'lib/screens/team_tv_person.dart']) {
      final src = File(f).readAsStringSync();
      for (final m in RegExp(r"tv\((?:[a-zA-Z0-9_.() =>!']+ \? )?'((?:[^'\\]|\\.)*)'(?: : '((?:[^'\\]|\\.)*)')?").allMatches(src)) {
        for (final w in [m[1], m[2]]) {
          if (w != null && !kTvWords.containsKey(w.replaceAll(r"\'", "'"))) miss.add('$f: $w');
        }
      }
    }
    for (final g in tvGroups.values) {
      if (!kTvWords.containsKey(g.name)) miss.add(g.name);
      if (!kTvWords.containsKey(g.head)) miss.add(g.head);
    }
    expect(miss, isEmpty);
    for (final e in kTvWords.entries) {
      for (final v in [e.value.$1, e.value.$2]) {
        expect(RegExp(r'\{\d\}').allMatches(v).map((m) => m[0]).toSet(), RegExp(r'\{\d\}').allMatches(e.key).map((m) => m[0]).toSet(), reason: e.key);
      }
    }
  });

  testWidgets('from a folded phone to a tablet, big text, dark, three languages: nothing runs over', (t) async {
    addTearDown(() => t.runAsync(() => Lang.i.set('en')));
    for (final (w, h, text, dark, lang) in [(280.0, 700.0, 1.3, false, 'mr'), (360.0, 780.0, 1.0, true, 'hi'), (390.0, 844.0, 1.3, false, 'mr'), (600.0, 960.0, 1.0, false, 'en'), (820.0, 1180.0, 1.15, true, 'mr'), (1100.0, 800.0, 1.0, false, 'hi')]) {
      await t.runAsync(() => Lang.i.set(lang));
      size(t, w, h, dark: dark, dpr: 1);
      final s = Srv('director');
      for (final page in <Widget>[
        TeamTvHome(ask: s.call),
        TeamTvList(ask: s.call, scope: const TvScope(), group: 'out'),
        TeamTvList(ask: s.call, scope: const TvScope(), group: 'absent'),
        TeamTvList(ask: s.call, scope: const TvScope(), group: 'unpaid'),
        TeamTvList(ask: s.call, scope: const TvScope(), group: 'off'),
        TeamTvPerson(ask: s.call, id: idOf('e1'), name: ''),
        TeamTvPerson(ask: s.call, id: idOf('e1'), name: '', tab: 'a'),
        TeamTvPerson(ask: s.call, id: idOf('se1'), name: '', tab: 'l'),
        TeamTvPerson(ask: s.call, id: idOf('e1'), name: '', tab: 's'),
        TeamTvPerson(ask: s.call, id: idOf('o3'), name: '', tab: 's'),
        TeamTvLive(ask: s.call),
        TeamTvSites(ask: s.call, loose: true),
        TeamTvDepts(ask: s.call),
        TeamTvCompare(ask: s.call),
        TeamTvCal(ask: s.call),
        TeamTvPay(ask: s.call),
        TeamTvChain(ask: s.call),
        TeamTvSearch(ask: s.call),
      ]) {
        await show(t, page, text: text);
        expect(t.takeException(), isNull, reason: '${page.runtimeType} at $w, $lang, text $text');
        for (var i = 0; i < 4; i++) {
          final l = [k('tv-list'), k('tv-people'), k('tv-chainlist')].where((f) => f.evaluate().isNotEmpty).firstOrNull;
          if (l == null) break;
          await t.drag(l.first, Offset(0, -h * .8), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 80));
          expect(t.takeException(), isNull, reason: '${page.runtimeType} at $w, $lang, text $text, further down');
        }
      }
      expect(s.missing, isEmpty);
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  // the pages drawn to files, to be looked at (never a check): TV_SHOTS=<folder> TV_FACES=<folder> flutter test test/team_tv_test.dart --plain-name "pictures" --update-goldens
  final shots = Platform.environment['TV_SHOTS'] ?? '';
  testWidgets('pictures', (t) async {
    Future<void> shot(String name, {double w = 390, double h = 844}) async {
      for (var i = 0; i < 2; i++) {
        await pics(t);
        await net(t, 300);
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('$shots/$name.png'));
    }

    Future<void> both(String name, Widget Function() page, {double tall = 0, bool dark = false, double w = 390, double h = 844, Future<void> Function()? then}) async {
      for (final x in [h, if (tall > 0) tall]) {
        size(t, w, x, dark: dark);
        await show(t, page());
        if (then != null) await then();
        await shot(x == h ? name : '${name}_full', w: w, h: x);
      }
    }

    final only = Platform.environment['TV_ONLY'] ?? '';
    final m = Srv('manager'), p = Srv('salary'), d = Srv('director');
    final jobs = <String, Future<void> Function()>{
      '01_home': () => both('01_home', () => MyTeamScreen(ask: p.call), tall: 3400),
      '01_home_nopay': () => both('01_home_nopay', () => MyTeamScreen(ask: m.call), tall: 3200),
      '01_home_dark': () => both('01_home_dark', () => MyTeamScreen(ask: p.call), tall: 3400, dark: true),
      '02_live': () => both('02_live', () => TeamTvLive(ask: p.call), tall: 2200),
      '03_in': () => both('03_in', () => TeamTvList(ask: p.call, scope: const TvScope(), group: 'in')),
      '04_absent': () => both('04_absent', () => TeamTvList(ask: p.call, scope: const TvScope(), group: 'absent')),
      '04_not': () => both('04_not', () => TeamTvList(ask: p.call, scope: const TvScope(), group: 'not')),
      '05_person': () => both('05_person', () => TeamTvPerson(ask: p.call, id: idOf('e1'), name: ''), tall: 2000),
      '06_attendance': () => both('06_attendance', () => TeamTvPerson(ask: p.call, id: idOf('e1'), name: '', tab: 'a'), tall: 2300),
      '06_leave': () => both('06_leave', () => TeamTvPerson(ask: p.call, id: idOf('e1'), name: '', tab: 'l'), tall: 1500),
      '07_compare': () => both('07_compare', () => TeamTvCompare(ask: p.call), tall: 2600),
      '08_pay': () => both('08_pay', () => TeamTvPay(ask: p.call), tall: 3000),
      '09_payone': () => both('09_payone', () => TeamTvPerson(ask: p.call, id: idOf('e1'), name: '', tab: 's'), tall: 2200),
      '09_nopay': () => both('09_nopay', () => TeamTvPerson(ask: p.call, id: idOf('o3'), name: '', tab: 's')),
      '10_director': () => both('10_director', () => MyTeamScreen(ask: d.call), tall: 4000),
      '10_sites': () => both('10_sites', () => TeamTvSites(ask: d.call), tall: 1600),
      '12_chain': () => both('12_chain', () => TeamTvChain(ask: d.call)),
      '12_map': () => both('12_map', () => TeamTvChain(ask: d.call), then: () async {
            await t.tap(k('tv-cmap'));
            await net(t, 400);
          }),
      '13_depts': () => both('13_depts', () => TeamTvDepts(ask: p.call), tall: 1700),
      '14_search': () => both('14_search', () => MyTeamScreen(ask: m.call), then: () async {
            await t.tap(k('tv-search'));
            await net(t, 300);
            await t.enterText(k('tv-q'), 'ga');
            await net(t, 700);
          }),
      '14_filters': () => both('14_filters', () => MyTeamScreen(ask: p.call), then: () async {
            await t.tap(k('tv-filters'));
            await net(t, 800);
          }),
      '15_teamcal': () => both('15_teamcal', () => TeamTvCal(ask: p.call), tall: 1500),
      '16_tablet': () => both('16_tablet', () => MyTeamScreen(ask: p.call), w: 1180, h: 820),
      '16_fold': () => both('16_fold', () => MyTeamScreen(ask: p.call), w: 700, h: 840),
      '17_home_mr': () => both('17_home_mr', () => MyTeamScreen(ask: p.call), tall: 3600),
      '17_home_hi': () => both('17_home_hi', () => MyTeamScreen(ask: p.call)),
      '17_person_mr': () => both('17_person_mr', () => TeamTvPerson(ask: p.call, id: idOf('e1'), name: ''), tall: 2100),
      '17_payone_mr': () => both('17_payone_mr', () => TeamTvPerson(ask: p.call, id: idOf('e1'), name: '', tab: 's'), tall: 2300),
    };
    for (final e in jobs.entries) {
      if (only.isNotEmpty && !only.split(',').any((o) => e.key.startsWith(o))) continue;
      await t.runAsync(() => Lang.i.set(e.key.endsWith('_mr') ? 'mr' : e.key.endsWith('_hi') ? 'hi' : 'en'));
      await e.value();
      // ignore: avoid_print
      print('drawn ${e.key} ${t.takeException() ?? ''}');
    }
    await t.runAsync(() => Lang.i.set('en'));
  }, skip: shots.isEmpty, timeout: const Timeout(Duration(minutes: 20)));
}
