// (3.189.0, his words of 04-12-2026: "application madhe s1 as dakhwat aahe fix kr tith vtr disu de") a site's SHORT NAME of the Portal
// (Sites → Short name: S1 → "VTR") is shown where the app showed its code; the code stays inside (calls, keys, the phone's lists).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/api.dart';
import 'package:rcl_mobile/core/net.dart' show serverName;
import 'package:rcl_mobile/core/session.dart';
import 'package:rcl_mobile/main.dart';

import 'fake_server.dart';

Session make(FakeServer srv) => Session(Api(portalUrl: 'https://erp.test/portal', keep: MemoryKeep(), client: srv.client))..clock = () => DateTime(2026, 10, 14, 10, 30);

Future<void> net(WidgetTester t) async {
  for (var k = 0; k < 3; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }
}

void main() {
  test('the short name is shown in place of the code; no short name, or not his site: the code, as before', () {
    SiteShow.take([(code: 'S1', short: 'VTR'), (code: 'T2', short: ''), (code: 'HO', short: '  ')]);
    expect(siteShow('S1'), 'VTR');
    expect(siteShow('T2'), 'T2');
    expect(siteShow('HO'), 'HO');
    expect(siteShow('Q7'), 'Q7', reason: 'a site that is not his');
    expect(siteShow(null), '');
    expect(serverName('mech', 'S1'), 'VTR – Mechanical');
    expect(serverName('mech', 'T2'), 'T2 – Mechanical');
    SiteShow.take(const []);
    expect(siteShow('S1'), 'S1', reason: 'another person signed in: nothing of the last one');
  });

  test('a site kept on the phone keeps its short name (opening with no network)', () {
    final x = SiteChoice('S1', 'VTR Site – NH 848', 'RCL', [], short: 'VTR');
    final back = SiteChoice.fromJson(x.toJson())!;
    expect([back.code, back.short, back.show], ['S1', 'VTR', 'VTR']);
    final old = SiteChoice.fromJson({'code': 'S1', 'name': 'VTR Site – NH 848', 'modules': []})!;
    expect([old.short, old.show], ['', 'S1'], reason: 'kept by an app before 3.189.0: the code until the Portal is asked again');
  });

  testWidgets('the Portal says S1 is "VTR": the site screen and Home show VTR; the code S1 stays inside', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final srv = FakeServer()..s1Short = 'VTR';
    final s = make(srv);
    await t.runAsync(() => s.signIn('sujit@rcl.test', 'Nashik#Road848!'));
    await t.pumpWidget(RclApp(session: s));
    await net(t);
    expect(s.stage, Stage.pickSite);
    expect(find.text('VTR · RCL'), findsOneWidget);
    expect(find.text('S1 · RCL'), findsNothing);
    expect(find.text('T2 · RCL'), findsOneWidget, reason: '18B has no short name: its code, as before');
    await t.runAsync(() => s.chooseSite('S1'));
    if (s.siteHome) s.pickModule('mechanical');
    await net(t);
    expect(s.site?.code, 'S1', reason: 'the code itself never changes');
    expect(s.site?.show, 'VTR');
    expect(siteShow(s.site?.code), 'VTR');
  });
}
