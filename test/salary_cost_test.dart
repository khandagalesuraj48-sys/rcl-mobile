// (3.262.0 – his words of 28-12-2026: "The list of assets and its values should be attached. Also if accommodation is given the rent should also be added … If driver is
// given then salary of that driver should be added. Direct salary = the one company pays directly into accounts. Indirect salary = accommodation + cars + driver + add
// any of any"; "ho swatachi swatala disu de"; his approved picture 1) DIRECT + INDIRECT SALARY AND THE ASSETS in the app (rcl-hr lib/indirect.js – the server counts):
//   1. My team › a person › Salary: the card and the page of the picture – total, bar, direct (bank · PF, ESIC, tax), indirect with why, assets with their value;
//   2. his own Salary page: the card adds HIS direct (myPayLive) and his indirect (myCost); nothing given to him, or a server of before: the page as it was;
//   3. no salary in HR: said, never a guessed amount; 280 wide, big text, dark, Marathi: nothing runs over.
// Made-up people and amounts.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/attend.dart' show AttendKit;
import 'package:rcl_mobile/core/hr_cache.dart';
import 'package:rcl_mobile/core/lang.dart';
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/hr_me.dart' show SalarySlipsScreen;
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk;
import 'package:rcl_mobile/screens/salary_cost.dart';
import 'package:rcl_mobile/screens/team_tv_person.dart';
import 'package:rcl_mobile/ui/hr_skin.dart';

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show loadFonts, net, pics, settle;
import 'team_pay_test.dart' as pay show livePay;
import 'team_tv_test.dart' as tvt show Srv, all, idOf;

Map<String, dynamic> made({bool mine = false}) => {
      'ok': true, 'month': '2026-12', 'ready': true, //
      if (!mine) 'direct': {'total': 75000, 'bank': 66200, 'gov': 8800}, if (!mine) 'total': 131500, //
      'indirect': {
        'total': 56500,
        'list': [
          {'id': 1, 'kind': 'house', 'what': 'Accommodation', 'name': 'Flat 302, Shivaji Nagar', 'whole': 28000, 'shared': 2, 'amount': 14000, 'from': '2026-12-01', 'till': '', 'now': true},
          {'id': 2, 'kind': 'car', 'what': 'Car', 'name': 'Innova – fuel and maintenance', 'whole': 22000, 'shared': 1, 'amount': 22000, 'from': '2026-12-01', 'till': '', 'now': true},
          {'id': 3, 'kind': 'driver', 'what': 'Driver', 'name': '', 'whole': 20000, 'shared': 1, 'amount': 20000, 'from': '2026-12-01', 'till': '', 'now': true, 'auto': true, if (!mine) 'driver': {'id': 'd1', 'code': 'E00112', 'name': 'Mahesh Kale'}},
          {'id': 'asset-4', 'kind': 'rent', 'what': 'SIM rent', 'name': 'Airtel', 'whole': 500, 'shared': 1, 'amount': 500, 'from': '2026-11-05', 'till': '', 'now': true, 'auto': true},
        ],
      },
      'assets': {
        'total': 1500000,
        'list': [
          {'id': 1, 'type': 'car', 'type_name': 'Car', 'name': 'Innova', 'about': 'MH 00 AA 0000', 'given_on': '2026-12-01', 'value': 1420000},
          {'id': 2, 'type': 'laptop', 'type_name': 'Laptop', 'name': 'Dell Latitude', 'about': 'Serial DL-0000', 'given_on': '2026-11-05', 'value': 52000},
          {'id': 3, 'type': 'mobile', 'type_name': 'Mobile', 'name': 'Samsung A35', 'about': 'IMEI 0000', 'given_on': '2026-11-05', 'value': 28000},
          {'id': 4, 'type': 'sim', 'type_name': 'SIM', 'name': 'Airtel', 'about': '', 'given_on': '2026-11-05', 'value': null, 'rent': 500},
        ],
      },
    };

void main() {
  setUpAll(() async {
    await loadFonts();
    tvt.all = jsonDecode(utf8.decode(gzip.decode(File('test/fixtures/tv/answers.json.gz').readAsBytesSync()))) as Map;
  });
  setUp(() {
    AttendKit.kit = FakeAttendKit();
    HrCache.who = 'x@rig|${DateTime.now().microsecondsSinceEpoch}';
  });
  tearDown(() => AttendKit.kit = AttendKit());

  void size(WidgetTester t, double w, double h, {bool dark = false}) {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = Size(w * 3, h * 3);
    addTearDown(t.view.reset);
    t.platformDispatcher.platformBrightnessTestValue = dark ? ui.Brightness.dark : ui.Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  Future<void> show(WidgetTester t, Widget x, {double text = 1}) async {
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Poppins', fontFamilyFallback: const ['NotoDeva']), builder: (c, ch) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(text)), child: ch!), home: HrLook(child: x)));
    await net(t, 600);
  }

  String screen(WidgetTester t) => t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? x.textSpan?.toPlainText() ?? '').join(' | ');

  testWidgets('(3.262.0) My team › a person › Salary: the card, then all of it as his picture', (t) async {
    size(t, 390, 2400);
    final s = tvt.Srv('salary');
    Future<Map<String, dynamic>> ask(Map<String, dynamic> q) async => {...await s(q), if (q['action'] == 'tvPayOne' && q['month'] == null) 'cost': made()};
    await show(t, TeamTvPerson(ask: ask, id: tvt.idOf('e1'), name: '', tab: 's'));
    expect(find.byKey(const Key('tv-cost')), findsOneWidget);
    expect((t.widget(find.byKey(const Key('cost-total'))) as Text).data, '₹ 1,31,500');
    expect(find.byKey(const Key('tv-net')), findsOneWidget, reason: 'the page of before stands as it was');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_cost_team.png'));
    size(t, 390, 1250);
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('tv-cost')));
    await t.tap(find.byKey(const Key('tv-cost')));
    await net(t, 600);
    final a = screen(t);
    for (final w in ['₹ 75,000', '₹ 66,200', '₹ 8,800', '₹ 56,500', 'In his bank account', 'Accommodation', '₹\u00A028,000 shared by 2 people', '₹ 14,000', 'Mahesh Kale (E00112) · his salary', '₹ 20,000', 'SIM rent', 'Assets with him', '₹ 15,00,000', 'MH 00 AA 0000 · given 01-12-2026', 'not added to the month']) {
      expect(a, contains(w), reason: w);
    }
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_cost_all.png'));
  }, tags: ['golden']);

  testWidgets('(3.262.0) his own Salary page: his direct + what is given to him; nothing given / a server of before – the page as it was', (t) async {
    size(t, 390, 1100);
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrTeamToday = '2026-10-14'
      ..hrPayLive = {...pay.livePay(), 'direct': {'total': 26000, 'bank': 22800, 'gov': 3200}}
      ..hrCost = made(mine: true);
    final s = Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client), langRead: (p) async => '{}')..clock = () => DateTime(2026, 10, 14, 10, 30);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    Future<void> open() async {
      Navigator.of(t.element(find.byType(Scaffold).first)).push(hrRoute<void>(SalarySlipsScreen(ask: (b) => hrAsk(s, b)))).ignore();
      await net(t);
      await net(t);
      await settle(t, 600);
    }

    await open();
    expect(find.byKey(const Key('slips-cost')), findsOneWidget);
    expect((t.widget(find.byKey(const Key('cost-total'))) as Text).data, '₹ 82,500', reason: '26,000 + 56,500');
    await pics(t);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_cost_mine_card.png'));
    await t.tap(find.byKey(const Key('slips-cost')));
    await net(t);
    await settle(t, 600);
    final a = screen(t);
    for (final w in ['In your bank account', '₹ 22,800', 'Assets with you', 'Car', '₹ 22,000']) {
      expect(a, contains(w), reason: w);
    }
    expect(a, isNot(contains('In his')));
    Navigator.of(t.element(find.byKey(const Key('cost-page')))).pop();
    await settle(t, 600);
    Navigator.of(t.element(find.byKey(const Key('slips-page')))).pop();
    await settle(t, 600);
    // nothing given to him: the page as it was
    srv.hrCost = {'ok': true, 'month': '2026-10', 'ready': true, 'indirect': {'total': 0, 'list': []}, 'assets': {'total': 0, 'list': []}};
    await open();
    expect(find.byKey(const Key('slips-cost')), findsNothing);
    expect(find.byKey(const Key('slips-pay')), findsOneWidget);
  }, tags: ['golden']);

  testWidgets('(3.262.0) no salary in HR: said, no amount guessed; 280 wide, big text, dark, Marathi – nothing runs over', (t) async {
    final none = {...made()}..['direct'] = null..['total'] = 56500;
    size(t, 390, 1200);
    await show(t, CostScreen(cost: none, name: 'Ravi Shinde'));
    expect(screen(t), contains('No salary in HR yet, so no amount.'));
    addTearDown(() => Lang.i.set(''));
    await t.runAsync(() => Lang.i.set('mr', read: (p) => File(p).readAsString()));
    for (final (w, x, d) in [(280.0, 1.3, false), (390.0, 1.0, true), (820.0, 1.0, false)]) {
      size(t, w, 2600, dark: d);
      await show(t, CostScreen(cost: made(), name: 'रवी शिंदे'), text: x);
      expect(t.takeException(), isNull, reason: '$w × $x');
      expect(screen(t), contains('महिन्याचा एकूण खर्च'));
      if (d) {
        size(t, w, 1250, dark: d);
        await t.pump();
        await pics(t);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/s262_cost_dark_mr.png'));
      }
    }
  }, tags: ['golden']);
}
