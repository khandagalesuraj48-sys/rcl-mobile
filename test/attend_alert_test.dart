// (3.256.0 – his order of 26-12-2026, "Smart Attendance Reminder"; his pictures: "YESS HECH BANAW") the plan given to the phone's alarm clock, "Mark Attendance" → HR's Home (3.257.0), nothing marked by it, the page
// "Attendance alerts" and the box that asks by itself.
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/attend_remind.dart';
import 'package:rcl_mobile/core/attend_send.dart' show AttendSender;
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/push.dart' show PushTap;
import 'package:rcl_mobile/core/remind_kit.dart';
import 'package:rcl_mobile/core/scan_link.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/attend_alerts.dart';
import 'package:rcl_mobile/screens/attendance.dart';
import 'package:rcl_mobile/ui/scope.dart' show SessionScope;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, net, ready, settle;

class FakeRemindKit extends RemindKit {
  Map<String, dynamic> state = {'notifications': true, 'sound': true, 'exact': true, 'full': true, 'over': true, 'battery': true, 'restricted': false, 'location': true, 'maker': 'google', 'sdk': 35};
  final plans = <String>[], pages = <String>[], tests = <Map<String, String>>[];
  @override
  bool get there => true;
  @override
  Future<bool> set(String plan) async {
    plans.add(plan);
    return true;
  }

  @override
  Future<RemindHealth> health() async => RemindHealth(state);
  @override
  Future<bool> open(String what) async {
    pages.add(what);
    return true;
  }

  @override
  Future<bool> test(Map<String, String> words, {Duration wait = Duration.zero}) async {
    tests.add(words);
    return true;
  }

  @override
  Future<Map<String, dynamic>?> opened() async => null;
}

const _on = {'in': true, 'out': true, 'before': 30, 'every': 10, 'grace': 15, 'leave': <String>[]};
Map<String, dynamic> day({String next = 'in', Map? shift, Map? remind = _on, List week = const [], List hol = const [], List punches = const [], List places = const [], String d = '2026-11-12'}) => {
      'day': d, 'next': next, 'shift': shift ?? {'name': 'General', 'start': '08:00', 'end': '17:00', 'auto_out': '20:00'}, 'week_off': week, 'days_off': hol, 'punches': punches, 'places': places, if (remind != null) 'remind': remind,
    };
String ist(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).add(const Duration(hours: 5, minutes: 30)).toIso8601String().substring(0, 16).replaceFirst('T', ' ');
List<Map> only(Map? plan, String kind) => [for (final x in (plan?['s'] as List? ?? const []).cast<Map>()) if (x['kind'] == kind) x];

void main() {
  setUpAll(loadFonts);
  final now = DateTime.utc(2026, 11, 12, 1); // Thursday 12-11-2026, 06:30 in India

  group('the plan', () {
    test('IN – from 30 minutes before the shift every 10 minutes until the late time ends, a week ahead', () {
      final p = alertPlan(day(places: [{'name': 'Main gate'}, {'name': 'Camp', 'can_in': false}]), now), a = only(p, 'in');
      expect(a.length, 7);
      expect([for (final t in a.first['t'] as List) ist(t as int).substring(11)], ['07:30', '07:40', '07:50', '08:00', '08:10']);
      expect([ist(a.first['goal'] as int), ist(a.first['end'] as int)], ['2026-11-12 08:00', '2026-11-12 08:15']);
      expect([a.first['title'], a.first['sub'], a.first['boxt'], a.first['box']], ['Mark your IN', 'Shift starts at 08:00 AM', 'Your work place', 'Main gate']);
      expect(only(p, 'out'), isEmpty, reason: 'he is not IN');
      jsonEncode(p); // (goes to the phone as text)
    });
    test('never on a weekly off, a holiday or a day of approved leave; what is gone is not planned again', () {
      final p = alertPlan(day(week: [0], hol: ['2026-11-16'], remind: {..._on, 'leave': ['2026-11-13']}), DateTime.utc(2026, 11, 12, 2, 15)); // 07:45
      expect([for (final x in only(p, 'in')) ist((x['t'] as List).first as int)], ['2026-11-12 07:50', '2026-11-14 07:30', '2026-11-17 07:30', '2026-11-18 07:30']);
      expect(only(alertPlan(day(), DateTime.utc(2026, 11, 12, 2, 41)), 'in').first['goal'], DateTime.utc(2026, 11, 13, 2, 30).millisecondsSinceEpoch, reason: '08:11 – the last of today is gone');
    });
    test('IN marked: today\'s IN goes, OUT comes – only while he is IN, before the day closes by itself', () {
      final p = alertPlan(day(next: 'out', punches: [{'kind': 'in', 'at': '2026-11-12T02:32:00Z'}]), DateTime.utc(2026, 11, 12, 2, 33));
      expect(ist((only(p, 'in').first['t'] as List).first as int), '2026-11-13 07:30');
      final o = only(p, 'out').single;
      expect([for (final t in o['t'] as List) ist(t as int).substring(11)], ['19:30', '19:40', '19:50']);
      expect([ist(o['end'] as int), o['boxt'], o['box']], ['2026-11-12 20:00', 'You are IN since', '08:02 AM']);
      expect('${o['sub']}', 'Today is closed at 08:00 PM.\nWithout OUT it counts as absent.');
      // the day is done / he is OUT: no OUT any more
      expect(only(alertPlan(day(next: 'done'), now), 'out'), isEmpty);
      expect(only(alertPlan(day(next: 'done'), now), 'in').length, 6);
      // a shift that never closes by itself: from its end, half an hour
      final q = only(alertPlan(day(next: 'out', shift: {'start': '08:00', 'end': '17:00', 'auto_out': ''}, punches: [{'kind': 'in', 'at': '2026-11-12T02:32:00Z'}]), DateTime.utc(2026, 11, 12, 3)), 'out').single;
      expect([for (final t in q['t'] as List) ist(t as int).substring(11)], ['17:00', '17:10', '17:20', '17:30']);
    });
    test('a night shift – its OUT is the next morning', () {
      final n = {'start': '20:00', 'end': '06:00', 'auto_out': '08:00'};
      final o = only(alertPlan(day(d: '2026-11-13', next: 'out', shift: n, punches: [{'kind': 'in', 'at': '2026-11-12T14:20:00Z'}]), DateTime.utc(2026, 11, 12, 19, 30)), 'out').single;
      expect([for (final t in o['t'] as List) ist(t as int)], ['2026-11-13 07:30', '2026-11-13 07:40', '2026-11-13 07:50']);
    });
    test('IN and OUT each their own switch; OFF / an HR server of before / no shift = nothing; a punch that waits on the phone is not asked again', () {
      expect(only(alertPlan(day(remind: {..._on, 'in': false}, next: 'out', punches: [{'kind': 'in', 'at': '2026-11-12T00:30:00Z'}]), now), 'in'), isEmpty);
      expect(alertPlan(day(remind: {..._on, 'in': false}), now), isNull);
      expect(alertPlan(day(remind: {..._on, 'out': false}, next: 'out', punches: [{'kind': 'in', 'at': '2026-11-12T00:30:00Z'}]), now)?['s'], hasLength(6));
      expect(alertPlan(day(remind: null), now), isNull);
      expect(alertPlan({'day': '2026-11-12', 'next': 'in', 'shift': null, 'remind': _on}, now), isNull);
      expect(only(alertPlan(day(), now, waits: 'in'), 'in').length, 6, reason: 'today\'s IN is on its way');
      expect(only(alertPlan(day(next: 'out', punches: [{'kind': 'in', 'at': '2026-11-12T00:30:00Z'}]), now, waits: 'out'), 'out'), isEmpty);
    });
    test('in his language', () async {
      await Lang.i.set('mr');
      addTearDown(() => Lang.i.set(''));
      final p = alertPlan(day(), now)!;
      expect((p['s'] as List).first['title'], 'IN लावा');
      expect((p['w'] as Map)['ignore'], 'आत्ता नको');
    });
  });

  test('what the phone says of its settings: the battery only on the makers that stop apps; nothing read = nothing said', () {
    expect(const RemindHealth({}).forServer, isEmpty);
    const g = {'notifications': true, 'sound': true, 'exact': false, 'full': false, 'over': true, 'battery': false, 'restricted': false, 'location': true};
    expect([for (final n in RemindHealth({...g, 'maker': 'Google'}).off) n.key], ['exact', 'full']);
    expect([for (final n in RemindHealth({...g, 'maker': 'vivo'}).off) n.key], ['exact', 'full', 'battery']);
    expect([for (final n in RemindHealth({...g, 'maker': 'Google', 'restricted': true}).off) n.key], ['exact', 'full', 'battery']);
    expect(RemindHealth({...g, 'maker': 'vivo'}).forServer, {'att': 1, 'att_sound': true, 'att_exact': false, 'att_full': false, 'att_over': true, 'att_batt': false, 'att_loc': true});
  });

  late FakeRemindKit kit;
  Future<FakeServer> home(WidgetTester t, {Map<String, dynamic>? remind = const {'in': true, 'out': true, 'before': 30, 'every': 10, 'grace': 15, 'leave': []}, int hour = 2, Map<String, dynamic> off = const {}, DateTime? came}) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final was = RemindKit.kit;
    RemindKit.kit = kit = FakeRemindKit();
    kit.state = {...kit.state, ...off};
    AttendKit.kit = FakeAttendKit()..clock = DateTime.utc(2026, 10, 14, hour).millisecondsSinceEpoch;
    AttendRemind.came = came;
    addTearDown(() {
      AttendRemind.came = null;
      RemindKit.kit = was;
      AttendKit.kit = AttendKit();
      AttendRemind.none();
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrHome = true
      ..hrRemind = remind
      ..hrShift = {'name': 'General', 'start': '08:00', 'end': '17:00', 'auto_out': '20:00'};
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  testWidgets('HR switched it ON: the plan goes to the phone when his day is read; OFF: the phone is told "nothing"', (t) async {
    await home(t);
    final p = jsonDecode(kit.plans.last) as Map;
    expect(ist(((p['s'] as List).first['t'] as List).first as int), '2026-10-14 07:40', reason: '07:30 now');
    expect(AttendRemind.alerts, isTrue);
    await t.pump(const Duration(seconds: 4));
    await settle(t);
  });
  testWidgets('OFF for him: nothing planned, no row in the menu', (t) async {
    await home(t, remind: null);
    expect(kit.plans.last, '');
    expect(AttendRemind.alerts, isFalse);
    await t.tap(find.byKey(const Key('nav-me')));
    await settle(t);
    await t.ensureVisible(find.byKey(const Key('me-settings'))); // (3.261.0) its row is in Settings
    await settle(t);
    await t.tap(find.byKey(const Key('me-settings')));
    await settle(t);
    expect(find.byKey(const Key('set-page')), findsOneWidget);
    expect(find.byKey(const Key('me-alerts')), findsNothing);
  });

  // (3.257.0 – "pop up ala, mark attendace kel ki … home page war yeyla haway, in out jithun kel jat tithe")
  const pressed = PushTap('n', '', m: 'hr', p: 'home', ev: 'in');
  testWidgets('"Mark Attendance": HR\'s Home with the circle – from another tab too; his day read again; nothing marked by itself', (t) async {
    final srv = await home(t);
    int asked() => srv.hrSent.where((x) => x['action'] == 'myAttend').length;
    await t.tap(find.byKey(const Key('nav-att')));
    await net(t);
    expect(find.byKey(const Key('hh-slide')), findsNothing);
    final before = asked();
    ScanLink.i.open(pressed);
    await net(t);
    await net(t);
    expect(find.byKey(const Key('hh-slide')), findsOneWidget);
    expect(find.byKey(const Key('hh-back')), findsNothing, reason: 'the app\'s own Home, not a second one');
    expect(asked(), greaterThan(before));
    expect(find.byType(AttendanceScreen), findsNothing);
    expect(find.byType(AttendMonthScreen), findsNothing);
    expect(srv.hrPunches, isEmpty);
    await t.pump(const Duration(seconds: 4));
    await settle(t);
  });
  testWidgets('"Mark Attendance" with a page open: Home over it; pressed again no second one; Back returns to that page', (t) async {
    await home(t);
    final nav = Navigator.of(t.element(find.byKey(const Key('hr-home'))));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: TextField(key: Key('half-written')))));
    await settle(t);
    await t.enterText(find.byKey(const Key('half-written')), 'my leave');
    for (var i = 0; i < 2; i++) {
      ScanLink.i.open(pressed);
      await net(t);
      await net(t);
      expect(find.byKey(const Key('hh-slide')), findsOneWidget);
    }
    await t.tap(find.byKey(const Key('hh-back')));
    await settle(t);
    expect(find.text('my leave'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    await settle(t);
  });
  testWidgets('"Mark Attendance" for a person with the ERP and attendance: HR\'s Home over the site home and over Vehicle; Back returns', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final was = RemindKit.kit;
    RemindKit.kit = kit = FakeRemindKit();
    AttendKit.kit = FakeAttendKit()..clock = DateTime.utc(2026, 10, 14, 2).millisecondsSinceEpoch;
    addTearDown(() {
      RemindKit.kit = was;
      AttendKit.kit = AttendKit();
      AttendRemind.none();
      AttendRemind.came = null;
    });
    final srv = FakeServer()
      ..hrSite = true
      ..hrV198 = true
      ..hrHome = true;
    final s = await ready(t, srv);
    expect(s.siteHome, isTrue);
    s.pickModule(null);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    for (final vehicle in [false, true]) {
      if (vehicle) s.pickModule('mechanical');
      await net(t);
      expect(find.byKey(const Key('hh-slide')), findsNothing);
      ScanLink.i.open(pressed);
      await net(t);
      await net(t);
      expect(find.byKey(const Key('hh-slide')), findsOneWidget);
      expect(s.modPick, vehicle ? 'mechanical' : null, reason: 'what was open stays');
      await t.tap(find.byKey(const Key('hh-back')));
      await settle(t);
      expect(find.byKey(const Key('hh-slide')), findsNothing);
    }
    expect(srv.hrPunches, isEmpty);
    await t.pump(const Duration(seconds: 65));
    await settle(t);
  });
  testWidgets('"Mark Attendance" while his punch is being sent: nothing is opened over it', (t) async {
    await home(t);
    AttendSender.going.add('x');
    addTearDown(AttendSender.going.clear);
    final n = AttendRemind.home.value;
    ScanLink.i.open(pressed);
    await net(t);
    expect(AttendRemind.home.value, n);
    AttendSender.going.clear();
    await t.pump(const Duration(seconds: 4));
    await settle(t);
  });

  Future<void> back(WidgetTester t, Map<String, dynamic> on) async {
    kit.state = {...kit.state, ...on};
    for (final st in const [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await settle(t);
  }

  Finder at(String x) => find.descendant(of: find.byKey(const Key('aa-next')), matching: find.textContaining(x));

  testWidgets('what is off is asked as soon as the app is open – step after step in one box, then it goes by itself', (t) async {
    final srv = await home(t, off: {'exact': false, 'full': false, 'over': false});
    await t.pump(const Duration(milliseconds: 3200));
    await settle(t);
    expect(find.byKey(const Key('remind-off')), findsOneWidget);
    expect(at('Step 1 of 3'), findsOneWidget);
    expect(at('Show over other apps'), findsOneWidget);
    await t.tapAt(const Offset(4, 4)); // (a stray touch does not lose it)
    await settle(t);
    await t.tap(find.byKey(const Key('aa-next-go')));
    await settle(t);
    await back(t, {});
    expect(at('Step 1 of 3'), findsOneWidget, reason: 'back without it: the same step stays');
    expect(find.byKey(const Key('remind-off')), findsOneWidget, reason: 'one box only');
    await back(t, {'over': true});
    expect(at('Step 2 of 3'), findsOneWidget);
    expect(at('Show on locked screen'), findsOneWidget);
    await t.tap(find.byKey(const Key('aa-next-go')));
    await settle(t);
    await back(t, {'full': true});
    expect(at('Step 3 of 3'), findsOneWidget);
    await t.tap(find.byKey(const Key('aa-next-go')));
    await settle(t);
    expect(kit.pages, ['over', 'full', 'exact']);
    kit.state = {...kit.state, 'exact': true};
    for (final st in const [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await settle(t, 400);
    expect(find.text('All set'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await settle(t);
    expect(find.byKey(const Key('remind-off')), findsNothing);
    expect(find.byKey(const Key('hh-slide')), findsOneWidget);
    expect(srv.hrPunches, isEmpty);
  });
  testWidgets('"Later" closes it and IN is free; not again in this opening; at the NEXT opening it is asked again, from the 4th time with "Don\'t remind me"', (t) async {
    await home(t, off: {'over': false});
    Future<void> open() async {
      await t.pump(const Duration(milliseconds: 3200));
      await settle(t);
      expect(find.byKey(const Key('remind-off')), findsOneWidget);
    }

    await open();
    expect(find.byKey(const Key('remind-never')), findsNothing);
    await t.tap(find.byKey(const Key('remind-later')));
    await settle(t);
    await back(t, {});
    await t.pump(const Duration(seconds: 70));
    await settle(t);
    expect(find.byKey(const Key('remind-off')), findsNothing);
    final s = SessionScope.read(t.element(find.byKey(const Key('hr-home'))));
    for (var i = 2; i <= 4; i++) {
      await t.pumpWidget(const SizedBox());
      AttendRemind.on.value = false;
      await t.pumpWidget(RclApp(session: s));
      await net(t);
      await net(t);
      await open();
      expect(find.byKey(const Key('remind-never')), i == 4 ? findsOneWidget : findsNothing);
      await t.tap(find.byKey(Key(i == 4 ? 'remind-never' : 'remind-later')));
      await settle(t);
    }
    await t.pumpWidget(const SizedBox());
    AttendRemind.on.value = false;
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    await t.pump(const Duration(seconds: 70));
    await settle(t);
    expect(find.byKey(const Key('remind-off')), findsNothing, reason: "Don't remind me");
  });
  testWidgets('came by "Mark Attendance": nothing is asked over the circle', (t) async {
    await home(t, off: {'over': false}, came: DateTime.now());
    await t.pump(const Duration(seconds: 70));
    await settle(t);
    expect(find.byKey(const Key('remind-off')), findsNothing);
  });

  testWidgets('the page "Attendance alerts": the same steps, and the test', (t) async {
    await home(t, off: {'over': false});
    await t.pump(const Duration(milliseconds: 3200));
    await settle(t);
    await t.tap(find.byKey(const Key('remind-later')));
    await settle(t);
    Navigator.of(t.element(find.byKey(const Key('hr-home')))).push(MaterialPageRoute<void>(builder: (_) => const AttendAlertsScreen()));
    await settle(t);
    expect(at('Step 1 of 1'), findsOneWidget);
    await t.tap(find.byKey(const Key('aa-next-go')));
    await settle(t);
    expect(kit.pages, ['over']);
    await back(t, {'over': true});
    expect(find.byKey(const Key('aa-next')), findsNothing);
    expect(find.textContaining('Everything is on'), findsOneWidget);
    // the test: the real reminder marked TEST
    await t.tap(find.byKey(const Key('aa-test')));
    await t.pump();
    expect(kit.tests.single['testw'], 'TEST · no attendance is marked');
    expect(find.textContaining('lock the phone now'), findsOneWidget);
    await t.pump(const Duration(seconds: 13));
    expect(find.text('Send a test alert'), findsOneWidget);
  });

  for (final (name, dark, wide, mr) in [('light', false, 360.0, false), ('dark', true, 390.0, true), ('small', false, 280.0, false)]) {
    testWidgets('the box at the opening – $name', (t) async {
      if (mr) {
        await t.runAsync(() => Lang.i.set('mr'));
        addTearDown(() => Lang.i.set(''));
      }
      if (dark) {
        t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      await home(t, off: {'over': false, 'full': false, 'exact': false});
      t.view.physicalSize = Size(wide * 3, 760 * 3);
      await t.pump(const Duration(milliseconds: 3200));
      await settle(t);
      expect(find.byKey(const Key('remind-off')), findsOneWidget);
      expect(t.takeException(), isNull);
      await expectLater(find.byType(MaterialApp).first, matchesGoldenFile('goldens/s257_box_$name.png'));
    }, tags: 'golden');
  }

  for (final (name, dark, wide, mr) in [('light', false, 360.0, false), ('dark', true, 390.0, true), ('small', false, 280.0, false)]) {
    testWidgets('the page as in his picture – $name', (t) async {
      final srv = await home(t);
      expect(srv.hrRemind, isNotNull);
      kit.state = {...kit.state, 'over': false, 'full': false, 'exact': false, 'battery': false, 'maker': 'vivo'};
      t.view.physicalSize = Size(wide * 3, 780 * 3);
      if (dark) {
        t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
        await settle(t);
      }
      if (mr) {
        await t.runAsync(() => Lang.i.set('mr'));
        addTearDown(() => Lang.i.set(''));
      }
      final nav = Navigator.of(t.element(find.byKey(const Key('hr-home'))));
      nav.push(MaterialPageRoute<void>(builder: (_) => const AttendAlertsScreen()));
      await settle(t);
      expect(t.takeException(), isNull);
      for (final k in ['notifications', 'sound', 'exact', 'full', 'over', 'battery', 'location']) {
        await t.scrollUntilVisible(find.byKey(Key('aa-$k')), 120, scrollable: find.descendant(of: find.byKey(const Key('aa-page')), matching: find.byType(Scrollable)).first);
      }
      await t.scrollUntilVisible(find.byKey(const Key('aa-test')), 120, scrollable: find.descendant(of: find.byKey(const Key('aa-page')), matching: find.byType(Scrollable)).first);
      expect(find.byKey(const Key('aa-maker')), findsOneWidget);
      await t.drag(find.byKey(const Key('aa-page')), const Offset(0, 2000));
      await settle(t);
      await expectLater(find.byType(MaterialApp).first, matchesGoldenFile('goldens/s256_alerts_$name.png'));
    }, tags: 'golden');
  }
}
