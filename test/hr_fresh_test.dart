// (3.256.0 – his order of 26-12-2026: "unnecessary refresh आणि duplicate API calls टाळ", "बदल झाल्यावरच संबंधित माहिती update कर", "माहिती कमी करू नको", "Salary फक्त Salary page उघडल्यावर load
// कर", "error असल्यास retry option दे") HR Home is read again when something may have changed – not at every return; his day (IN / OUT) is never an old one; the same question at the
// same moment goes once; "Try again" only where asking again can help.
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart' show Api;
import 'package:rcl_mobile/core/attend.dart';
import 'package:rcl_mobile/core/live_chan.dart';
import 'package:rcl_mobile/main.dart';
import 'package:rcl_mobile/screens/hr_shell.dart' show hrAsk, hrNoHome;
import 'package:rcl_mobile/ui/widgets.dart' show InfoLine;

import 'fake_attend.dart';
import 'fake_server.dart';
import 'screens_test.dart' show clearOfBar, loadFonts, net, ready, settle;

void main() {
  setUpAll(loadFonts);

  late FakeAttendKit kit;
  Future<FakeServer> home(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    hrNoHome = false;
    AttendKit.kit = kit = FakeAttendKit();
    addTearDown(() => AttendKit.kit = AttendKit());
    final srv = FakeServer()
      ..hrSite = true
      ..hrKey = 'hrme'
      ..hrOnlyUser = true
      ..hrV198 = true
      ..hrHome = true;
    final s = await ready(t, srv);
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    await net(t);
    return srv;
  }

  List<int> asked(FakeServer srv) => [for (final a in ['myAttend', 'myHome']) srv.hrSent.where((x) => x['action'] == a).length];
  Future<void> away(WidgetTester t) async {
    for (final st in const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await net(t);
    await net(t);
  }

  testWidgets('back to the app: at once – nothing asked; after 2 minutes – his day only; after 6 minutes, another day – everything', (t) async {
    final srv = await home(t);
    final first = asked(srv);
    expect(first, [1, 1]);
    await away(t);
    expect(asked(srv), first, reason: 'he looked away for a moment');
    kit.clock += const Duration(minutes: 2).inMilliseconds;
    await away(t);
    expect(asked(srv), [2, 1], reason: 'his IN / OUT is HR\'s answer of now – the rest has not changed');
    kit.clock += const Duration(minutes: 6).inMilliseconds;
    await away(t);
    expect(asked(srv), [3, 2]);
    expect(srv.hrSent.where((x) => x['action'] == 'myPayLive' || x['action'] == 'mySlips'), isEmpty, reason: 'his salary: on the Salary page only');
  });

  testWidgets('a page only looked at: Home not read again; something saved there: everything read again', (t) async {
    final srv = await home(t);
    final s = SessionOf.of(t);
    final first = asked(srv);
    Future<void> slip() async {
      final f = find.byKey(const Key('hh-slip'));
      await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
      await settle(t, 300);
      await clearOfBar(t, f);
      await t.tap(f);
      await net(t);
      await t.pageBack();
      await net(t);
      await net(t);
    }

    await slip();
    expect(asked(srv), first);
    s.hrWrites++; // (a save on that page – Api.hr counts every action that is not a look)
    await slip();
    expect(asked(srv), [first[0] + 1, first[1] + 1]);
    await slip();
    expect(asked(srv), [first[0] + 1, first[1] + 1], reason: 'read once for it – not again and again');
  });

  testWidgets('words of the site (Lion Live): at most one full reading in a minute; pulled down by hand: at once', (t) async {
    final srv = await home(t);
    final first = asked(srv), r = t.widget<RefreshIndicator>(find.byType(RefreshIndicator).first);
    for (var i = 0; i < 3; i++) {
      LiveChan.i.telling = true;
      unawaited(r.onRefresh());
      LiveChan.i.telling = false;
      await net(t);
    }
    expect(asked(srv), first, reason: 'just read');
    kit.clock += const Duration(seconds: 61).inMilliseconds;
    await t.pump(const Duration(seconds: 61));
    await net(t);
    await net(t);
    expect(asked(srv), [first[0] + 1, first[1] + 1], reason: 'three words – one reading, a minute after the last one');
    unawaited(r.onRefresh());
    await net(t);
    await net(t);
    expect(asked(srv), [first[0] + 2, first[1] + 2]);
  });

  testWidgets('the same question at the same moment goes once; a save counts, a look and a punch do not', (t) async {
    final srv = await home(t), api = SessionOf.of(t);
    final n = srv.hrSent.where((x) => x['action'] == 'myRequests').length, w = api.hrWrites, d = api.hrDays, h = SessionOf.hr;
    final got = await t.runAsync(() => Future.wait([for (var i = 0; i < 3; i++) h({'action': 'myRequests'})]));
    expect([got!.length, srv.hrSent.where((x) => x['action'] == 'myRequests').length], [3, n + 1]);
    expect(api.hrWrites, w);
    await t.runAsync(() => h({'action': 'myNoticeSeen'}).then<void>((_) {}, onError: (Object _) {}));
    expect(api.hrWrites, w + 1, reason: 'not a look: it may have changed something');
    await t.runAsync(() => h({'action': 'punch', 'client_id': 'x' * 24, 'kind': 'in'}).then<void>((_) {}, onError: (Object _) {}));
    expect([api.hrWrites, api.hrDays], [w + 1, d + 1]);
  });

  testWidgets('"Try again" under an error that passes – it reads the page; none under a refusal by a rule', (t) async {
    var n = 0;
    Widget page(String text) => MaterialApp(home: Scaffold(body: RefreshIndicator(onRefresh: () async => n++, child: ListView(children: [InfoLine(text, bad: true, help: false)]))));
    await t.pumpWidget(page('HR is very busy right now – please try again in a moment.'));
    await t.tap(find.byKey(const Key('retry')));
    await t.pump();
    expect(n, 1);
    await t.pumpWidget(page('You are outside your work place – 340 m away.'));
    await t.pump();
    expect(find.byKey(const Key('retry')), findsNothing);
  });
}

/// the app's Api and HR's door as the pages use them
class SessionOf {
  static late Future<Map<String, dynamic>> Function(Map<String, dynamic>) hr;
  static Api of(WidgetTester t) {
    final s = t.widget<RclApp>(find.byType(RclApp)).session;
    hr = (b) => hrAsk(s, b);
    return s.api;
  }
}
